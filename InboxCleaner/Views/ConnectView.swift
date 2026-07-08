import SwiftUI

struct ConnectView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isConnecting = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "tray.full.fill")
                .font(.system(size: 72))
                .foregroundStyle(.tint)

            VStack(spacing: 8) {
                Text("Inbox Cleaner")
                    .font(.largeTitle.bold())
                Text("Unsubscribe, archive, and tidy up\nhundreds of emails in a few taps.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 12) {
                Label("Everything happens on your device", systemImage: "iphone.and.arrow.forward")
                Label("Only email headers are read, never bodies", systemImage: "envelope.badge.shield.half.filled")
                Label("Nothing is ever permanently deleted", systemImage: "arrow.uturn.backward.circle")
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            Spacer()

            Button {
                isConnecting = true
                Task {
                    await model.connect()
                    isConnecting = false
                }
            } label: {
                if isConnecting {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Connect your Gmail")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isConnecting)
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
    }
}

#Preview {
    NavigationStack {
        ConnectView().environmentObject(AppModel())
    }
}
