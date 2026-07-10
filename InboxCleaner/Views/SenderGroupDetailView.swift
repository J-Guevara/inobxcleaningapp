import SwiftUI

struct SenderGroupDetailView: View {
    let group: SenderGroup

    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showTrashConfirmation = false

    var body: some View {
        List {
            Section {
                LabeledContent("Sender", value: group.senderName)
                LabeledContent("Email", value: group.senderEmail)
                LabeledContent("Messages in inbox", value: "\(group.messageCount)")
                LabeledContent("Latest", value: group.latestSubject)
            }

            Section("Clean up") {
                if let unsubscribeURL = group.unsubscribeURL {
                    Button {
                        openURL(unsubscribeURL)
                    } label: {
                        Label("Unsubscribe", systemImage: "bell.slash")
                    }
                }

                Button {
                    Task {
                        if await model.archiveAll(in: group) { dismiss() }
                    }
                } label: {
                    Label("Archive all \(group.messageCount)", systemImage: "archivebox")
                }

                Button(role: .destructive) {
                    showTrashConfirmation = true
                } label: {
                    Label("Move all \(group.messageCount) to Trash", systemImage: "trash")
                }
            } footer: {
                Text("Archiving removes messages from your inbox but keeps them in Gmail. Trashed messages stay recoverable in Gmail's Trash for 30 days. Nothing is ever permanently deleted.")
            }

            Section {
                Button {
                    model.protect(group.senderEmail)
                    dismiss()
                } label: {
                    Label("Protect this sender", systemImage: "checkmark.shield")
                }
            } footer: {
                Text("Protected senders are hidden from cleanup suggestions and never touched by bulk actions.")
            }
        }
        .navigationTitle(group.senderName)
        .navigationBarTitleDisplayMode(.inline)
        .disabled(model.isWorking)
        .overlay {
            if model.isWorking {
                ProgressView("Cleaning…")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .confirmationDialog(
            "Move \(group.messageCount) messages to Trash?",
            isPresented: $showTrashConfirmation,
            titleVisibility: .visible
        ) {
            Button("Move to Trash", role: .destructive) {
                Task {
                    if await model.moveAllToTrash(in: group) { dismiss() }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("They stay recoverable in Gmail's Trash for 30 days.")
        }
    }
}
