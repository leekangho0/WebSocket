//
//  SessionAdaptor.swift
//  WebSocketTest
//
//  Created by kangho lee on 8/23/25.
//

import Foundation

public enum WebSocketConnection {
    public enum State {
        case open(String?)
        case close(URLSessionWebSocketTask.CloseCode, Data?)
        case complete(Error?)
    }
}

public final class WebSocketProxy: NSObject {
    public typealias State = WebSocketConnection.State
    
    private let cont: AsyncStream<State>.Continuation
    public let stream: AsyncStream<State>
    
    public override init() {
        (stream, cont) = AsyncStream<State>.makeStream()
        super.init()
    }
    
    deinit {
        print(#function, Self.self)
        cont.finish()
    }
    
    public func finish() {
        cont.finish()
    }
}

extension WebSocketProxy: URLSessionWebSocketDelegate {
    
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        cont.yield(.open(`protocol`))
    }
    
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        cont.yield(.close(closeCode, reason))
    }
    
    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        cont.yield(.complete(error))
    }
}
