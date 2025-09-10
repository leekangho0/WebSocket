//
//  BaseWebSocket.swift
//  WebSocketTest
//
//  Created by kangho lee on 8/23/25.
//

import Foundation
import OSLog

let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "WebSocketTest", category: "BaseWebSocketClient")

public final actor BaseWebSocketClient {
    public typealias Result = Swift.Result<Data, WebSocket.MessageFailure>
    public typealias State = WebSocket.State

    private var stateCont: AsyncStream<State>.Continuation
    public let state: AsyncStream<State>

    private var incomingCont: AsyncStream<Result>.Continuation
    public let incoming: AsyncStream<Result>

    private var pingCont: CheckedContinuation<Void, Error>?

    private var webSocketTask: URLSessionWebSocketTask?
    private var connectionTask: Task<Void, Never>?
    private var messageTask: Task<Void, Never>?

    private var healthCheckTask: Task<Void, Never>?

    private let makeSocket: () -> URLSessionWebSocketTask
    private let healthInterval: Duration

    public init(request: URLRequest, session: URLSession, healthInterval: Duration) {

        self.makeSocket = { session.webSocketTask(with: request) }

        self.healthInterval = healthInterval

        (state, stateCont) = AsyncStream<State>.makeStream()
        (incoming, incomingCont) = AsyncStream<Result>.makeStream()

        debugPrint(String(describing: Self.self), "init")
    }

    public init(url: URL, session: URLSession = .shared) {
        self.init(request: URLRequest(url: url), session: session, healthInterval: .seconds(120))
    }

    deinit {
        debugPrint(String(describing: Self.self), #function)
        webSocketTask?.cancel()
        stateCont.finish()
        incomingCont.finish()
        connectionTask?.cancel()
        messageTask?.cancel()
    }

    private func proxy(for webSocket: URLSessionWebSocketTask) {
        let proxy = WebSocketProxy()
        webSocket.delegate = proxy

        connectionTask = Task {
            for await connection in proxy.stream {
                switch connection {
                case .open:
                    await handleConnected()
                case let .close(closeCode, reason):
                    await handleDisconnected(code: closeCode, reason: reason, error: nil)
                case .complete(let error):
                    await handleDisconnected(code: nil, reason: nil, error: error)
                }
            }
        }
    }
}

extension BaseWebSocketClient: SocketEngine {

    public func connect() async throws {

        guard webSocketTask?.state != .running else {
            print("[ignored]: websocket already connected")
            return
        }
        self.webSocketTask?.cancel()
        stateCont.yield(.connecting)
        let socket = makeSocket()
        proxy(for: socket)
        socket.resume()
        self.webSocketTask = socket
        try await sendPing()
    }

    public func send(_ data: Data) async throws {
        try await webSocketTask?.send(.data(data))
    }

    public func close() async {
        guard webSocketTask?.state == .running else {
            print("[ignored]: websocket already closed")
            return
        }
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
    }
}

extension BaseWebSocketClient {

    private func handleConnected() async {
        stateCont.yield(.connected)

        messageTask?.cancel()
        messageTask = Task {
            await receiveLoop()
        }

        checkingAlive(duration: healthInterval)
    }

    private func handleDisconnected(code: URLSessionWebSocketTask.CloseCode?, reason: Data?, error: Error?) async {
        defer { release() }

        if let error {
            stateCont.yield(.failed(error))
            return
        }

        if let code {
            stateCont.yield(.closed(code: code, reason: reason))
            return
        }

        stateCont.yield(.closed(code: .normalClosure, reason: nil))
    }

    private func receiveLoop() async {
        while webSocketTask?.state == .running, let webSocketTask {
            do {
                let message = try await webSocketTask.receive().asIncomingMessageData
                incomingCont.yield(message)
            } catch {
                await handle(with: error)
            }
        }
    }

    private func handle(with error: Error) async {
        var closeCode: URLSessionWebSocketTask.CloseCode? = nil

        switch error {
        case let nsError as NSError where nsError.code == 57:
            closeCode = .abnormalClosure
        case let urlError as URLError where urlError.code == .cancelled:
            closeCode = .normalClosure
        case is CancellationError:
            closeCode = .normalClosure
        default:
            closeCode = nil
        }
        if let closeCode {
            await handleDisconnected(code: closeCode, reason: nil, error: nil)
        } else {
            await handleDisconnected(code: nil, reason: nil, error: error)
        }
    }

    private func release() {
        messageTask?.cancel()
        connectionTask?.cancel()
        messageTask?.cancel()
        healthCheckTask?.cancel()
        webSocketTask?.cancel()
    }

    /// 인터벌마다 핑 보내는 메소드
    private func checkingAlive(duration: Duration, timeOut: Duration = .seconds(5)) {
        self.healthCheckTask?.cancel()

        self.healthCheckTask = Task {

            while webSocketTask?.state == .running {
                do {
                    try await Task.sleep(for: duration, clock: .suspending)
                    try await withThrowingTaskGroup(of: Void.self) { group in
                        group.addTask {
                            try await self.sendPing()
                        }

                        group.addTask {
                            try await Task.sleep(for: timeOut)
                            await self.handlePing(with: URLError(.timedOut))
                        }

                        try await group.next()
                        group.cancelAll()
                    }
                    try await sendPing()
                } catch {
                    healthCheckTask?.cancel()
                }
            }
        }
    }

    private func sendPing() async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                logger.debug("Ping")
                precondition(self.pingCont == nil, "already ping sending")
                self.pingCont = continuation
                webSocketTask?.sendPing { error in
                    Task {
                        await self.handlePing(with: error)
                    }
                }
            }
        } onCancel: {
            Task { await self.handlePing(with: CancellationError())}
        }
    }

    private func handlePing(with error: Error?) async {
        defer { pingCont = nil }
        if let error {
            self.pingCont?.resume(throwing: WebSocket.PingFailure.underlying(error))
            return
        }
        logger.debug("Pong")
        self.pingCont?.resume()
    }
}

private extension URLSessionWebSocketTask.Message {
    var asIncomingMessageData: Result<Data, WebSocket.MessageFailure> {
        switch self {
        case .data(let data):
            return .success(data)
        case .string(let string):
            return .success(Data(string.utf8))
        @unknown default:
            return .failure(.frameCorrupted)
        }
    }
}
