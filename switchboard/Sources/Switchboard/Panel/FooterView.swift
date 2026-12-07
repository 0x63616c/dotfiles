import AppKit
import SwiftUI

struct FooterView: View {
    let switchboard: Switchboard

    var body: some View {
        HStack {
            Toggle(
                "Open at login",
                isOn: Binding(get: { switchboard.opensAtLogin }, set: { switchboard.setOpensAtLogin($0) }))
                .toggleStyle(.switch)
                .controlSize(.small)
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
                .buttonStyle(.glass)
        }
    }
}

struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }
}
