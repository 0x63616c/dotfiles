import SwiftUI

struct HeaderView: View {
    let switchboard: Switchboard

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.triangle.branch")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.tint)
                .frame(width: 38, height: 38)
                .glassEffect(.regular.tint(.accentColor.opacity(0.2)), in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text("Switchboard").font(.headline)
                Text(switchboard.isDefaultBrowser ? "Routing your links" : "Not your default browser")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !switchboard.isDefaultBrowser {
                Button("Make default") {
                    Task { await switchboard.makeDefaultBrowser() }
                }
                .buttonStyle(.glassProminent)
            }
        }
    }
}
