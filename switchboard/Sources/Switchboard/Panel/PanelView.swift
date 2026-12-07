import AppKit
import SwiftUI

/// The menu bar panel.
struct PanelView: View {
    let switchboard: Switchboard

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(alignment: .leading, spacing: 16) {
                HeaderView(switchboard: switchboard)
                RulesView(switchboard: switchboard)
                if !switchboard.recent.isEmpty {
                    RecentView(switchboard: switchboard)
                }
                if switchboard.cannotReadProfiles {
                    FullDiskAccessView()
                }
                if let problem = switchboard.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
                FooterView(switchboard: switchboard)
            }
            .padding(16)
        }
        .frame(width: 380)
        .onAppear { switchboard.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            switchboard.refresh()
        }
    }
}
