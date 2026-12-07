import Foundation
import Testing
@testable import SwitchboardCore

struct ConfigStoreTests {
    let directory: URL
    let config = Config(rules: [Rule(domain: "example.dev", profile: "Work", folder: "Profile 2")])

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    @Test func aMissingFileIsAnEmptyConfig() throws {
        let store = ConfigStore(url: directory.appending(path: "config.json"))
        #expect(try store.load() == Config())
    }

    @Test func savesAndLoadsTheSameConfig() throws {
        let store = ConfigStore(url: directory.appending(path: "nested/config.json"))
        try store.save(config)
        #expect(try store.load() == config)
    }

    @Test func writesStableHumanReadableJSON() throws {
        let store = ConfigStore(url: directory.appending(path: "config.json"))
        try store.save(config)
        let text = try String(contentsOf: store.url, encoding: .utf8)
        #expect(text == """
            {
              "rules" : [
                {
                  "domain" : "example.dev",
                  "folder" : "Profile 2",
                  "profile" : "Work"
                }
              ]
            }

            """)
    }

    @Test func savingThroughASymlinkKeepsTheLinkAndUpdatesItsTarget() throws {
        let target = directory.appending(path: "repo/config.json")
        let link = directory.appending(path: "home/config.json")
        try FileManager.default.createDirectory(
            at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(
            at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{\"rules\":[]}".utf8).write(to: target)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)

        try ConfigStore(url: link).save(config)

        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: link.path) == target.path)
        #expect(try ConfigStore(url: target).load() == config)
    }

    @Test func aMalformedFileIsAnError() throws {
        let url = directory.appending(path: "config.json")
        try Data("not json".utf8).write(to: url)
        #expect(throws: (any Error).self) { try ConfigStore(url: url).load() }
    }
}
