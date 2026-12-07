import Foundation
import Testing
@testable import SwitchboardCore

struct ChromeProfileTests {
    @Test func listsChromesProfilesByName() throws {
        let localState = Data("""
            {"profile": {"last_used": "Profile 1", "info_cache": {
              "Profile 2": {"name": "Work", "user_name": "someone@example.dev"},
              "Default": {"name": "Personal"},
              "Profile 1": {"name": "Alt"}
            }}, "other": 1}
            """.utf8)
        #expect(try ChromeProfile.list(localState: localState) == [
            ChromeProfile(directory: "Profile 1", name: "Alt"),
            ChromeProfile(directory: "Default", name: "Personal"),
            ChromeProfile(directory: "Profile 2", name: "Work"),
        ])
    }

    let profiles = [
        ChromeProfile(directory: "Default", name: "Personal"),
        ChromeProfile(directory: "Profile 2", name: "Work"),
    ]

    @Test func findsAProfilesFolderByItsName() {
        #expect(ChromeProfile.directory(named: "Work", in: profiles) == "Profile 2")
    }

    @Test func acceptsAFolderNameToo() {
        #expect(ChromeProfile.directory(named: "Profile 2", in: profiles) == "Profile 2")
    }

    @Test func findsNoFolderForAnUnknownProfile() {
        #expect(ChromeProfile.directory(named: "Gone", in: profiles) == nil)
    }

    @Test func aFileWithoutProfilesIsAnError() {
        #expect(throws: (any Error).self) { try ChromeProfile.list(localState: Data("{}".utf8)) }
    }
}
