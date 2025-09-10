//
//  CoinView.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import SwiftUI

struct CoinView: View {
    @State var visibleID = Set<String>()
    @State var store = CoinStore()

    var body: some View {
        List(store.tickers) { ticker in
            CoinRow(ticker: ticker)
                .padding()
                .onAppear {
                    visibleID.insert(ticker.id)
                }
                .onDisappear {
                    visibleID.remove(ticker.id)
                }
        }
        .listStyle(.plain)
        .navigationTitle("Coin")
        .onChange(of: visibleID, initial: false, { _, newValue in
            Task {
                await store.sendTicket(newValue)
            }
        })
        .task {
            await store.load()
        }
        .onAppear {
            Task {
                await store.connect()
            }
        }
        .onDisappear {
            Task {
                await store.disconnect()
            }
        }
    }
}
//
//#Preview {
//    NavigationStack {
//        CoinView()
//    }
//}
