//
//  TickerDTO.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import Foundation

/// 특정 코인의 실시간 시세, 다양한 시세 관련 정보를 포함하는 데이터 DTO
struct TickerDTO: Decodable {

    /// 코인 마켓 코드
    let coinID: String

    var tradePrice: Double?
    var changeRate: Double?

    enum CodingKeys: String, CodingKey {
        case coinID = "market"
        case tradePrice = "trade_price"
        case changeRate = "change_rate"
    }
}

extension TickerDTO: Equatable {
    static func == (lhs: TickerDTO, rhs: TickerDTO) -> Bool {
        lhs.coinID == rhs.coinID && lhs.tradePrice == rhs.tradePrice
    }
}

extension TickerDTO: Identifiable {
    var id: String { coinID }
}
