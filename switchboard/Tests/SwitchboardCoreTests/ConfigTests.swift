import Foundation
import Testing
@testable import SwitchboardCore

struct ConfigTests {
    let tickets = Rule(domain: "tickets.example.dev", profile: "Tickets", folder: "Profile 3")
    let work = Rule(domain: "example.dev", profile: "Work", folder: "Profile 2")
    var config: Config { Config(rules: [tickets, work]) }

    @Test func routesAMatchingLinkByItsRule() {
        #expect(config.rule(for: URL(string: "https://admin.example.dev/members")!) == work)
    }

    @Test func theFirstMatchingRuleWins() {
        #expect(config.rule(for: URL(string: "https://tickets.example.dev/TCKT-1")!) == tickets)
    }

    @Test func ignoresCaseAndATrailingDotInTheHost() {
        #expect(config.rule(for: URL(string: "https://ADMIN.Example.Dev./")!) == work)
    }

    @Test func leavesOtherLinksToChrome() {
        #expect(config.rule(for: URL(string: "https://github.com/")!) == nil)
        #expect(config.rule(for: URL(string: "https://notexample.dev/")!) == nil)
    }

    @Test func leavesLinksWithoutAHostToChrome() {
        #expect(config.rule(for: URL(string: "about:blank")!) == nil)
    }

    @Test func settingARuleForAKnownDomainReplacesItInPlace() {
        var next = config
        let personal = Rule(domain: "tickets.example.dev", profile: "Personal", folder: "Default")
        next.set(personal)
        #expect(next.rules == [personal, work])
    }

    @Test func settingARuleForANewDomainAppendsIt() {
        var next = config
        let other = Rule(domain: "other.dev", profile: "Personal", folder: "Default")
        next.set(other)
        #expect(next.rules == [tickets, work, other])
    }

    @Test func removesARuleByDomain() {
        var next = config
        next.remove(domain: "example.dev")
        #expect(next.rules == [tickets])
    }
}
