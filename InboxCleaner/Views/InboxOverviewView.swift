import SwiftUI

struct InboxOverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        List {
            if model.scannedMessageCount > 0 {
                Section {
                    HStack {
                        StatView(value: model.scannedMessageCount, label: "messages scanned")
                        Divider()
                        StatView(value: model.groups.count, label: "senders found")
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            ForEach(MailCategory.allCases) { category in
                let groups = model.groups.filter { $0.category == category }
                if !groups.isEmpty {
                    Section {
                        ForEach(groups) { group in
                            NavigationLink(value: group) {
                                SenderGroupRow(group: group)
                            }
                        }
                    } header: {
                        Label(category.title, systemImage: category.symbolName)
                    }
                }
            }
        }
        .navigationTitle("Your Inbox")
        .navigationDestination(for: SenderGroup.self) { group in
            SenderGroupDetailView(group: group)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .refreshable { await model.scan() }
        .overlay {
            if model.isScanning && model.groups.isEmpty {
                ProgressView("Scanning your inbox…")
            } else if !model.isScanning && model.groups.isEmpty && model.scannedMessageCount > 0 {
                ContentUnavailableView(
                    "All clean!",
                    systemImage: "sparkles",
                    description: Text("No clutter found in your most recent \(model.scannedMessageCount) messages.")
                )
            }
        }
        .task {
            if model.groups.isEmpty {
                await model.scan()
            }
        }
    }
}

private struct StatView: View {
    let value: Int
    let label: String

    var body: some View {
        VStack {
            Text("\(value)")
                .font(.title.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SenderGroupRow: View {
    let group: SenderGroup

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(group.senderName)
                    .font(.headline)
                    .lineLimit(1)
                Text(group.latestSubject)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text("\(group.messageCount)")
                .font(.subheadline.bold())
                .monospacedDigit()
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.tint.opacity(0.15), in: Capsule())
        }
    }
}
