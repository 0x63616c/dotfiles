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

    @Test func removesARuleByID() {
        var next = config
        next.remove(id: "example.dev")
        #expect(next.rules == [tickets])
    }

    @Test func aRuleWithAPathTakesOnlyLinksUnderIt() {
        let github = Rule(domain: "github.com", profile: "Personal", folder: "Default")
        let org = Rule(domain: "github.com", path: "/virtual-outfit-vault", profile: "Work", folder: "Profile 2")
        // The narrower rule wins wherever it sits in the list.
        for config in [Config(rules: [github, org]), Config(rules: [org, github])] {
            #expect(config.rule(for: URL(string: "https://github.com/Virtual-Outfit-Vault/vov/pull/7")!) == org)
            #expect(config.rule(for: URL(string: "https://github.com/virtual-outfit-vault")!) == org)
            #expect(config.rule(for: URL(string: "https://github.com/0x63616c/dotfiles")!) == github)
            #expect(config.rule(for: URL(string: "https://github.com/")!) == github)
        }
        #expect(Config(rules: [org]).rule(for: URL(string: "https://github.com/0x63616c/dotfiles")!) == nil)
    }

    @Test func aDomainRuleAndAPathRuleOnTheSameDomainAreSeparateRules() {
        var next = Config(rules: [Rule(domain: "github.com", profile: "Personal", folder: "Default")])
        let org = Rule(domain: "github.com", path: "/org", profile: "Work", folder: "Profile 2")
        next.set(org)
        #expect(next.rules.count == 2)
        next.remove(id: org.id)
        #expect(next.rules == [Rule(domain: "github.com", profile: "Personal", folder: "Default")])
    }
}
