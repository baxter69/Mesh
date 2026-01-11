//
//  ContentView.swift
//  Mesh
//
//  Created by Владимир on 11.01.2026.
//

import SwiftUI
import MultipeerConnectivity
import Combine

// MARK: - SwiftUI View
struct ContentView: View {
    @StateObject private var manager = MultipeerManager()
    @State private var messageText = ""
    
    var body: some View {
        VStack {
            // Статус
            Text(manager.statusText)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Чат
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(manager.messages) { msg in
                        HStack {
                            if msg.isMine {
                                Spacer()
                            }
                            Text("[\(msg.sender)]: \(msg.text)")
                                .padding(8)
                                .background(msg.isMine ? Color.blue.opacity(0.2) : Color.gray.opacity(0.2))
                                .cornerRadius(12)
                            if !msg.isMine {
                                Spacer()
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical, 4)
            
            // Ввод сообщения
            HStack {
                TextField("Сообщение", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("Отправить") {
                    manager.sendMessage(messageText)
                    messageText = ""
                }
                .disabled(messageText.isEmpty)
            }
            .padding(.horizontal)
            
            // Кнопки управления
            HStack {
                Button(manager.isAdvertising ? "Остановить рекламу" : "Рекламировать") {
                    if manager.isAdvertising {
                        manager.stopAdvertising()
                    } else {
                        manager.startAdvertising()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                
                Button(manager.isBrowsing ? "Остановить поиск" : "Искать пиров") {
                    if manager.isBrowsing {
                        manager.stopBrowsing()
                    } else {
                        manager.startBrowsing()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            .padding()
        }
        .navigationTitle("Mesh Chat")
    }
}
