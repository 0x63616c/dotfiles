import Foundation

/// A link Switchboard opened, and the name of the profile it went to (nil: Chrome's usual profile).
struct RoutedLink: Identifiable {
    let id = UUID()
    let url: URL
    let profile: String?
}
