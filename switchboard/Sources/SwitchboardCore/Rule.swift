import Foundation

/// Sends links on `domain` and its subdomains to one Chrome profile: `profile` is the name Chrome shows,
/// `folder` the profile's folder (`Profile 2`), which Chrome opens it by. Keeping the folder in the rule
/// means routing never needs to read Chrome's profile list, which macOS keeps from other apps.
public struct Rule: Codable, Hashable, Identifiable, Sendable {
    public var domain: String
    public var profile: String
    public var folder: String

    public var id: String { domain }

    public init(domain: String, profile: String, folder: String) {
        self.domain = domain
        self.profile = profile
        self.folder = folder
    }

    public init(domain: String, chromeProfile: ChromeProfile) {
        self.init(domain: domain, profile: chromeProfile.name, folder: chromeProfile.directory)
    }

    /// Whether `host` (lowercased, no trailing dot) is the domain or one of its subdomains.
    public func matches(host: String) -> Bool {
        host == domain || host.hasSuffix("." + domain)
    }

    /// The bare domain from what someone typed: a domain or a whole URL. Nil when there is none.
    public static func domain(from input: String) -> String? {
        let typed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !typed.isEmpty else { return nil }
        let url = typed.contains("://") ? typed : "https://" + typed
        guard let host = URLComponents(string: url)?.host else { return nil }
        let domain = host.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return domain.isEmpty ? nil : domain
    }
}
