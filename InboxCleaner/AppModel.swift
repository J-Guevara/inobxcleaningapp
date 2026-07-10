import Foundation
import SwiftUI

/// Single source of truth for the UI: connection state, scan results,
/// protected senders, and the bulk actions.
@MainActor
final class AppModel: ObservableObject {
    @Published var isConnected: Bool
    @Published var isScanning = false
    @Published var isWorking = false
    @Published var groups: [SenderGroup] = []
    @Published var scannedMessageCount = 0
    @Published var errorMessage: String?
    @Published private(set) var protectedSenders: Set<String>

    private let auth = GoogleOAuth()
    private lazy var api = GmailAPI { [auth] in try await auth.validAccessToken() }

    private static let protectedSendersKey = "protectedSenders"

    init() {
        isConnected = auth.isConnected
        let stored = UserDefaults.standard.stringArray(forKey: Self.protectedSendersKey) ?? []
        protectedSenders = Set(stored)
    }

    // MARK: - Connection

    func connect() async {
        do {
            try await auth.connect()
            isConnected = true
            await scan()
        } catch OAuthError.canceled {
            // User closed the sign-in sheet; not an error worth surfacing.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// "Disconnect & erase" — revokes the Google grant and wipes every trace
    /// of the account from the device.
    func disconnectAndErase() async {
        await auth.disconnect()
        isConnected = false
        groups = []
        scannedMessageCount = 0
    }

    // MARK: - Scanning

    func scan() async {
        guard isConnected, !isScanning else { return }
        isScanning = true
        defer { isScanning = false }
        do {
            let ids = try await api.listInboxMessageIDs(limit: AppConfig.scanLimit)
            let messages = try await api.fetchMetadata(ids: ids)
            scannedMessageCount = messages.count
            groups = InboxScanner.group(messages: messages, protectedSenders: protectedSenders)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Bulk actions

    /// Removes the group's messages from the inbox without deleting them.
    func archiveAll(in group: SenderGroup) async -> Bool {
        await modify(group: group, add: [], remove: ["INBOX"])
    }

    /// Moves the group's messages to Gmail's Trash (recoverable for 30 days).
    func moveAllToTrash(in group: SenderGroup) async -> Bool {
        await modify(group: group, add: ["TRASH"], remove: ["INBOX"])
    }

    private func modify(group: SenderGroup, add: [String], remove: [String]) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        do {
            try await api.batchModify(ids: group.messageIDs, addLabelIDs: add, removeLabelIDs: remove)
            groups.removeAll { $0.id == group.id }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Protected senders

    func protect(_ senderEmail: String) {
        protectedSenders.insert(senderEmail)
        persistProtectedSenders()
        groups.removeAll { $0.senderEmail == senderEmail }
    }

    func unprotect(_ senderEmail: String) {
        protectedSenders.remove(senderEmail)
        persistProtectedSenders()
    }

    private func persistProtectedSenders() {
        UserDefaults.standard.set(Array(protectedSenders).sorted(), forKey: Self.protectedSendersKey)
    }
}
