import Foundation

/// Reads and writes the config file. A missing file is an empty config.
public struct ConfigStore: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public static var standard: ConfigStore {
        ConfigStore(url: FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".config/switchboard/config.json"))
    }

    public func load() throws -> Config {
        guard FileManager.default.fileExists(atPath: url.path) else { return Config() }
        return try JSONDecoder().decode(Config.self, from: Data(contentsOf: url))
    }

    /// Writes through a symlink, so a config linked into the dotfiles repo stays linked and the edit
    /// lands in the repo. Sorted keys and a trailing newline keep diffs small.
    public func save(_ config: Config) throws {
        let target = url.resolvingSymlinksInPath()
        try FileManager.default.createDirectory(
            at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data = try encoder.encode(config)
        data.append(0x0A)
        try data.write(to: target, options: .atomic)
    }
}
