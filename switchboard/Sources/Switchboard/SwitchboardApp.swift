import SwiftUI

@main
struct SwitchboardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Switchboard", systemImage: "arrow.triangle.branch") {
            PanelView(switchboard: appDelegate.switchboard)
        }
        .menuBarExtraStyle(.window)
    }
}
