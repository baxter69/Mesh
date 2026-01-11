//
//  MultipeerManager.swift
//  Mesh
//
//  Created by Владимир on 11.01.2026.
//

import SwiftUI
import MultipeerConnectivity
import Combine

// MARK: - Chat Message Model
struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let sender: String
    let isMine: Bool
}

// MARK: - Multipeer Manager (ObservableObject)
class MultipeerManager: NSObject, ObservableObject {
    private let myPeerId = MCPeerID(displayName: UIDevice.current.name)
    private let serviceType = "my-chat-swiftui"
    
    private var session: MCSession!
    private var advertiser: MCNearbyServiceAdvertiser!
    private var browser: MCNearbyServiceBrowser!
    
    @Published var messages: [ChatMessage] = []
    @Published var statusText = "Готов"
    @Published var isAdvertising = false
    @Published var isBrowsing = false
    
    override init() {
        super.init()
        setupSession()
    }
    
    deinit {
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
    }
    
    private func setupSession() {
        session = MCSession(peer: myPeerId, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        advertiser = MCNearbyServiceAdvertiser(peer: myPeerId, discoveryInfo: nil, serviceType: serviceType)
        advertiser.delegate = self
        browser = MCNearbyServiceBrowser(peer: myPeerId, serviceType: serviceType)
        browser.delegate = self
    }
    
    func startAdvertising() {
        advertiser.startAdvertisingPeer()
        isAdvertising = true
        statusText = "Рекламирую себя..."
    }
    
    func stopAdvertising() {
        advertiser.stopAdvertisingPeer()
        isAdvertising = false
        statusText = "Реклама остановлена"
    }
    
    func startBrowsing() {
        browser.startBrowsingForPeers()
        isBrowsing = true
        statusText = "Ищу пиров..."
    }
    
    func stopBrowsing() {
        browser.stopBrowsingForPeers()
        isBrowsing = false
        statusText = "Поиск остановлен"
    }
    
    func sendMessage(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Добавляем своё сообщение
        DispatchQueue.main.async {
            self.messages.append(ChatMessage(text: text, sender: "Я", isMine: true))
        }
        
        // Отправляем другим
        guard session.connectedPeers.count > 0 else {
            print("Нет подключённых пиров")
            return
        }
        
        if let data = text.data(using: .utf8) {
            do {
                try session.send(data, toPeers: session.connectedPeers, with: .reliable)
            } catch {
                print("Ошибка отправки: \(error)")
            }
        }
    }
}

// MARK: - MCSessionDelegate
extension MultipeerManager: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .connected:
                self.statusText = "Подключено к: \(peerID.displayName)"
            case .connecting:
                self.statusText = "Подключение к: \(peerID.displayName)..."
            case .notConnected:
                self.statusText = "Отключено от: \(peerID.displayName)"
            @unknown default:
                break
            }
        }
    }
    
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let text = String(data: data, encoding: .utf8) else { return }
        DispatchQueue.main.async {
            self.messages.append(ChatMessage(text: text, sender: peerID.displayName, isMine: false))
        }
    }
    
    // Остальные методы делегата (не используем)
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - Advertiser & Browser Delegates
extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Автоматически принимаем приглашения (для упрощения)
        DispatchQueue.main.async {
            invitationHandler(true, self.session)
        }
    }
}

extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        // Автоматически приглашаем найденного пира
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 10)
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            self.statusText = "Пир потерян: \(peerID.displayName)"
        }
    }
}
