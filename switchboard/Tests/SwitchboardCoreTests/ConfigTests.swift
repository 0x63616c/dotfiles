import Foundation
import Testing
@testable import SwitchboardCore

struct ConfigTests {
    let config = Config(rules: [
        Rule(domain: "tickets.example.dev", profile: "Profile 3"),
        Rule(domain: "example.dev", profile: "Profile 2"),
    ])

    @Test func routesAMatchingLinkToItsRulesProfile() {
        #expect(config.profile(for: URL(string: "https://admin.example.dev/members")!) == "Profile 2")
    }

    @Test func theFirstMatchingRuleWins() {
        #expect(config.profile(for: URL(string: "https://tickets.example.dev/TCKT-1")!) == "Profile 3")
    }

    @Test func ignoresCaseAndATrailingDotInTheHost() {
        #expect(config.profile(for: URL(string: "https://ADMIN.Example.Dev./")!) == "Profile 2")
    }

    @Test func leavesOtherLinksToChrome() {
        #expect(config.profile(for: URL(string: "https://github.com/")!) == nil)
        #expect(config.profile(for: URL(string: "https://notexample.dev/")!) == nil)
    }

    @Test func leavesLinksWithoutAHostToChrome() {
        #expect(config.profile(for: URL(string: "about:blank")!) == nil)
    }

    @Test func settingARuleForAKnownDomainReplacesItInPlace() {
        var next = config
        next.set(Rule(domain: "tickets.example.dev", profile: "Default"))
        #expect(next.rules == [
            Rule(domain: "tickets.example.dev", profile: "Default"),
            Rule(domain: "example.dev", profile: "Profile 2"),
        ])
    }

    @Test func settingARuleForANewDomainAppendsIt() {
        var next = config
        next.set(Rule(domain: "other.dev", profile: "Default"))
        #expect(next.rules.last == Rule(domain: "other.dev", profile: "Default"))
        #expect(next.rules.count == 3)
    }

    @Test func removesARuleByDomain() {
        var next = config
        next.remove(domain: "example.dev")
        #expect(next.rules == [Rule(domain: "tickets.example.dev", profile: "Profile 3")])
    }
}
