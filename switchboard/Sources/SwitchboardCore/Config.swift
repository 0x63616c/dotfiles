import Foundation

/// Switchboard's rules, as stored in `~/.config/switchboard/config.json`.
public struct Config: Codable, Equatable, Sendable {
    public var rules: [Rule]

    public init(rules: [Rule] = []) {
        self.rules = rules
    }

    /// The rule a link follows, or nil to open it in Chrome's usual (last used) profile. Of the rules that
    /// match, the one with the longest path wins (`github.com/org` over `github.com`); between equally
    /// narrow rules, the first.
    public func rule(for url: URL) -> Rule? {
        guard let host = url.host()?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")),
              !host.isEmpty
        else { return nil }
        let path = url.path(percentEncoded: false)
        var best: Rule?
        for rule in rules where rule.matches(host: host, path: path) {
            if rule.specificity > (best?.specificity ?? -1) {
                best = rule
            }
        }
        return best
    }

    /// Adds the rule, or replaces the one for the same domain and path in place.
    public mutating func set(_ rule: Rule) {
        if let index = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[index] = rule
        } else {
            rules.append(rule)
        }
    }

    public mutating func remove(id: Rule.ID) {
        rules.removeAll { $0.id == id }
    }
}
