//
//  RealtimeTickerService.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/4/25.
//

import Foundation

/// 업비트 실시간 코인 시세 웹소켓 서비스
final class UpbitTickerService {
    private let client: any SocketEngine

    /// 소켓 상태 stream
    private var stateStreamTask: Task<Void, Never>?

    init(client: any SocketEngine = BaseWebSocketClient(url: Endpoint.ticker.url)) {
        self.client = client
    }

    func connect() async throws {
        try await client.connect()
        streamingState()
    }

    func disconnect() async {
        await client.close()
    }

    /// 업비트의 코인 시세 stream을 가져와 디코딩하여 Model로 만들고 forwarding
    /// - Returns: 시세 스트림을 반환
    func subscribeTickerStream() -> AsyncStream<TickerDTO> {
        AsyncStream<TickerDTO> { continuation in
            Task {
                for await message in client.incoming {
                    switch message {
                    case .success(let data):
                        if let ticker = mapTicker(data) {
                            continuation.yield(ticker)
                        }
                    case .failure(let error):
                        debugPrint(error)
                    }
                }
                continuation.finish()
            }
        }
    }

    /// 티켓과 코인 ID를 가지고 업비트에 코인 시세를 구독합니다.
    /// - Parameters:
    ///   - ticket: 티켓 iD
    ///   - coins: 코인 ID 리스트 -[ "KRW-BTC", "KRW-ETH"]
    func sendTicket(ticket: String, coins: [String]) async {
        guard !coins.isEmpty else { return }

        do {
            let ticketData = try JSONEncoder().encode(SubscribeRequest.ticker(ticket: ticket, codes: coins))
            try await client.send(ticketData)
        } catch {
            debugPrint(error)
        }
    }

    private func mapTicker(_ data: Data) -> TickerDTO? {
        do {
            return try JSONDecoder().decode(TickerDTO.self, from: data)
        } catch {
            return nil
        }
    }


    /// 소켓 상태를 구독합니다.
    private func streamingState() {
        self.stateStreamTask?.cancel()

        self.stateStreamTask = Task {
            for await state in client.state {
                debugPrint("client State: \(state)")
            }
        }
    }
}
