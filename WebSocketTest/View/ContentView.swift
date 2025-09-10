//
//  ContentView.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import SwiftUI

enum Sidebar: String, CaseIterable, Identifiable {
    case chat = "채팅"
    case coin = "코인"

    var id: String { rawValue }
}

struct ContentView: View {
    @State var selected: Sidebar?

    var body: some View {
        NavigationSplitView(preferredCompactColumn: .constant(.sidebar)) {
            List(Sidebar.allCases, selection: $selected) { menu in
                NavigationLink(menu.rawValue, value: menu)
            }
            .navigationTitle("WebSocket")
        } detail: {
            NavigationStack {
                if let selected {
                    switch selected {
                    case .chat:
                        ChatView()
                    case .coin:
                        CoinView()
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
