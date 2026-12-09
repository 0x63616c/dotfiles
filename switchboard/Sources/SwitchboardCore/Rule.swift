import Foundation

/// Sends links on `domain` and its subdomains to one Chrome profile: `profile` is the name Chrome shows,
/// `folder` the profile's folder (`Profile 2`), which Chrome opens it by. Keeping the folder in the rule
/// means routing never needs to read Chrome's profile list, which macOS keeps from other apps.
///
/// A `path` (`/virtual-outfit-vault`) narrows the rule to links at or under that path, compared by whole
/// segments and ignoring case, so `github.com` + `/virtual-outfit-vault` takes one GitHub organization and
/// leaves the rest of GitHub to other rules.
public struct Rule: Codable, Hashable, Identifiable, Sendable {
    public var domain: String
    public var path: String?
    public var profile: String
    public var folder: String

    public var id: String { label }

    /// The domain and path as typed: `github.com/virtual-outfit-vault`.
    public var label: String { domain + (pathPrefix ?? "") }

    public init(domain: String, path: String? = nil, profile: String, folder: String) {
        self.domain = domain
        self.path = path.flatMap(Rule.normalizedPath)
        self.profile = profile
        self.folder = folder
    }

    public init(domain: String, path: String? = nil, chromeProfile: ChromeProfile) {
        self.init(domain: domain, path: path, profile: chromeProfile.name, folder: chromeProfile.directory)
    }

    /// The path in the form matching uses (`/a/b`, lowercased), also when config.json was edited by hand.
    var pathPrefix: String? { path.flatMap(Rule.normalizedPath) }

    /// How narrow the rule is: a longer path beats a shorter one, and any path beats none.
    var specificity: Int { pathPrefix?.count ?? 0 }

    /// Whether `host` (lowercased, no trailing dot) is the domain or one of its subdomains and, when the rule
    /// has a path, `path` is that path or below it.
    public func matches(host: String, path urlPath: String = "/") -> Bool {
        guard host == domain || host.hasSuffix("." + domain) else { return false }
        guard let prefix = pathPrefix else { return true }
        let path = urlPath.lowercased()
        return path == prefix || path.hasPrefix(prefix + "/")
    }

    /// The domain and path from what someone typed: a domain, `domain/path`, or a whole URL (its query and
    /// fragment are dropped). Nil when there is no domain.
    public static func target(from input: String) -> (domain: String, path: String?)? {
        let typed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { return nil }
        let url = typed.contains("://") ? typed : "https://" + typed
        guard let components = URLComponents(string: url), let host = components.host?.lowercased() else {
            return nil
        }
        let domain = host.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return domain.isEmpty ? nil : (domain, normalizedPath(components.path))
    }

    /// `/a/b` from `a/b/`, `/A/B` and the like; nil for an empty path or `/`.
    static func normalizedPath(_ path: String) -> String? {
        let trimmed = path.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return trimmed.isEmpty ? nil : "/" + trimmed
    }
}
