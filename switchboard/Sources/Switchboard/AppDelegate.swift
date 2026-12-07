import AppKit

/// Receives every link macOS hands to the default browser.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let switchboard = Switchboard()

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(openLink(_:withReply:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL))
    }

    @objc private func openLink(_ event: NSAppleEventDescriptor, withReply reply: NSAppleEventDescriptor) {
        guard let text = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: text)
        else {
            log.error("Received a link event without a URL")
            return
        }
        log.notice("Received a link to \(url.host() ?? "?", privacy: .public)")
        switchboard.open(url)
    }
}
