import ActivityKit

/// The search circle: a Live Activity owned by this app, so tapping it opens the launcher.
struct SearchAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {}
}
