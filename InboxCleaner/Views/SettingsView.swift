import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showDisconnectConfirmation = false

    var body: some View {
        List {
            Section {
                let senders = Array(model.protectedSenders).sorted()
                if senders.isEmpty {
                    Text("No protected senders yet. Protect a sender from its detail screen to keep it out of cleanups.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(senders, id: \.self) { sender in
                        Text(sender)
                    }
                    .onDelete { offsets in
                        for offset in offsets {
                            model.unprotect(senders[offset])
                        }
                    }
                }
            } header: {
                Text("Protected senders")
            } footer: {
                Text("Bulk actions never touch protected senders. Swipe to remove protection.")
            }

            Section {
                Link(destination: AppConfig.privacyPolicyURL) {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
            } footer: {
                Text("Inbox Cleaner reads only email headers, processes everything on this device, and never sends your data anywhere else.")
            }

            Section {
                Button(role: .destructive) {
                    showDisconnectConfirmation = true
                } label: {
                    Label("Disconnect & erase data", systemImage: "xmark.circle")
                }
            } footer: {
                Text("Revokes this app's access to your Gmail account and erases all data stored on this device.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog(
            "Disconnect your Gmail account?",
            isPresented: $showDisconnectConfirmation,
            titleVisibility: .visible
        ) {
            Button("Disconnect & erase", role: .destructive) {
                Task {
                    await model.disconnectAndErase()
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your emails are not affected. The app forgets everything it knows.")
        }
    }
}
