import Foundation

/// A Chrome profile: its folder (what Chrome's `--profile-directory` takes) and the name Chrome shows.
public struct ChromeProfile: Hashable, Identifiable, Sendable {
    public let directory: String
    public let name: String

    public var id: String { directory }

    public init(directory: String, name: String) {
        self.directory = directory
        self.name = name
    }

    public static var localStateURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/Google/Chrome/Local State")
    }

    /// The folder of the profile Chrome shows as `name`. A folder name (`Profile 2`) is accepted too.
    public static func directory(named name: String, in profiles: [ChromeProfile]) -> String? {
        (profiles.first { $0.name == name } ?? profiles.first { $0.directory == name })?.directory
    }

    /// The profiles listed in Chrome's `Local State` file, sorted by name.
    public static func list(localState: Data) throws -> [ChromeProfile] {
        try JSONDecoder().decode(LocalState.self, from: localState).profile.infoCache
            .map { ChromeProfile(directory: $0.key, name: $0.value.name) }
            .sorted { ($0.name, $0.directory) < ($1.name, $1.directory) }
    }
}

private struct LocalState: Decodable {
    struct Profiles: Decodable {
        let infoCache: [String: Info]

        enum CodingKeys: String, CodingKey {
            case infoCache = "info_cache"
        }
    }

    struct Info: Decodable {
        let name: String
    }

    let profile: Profiles
}
