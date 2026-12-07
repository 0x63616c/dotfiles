import Testing
@testable import SwitchboardCore

struct RuleTests {
    let rule = Rule(domain: "example.dev", profile: "Profile 2")

    @Test func matchesTheDomainAndItsSubdomains() {
        #expect(rule.matches(host: "example.dev"))
        #expect(rule.matches(host: "tickets.example.dev"))
        #expect(rule.matches(host: "a.b.example.dev"))
    }

    @Test func doesNotMatchOtherDomainsEndingTheSame() {
        #expect(!rule.matches(host: "notexample.dev"))
        #expect(!rule.matches(host: "example.dev.evil.com"))
    }

    @Test(arguments: [
        ("example.dev", "example.dev"),
        ("  Tickets.Example.DEV ", "tickets.example.dev"),
        ("https://tickets.example.dev/TCKT-1?x=1", "tickets.example.dev"),
        ("example.dev/some/path", "example.dev"),
        ("example.dev.", "example.dev"),
    ])
    func takesTheDomainFromWhatWasTyped(typed: String, domain: String) {
        #expect(Rule.domain(from: typed) == domain)
    }

    @Test(arguments: ["", "   ", "https://"])
    func findsNoDomainInBlankInput(typed: String) {
        #expect(Rule.domain(from: typed) == nil)
    }
}
