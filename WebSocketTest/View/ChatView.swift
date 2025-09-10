//
//  ChatView.swift
//  WebSocketTest
//
//  Created by kangho lee on 8/23/25.
//

import SwiftUI

struct ChatView: View {
    @State private var socket = BaseWebSocketClient(request: URLRequest(url: URL(string: "wss://echo.websocket.org")!), session: .shared, healthInterval: .seconds(60))
    @State private var text = ""
    @State var isConnected = false
    @State var isLoading = false
    @State var messages: [Message] = []

    var body: some View {
        VStack {
            header

            List(messages) { message in
                Text(message.content)
            }
            .listStyle(.plain)
            .scrollIndicators(.never)
        }
        .safeAreaInset(edge: .bottom, content: {
            InputView
        })
        .task {
            Task {
                for await state in socket.state {
                    messages.append(("log: " + String(describing: state)).toMessage())
                }
            }

            Task {
                for await message in socket.incoming {
                    messages.append(message.toMessage())
                }
            }
        }
    }

    @ViewBuilder
    var header: some View {
        HStack {
            Circle()
                .foregroundStyle(isConnected ? .green : .red)
                .frame(width: 10)
            Text("채팅방")

            Button(isConnected ? "종료" : "연결") {
                Task {
                    await connectButtonTap()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(alignment: .trailing)
    }

    @ViewBuilder
    var InputView: some View {
        HStack {
            TextField("메세지 입력하세요", text: $text)
                .padding()

            Button {
                Task {
                    await send()
                }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .resizable()
                    .frame(width: 35, height: 35)
            }
            .disabled(!isConnected || isLoading || text.isEmpty)
            .frame(width: 44, height: 44)
            .padding(.horizontal, 8)
        }
        .background {
            RoundedRectangle(cornerRadius: 30)
                .stroke(Color.gray, lineWidth: 1)
        }
        .padding([.horizontal, .top])
        .background(.bar)
    }
}

extension ChatView {
    func connectButtonTap() async {
        do {
            if isConnected {
                await socket.close()
                isConnected = false
            } else {
                messages.removeAll()
                try await socket.connect()
                isConnected = true
            }
        } catch {

        }
    }

    func send() async {
        defer { isLoading = false }
        do {
            isLoading = true
            try await socket.send(Data(text.utf8))
            messages.append(("🙋‍♂️: " + text).toMessage())
            text = ""
        } catch {
            print(error)
        }
    }
}

#Preview {
    ChatView()
}
