import AppKit
import Observation
import ServiceManagement
import SwitchboardCore

/// The app's state: the rules on disk, Chrome's profiles, and the links routed since launch.
@MainActor
@Observable
final class Switchboard {
    private(set) var config = Config()
    private(set) var profiles: [ChromeProfile] = []
    private(set) var recent: [RoutedLink] = []
    private(set) var problem: String?
    private(set) var isDefaultBrowser = false
    private(set) var opensAtLogin = false

    private let store = ConfigStore.standard
    private let chrome = Chrome()

    func refresh() {
        loadConfig()
        profiles = (try? ChromeProfile.list(localState: Data(contentsOf: ChromeProfile.localStateURL))) ?? []
        let handler = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)
        isDefaultBrowser = handler.flatMap { Bundle(url: $0)?.bundleIdentifier } == Bundle.main.bundleIdentifier
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Opens a link in the profile its rule names. The config is re-read first, so edits made
    /// outside the app (a \`git pull\` in dotfiles) apply to the next link.
    func open(_ url: URL) {
        loadConfig()
        let profile = config.profile(for: url)
        do {
            try chrome.open(url, profile: profile)
        } catch {
            problem = error.localizedDescription
        }
        recent.insert(RoutedLink(url: url, profile: profile), at: 0)
        recent = Array(recent.prefix(8))
    }

    func set(_ rule: Rule) {
        var next = config
        next.set(rule)
        save(next)
    }

    func remove(_ rule: Rule) {
        var next = config
        next.remove(domain: rule.domain)
        save(next)
    }

    func profileName(_ directory: String?) -> String {
        guard let directory else { return "Chrome" }
        return profiles.first { $0.directory == directory }?.name ?? directory
    }

    func makeDefaultBrowser() async {
        for scheme in ["http", "https"] {
            do {
                try await NSWorkspace.shared.setDefaultApplication(
                    at: Bundle.main.bundleURL, toOpenURLsWithScheme: scheme)
            } catch {
                problem = error.localizedDescription
            }
        }
        refresh()
    }

    func setOpensAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            problem = error.localizedDescription
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func loadConfig() {
        do {
            config = try store.load()
            problem = nil
        } catch {
            problem = "config.json: \(error.localizedDescription)"
        }
    }

    private func save(_ next: Config) {
        do {
            try store.save(next)
            config = next
            problem = nil
        } catch {
            problem = "config.json: \(error.localizedDescription)"
        }
    }
}
