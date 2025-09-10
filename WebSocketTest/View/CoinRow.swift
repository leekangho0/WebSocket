//
//  CoinRow.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import SwiftUI

struct CoinRow: View {
    let ticker: TickerDTO

    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color.clear)
                .strokeBorder(Color.purple.gradient, lineWidth: 2)
                .frame(width: 30)
            Text(ticker.id)
                .font(.system(size: 14, weight: .bold))
                .frame(alignment: .leading)
                .layoutPriority(.infinity)


            HStack {
                Text(ticker.changeRate ?? 0, format: .percent.precision(.fractionLength(2)))
                    .frame(minWidth: 60, alignment: .trailing)

                Text(ticker.tradePrice ?? 0, format: .currency(code: "KRW"))
                    .frame(minWidth: 110, alignment: .trailing)
            }
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}
