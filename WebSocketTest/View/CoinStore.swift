//
//  CoinStore.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import Foundation
import AsyncAlgorithms

@Observable
@MainActor
class CoinStore {
    var tickers: [TickerDTO] = []
    private let ticket = UUID().uuidString
    private let service = UpbitTickerService()


    @ObservationIgnored
    private var visibleCoinsChannel = AsyncChannel<Set<String>>()

    func load() async {
        guard tickers.isEmpty else { return }
        do {
            tickers = try await UpbitAPI().fetchTicker()
        } catch {
            print(error)
        }
    }

    func connect() async {
        Task {
            let stream = visibleCoinsChannel
                .filter { !$0.isEmpty }
                .removeDuplicates()
                .debounce(for: .milliseconds(300))
            for await visibleCoin in stream {
                await service.sendTicket(ticket: ticket, coins: Array(visibleCoin))
            }
        }

        Task {
            for try await ticker in service.subscribeTickerStream() {
                await performUpdate(ticker)
            }
        }

        try? await service.connect()
    }

    func disconnect() async {
        await service.disconnect()
    }

    func sendTicket(_ coins: Set<String>) async {
        await visibleCoinsChannel.send(coins)
    }

    private func performUpdate(_ ticker: TickerDTO) async {
        var mutable = tickers
        guard let index = tickers.firstIndex(where: { $0.id == ticker.id }) else { return }
        mutable[index] = ticker
        self.tickers = mutable
    }
}
