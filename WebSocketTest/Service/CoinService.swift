//
//  CoinService.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import Foundation

enum Endpoint {
    case ticker

    var url: URL {
        URL(string: "wss://api.upbit.com/websocket/v1")!
    }
}

protocol CoinService {
    func fetchTicker() async throws -> [TickerDTO]
}

struct UpbitAPI: CoinService {

    let baseURL: String = "https://api.upbit.com/v1"

    func fetchTicker() async throws -> [TickerDTO] {
        let endpoint = URL(string: baseURL + "/ticker/all?quote_currencies=KRW")!
        let (data, _) = try await URLSession.shared.data(from: endpoint)

        return try JSONDecoder().decode([TickerDTO].self, from: data)
    }
}
