import Foundation

/// Switchboard's rules, as stored in `~/.config/switchboard/config.json`.
public struct Config: Codable, Equatable, Sendable {
    public var rules: [Rule]

    public init(rules: [Rule] = []) {
        self.rules = rules
    }

    /// The rule a link follows, or nil to open it in Chrome's usual (last used) profile.
    public func rule(for url: URL) -> Rule? {
        guard let host = url.host()?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")),
              !host.isEmpty
        else { return nil }
        return rules.first { $0.matches(host: host) }
    }

    /// Adds the rule, or replaces the one for the same domain in place.
    public mutating func set(_ rule: Rule) {
        if let index = rules.firstIndex(where: { $0.domain == rule.domain }) {
            rules[index] = rule
        } else {
            rules.append(rule)
        }
    }

    public mutating func remove(domain: String) {
        rules.removeAll { $0.domain == domain }
    }
}
