import Foundation
import Testing
@testable import SwitchboardCore

struct RuleTests {
    let rule = Rule(domain: "example.dev", profile: "Work", folder: "Profile 2")

    @Test func matchesTheDomainAndItsSubdomains() {
        #expect(rule.matches(host: "example.dev"))
        #expect(rule.matches(host: "tickets.example.dev"))
        #expect(rule.matches(host: "a.b.example.dev"))
    }

    @Test func doesNotMatchOtherDomainsEndingTheSame() {
        #expect(!rule.matches(host: "notexample.dev"))
        #expect(!rule.matches(host: "example.dev.evil.com"))
    }

    @Test func takesItsProfileFromAChromeProfile() {
        let rule = Rule(domain: "example.dev", chromeProfile: ChromeProfile(directory: "Profile 2", name: "Work"))
        #expect(rule == Rule(domain: "example.dev", profile: "Work", folder: "Profile 2"))
    }

    @Test func aPathNarrowsTheRuleToWholeSegmentsIgnoringCase() {
        let org = Rule(domain: "github.com", path: "/Virtual-Outfit-Vault", profile: "Work", folder: "Profile 2")
        #expect(org.matches(host: "github.com", path: "/Virtual-Outfit-Vault"))
        #expect(org.matches(host: "github.com", path: "/virtual-outfit-vault/vov/pull/1"))
        #expect(!org.matches(host: "github.com", path: "/virtual-outfit-vault-fork"))
        #expect(!org.matches(host: "github.com", path: "/someone/else"))
        #expect(!org.matches(host: "github.com", path: "/"))
        #expect(!org.matches(host: "gitlab.com", path: "/virtual-outfit-vault"))
    }

    @Test func storesThePathNormalized() {
        let rule = Rule(domain: "github.com", path: "Org/Repo/", profile: "Work", folder: "Profile 2")
        #expect(rule.path == "/org/repo")
        #expect(rule.label == "github.com/org/repo")
        #expect(Rule(domain: "github.com", path: "/", profile: "Work", folder: "Profile 2").path == nil)
    }

    @Test func aHandEditedPathStillMatches() throws {
        let json = #"{"domain":"github.com","path":"Org/","profile":"Work","folder":"Profile 2"}"#
        let rule = try JSONDecoder().decode(Rule.self, from: Data(json.utf8))
        #expect(rule.matches(host: "github.com", path: "/org/repo"))
    }

    @Test(arguments: [
        ("example.dev", "example.dev", nil),
        ("  Tickets.Example.DEV ", "tickets.example.dev", nil),
        ("https://tickets.example.dev/TCKT-1?x=1#top", "tickets.example.dev", "/tckt-1"),
        ("example.dev/some/path/", "example.dev", "/some/path"),
        ("github.com/Virtual-Outfit-Vault", "github.com", "/virtual-outfit-vault"),
        ("example.dev.", "example.dev", nil),
        ("https://example.dev/", "example.dev", nil),
    ] as [(String, String, String?)])
    func takesTheDomainAndPathFromWhatWasTyped(typed: String, domain: String, path: String?) throws {
        let target = try #require(Rule.target(from: typed))
        #expect(target.domain == domain)
        #expect(target.path == path)
    }

    @Test(arguments: ["", "   ", "https://"])
    func findsNoDomainInBlankInput(typed: String) {
        #expect(Rule.target(from: typed) == nil)
    }
}
