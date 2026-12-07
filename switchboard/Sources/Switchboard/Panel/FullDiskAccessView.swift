import AppKit
import SwiftUI

/// macOS keeps Chrome's profile list from other apps until Switchboard has Full Disk Access. Links still
/// route without it (rules keep their profile's folder); only picking a profile needs the list.
struct FullDiskAccessView: View {
    private let settings = URL(
        string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Switchboard can't read Chrome's profiles", systemImage: "lock.fill")
                .font(.callout.weight(.semibold))
            Text("Links still open in the right profile. To pick profiles here, turn on Switchboard in Full Disk Access.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Button("Open Full Disk Access") { NSWorkspace.shared.open(settings) }
                .buttonStyle(.glassProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .glassEffect(.regular.tint(.orange.opacity(0.2)), in: .rect(cornerRadius: 12))
    }
}
