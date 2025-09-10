//
//  Message.swift
//  WebSocketTest
//
//  Created by Kanghos on 9/11/25.
//

import Foundation

struct Message: Identifiable {
    let id = UUID()
    let content: String

    init(content: String) {
        self.content = content
    }
}

extension String {
    func toMessage() -> Message {
        Message(content: self)
    }
}

extension BaseWebSocketClient.Result {
    func toMessage() -> Message {
        switch self {
        case .success(let data):
            if let content = String(data: data, encoding: .utf8) {
                return "🏔️: \(content)".toMessage()
            } else {
                return "Unable to parse received data".toMessage()
            }
        case .failure(let error):
            return String(describing: error).toMessage()
        }
    }
}
