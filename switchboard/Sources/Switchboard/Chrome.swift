import AppKit

/// Opens links in Google Chrome, in a chosen profile (by folder) or in Chrome's usual (last used) one.
struct Chrome {
    enum Failure: LocalizedError {
        case notInstalled

        var errorDescription: String? { "Google Chrome is not installed." }
    }

    /// With a profile, a second Chrome process starts with `--profile-directory` and hands the link to
    /// the running Chrome, which opens it in that profile (what `open -na "Google Chrome" --args` does).
    func open(_ url: URL, profile directory: String?) throws {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") else {
            throw Failure.notInstalled
        }
        let configuration = NSWorkspace.OpenConfiguration()
        if let directory {
            configuration.createsNewApplicationInstance = true
            configuration.arguments = ["--profile-directory=\(directory)", url.absoluteString]
            NSWorkspace.shared.openApplication(at: app, configuration: configuration) { _, error in
                if let error { log.error("Chrome did not open: \(error.localizedDescription, privacy: .public)") }
            }
        } else {
            NSWorkspace.shared.open([url], withApplicationAt: app, configuration: configuration) { _, error in
                if let error { log.error("Chrome did not open: \(error.localizedDescription, privacy: .public)") }
            }
        }
    }
}
