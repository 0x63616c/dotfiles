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
    private(set) var cannotReadProfiles = false
    private(set) var isDefaultBrowser = false
    private(set) var opensAtLogin = false

    private let store = ConfigStore.standard
    private let chrome = Chrome()

    init() {
        refresh()
    }

    func refresh() {
        loadConfig()
        loadProfiles()
        let handler = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)
        isDefaultBrowser = handler.flatMap { Bundle(url: $0)?.bundleIdentifier } == Bundle.main.bundleIdentifier
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Opens a link in the profile its rule names. The config and Chrome's profiles are re-read first,
    /// so edits made outside the app (a `git pull` in dotfiles, a renamed profile) apply to the next link.
    func open(_ url: URL) {
        loadConfig()
        loadProfiles()
        let profile = config.profile(for: url)
        let directory = profile.flatMap { ChromeProfile.directory(named: $0, in: profiles) }
        log.notice("Rule profile: \(profile ?? "none", privacy: .public), folder: \(directory ?? "none", privacy: .public)")
        if let profile, directory == nil {
            problem = "No Chrome profile is named \(profile)."
        }
        do {
            try chrome.open(url, profile: directory)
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

    private func loadProfiles() {
        do {
            profiles = try ChromeProfile.list(localState: Data(contentsOf: ChromeProfile.localStateURL))
            cannotReadProfiles = false
        } catch {
            log.error("Chrome's profiles did not load: \(String(describing: error), privacy: .public)")
            profiles = []
            cannotReadProfiles = true
        }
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
