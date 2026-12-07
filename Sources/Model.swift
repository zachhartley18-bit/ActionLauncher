import SwiftUI

struct LaunchItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var link: String
    var icon: Data?

    var letter: String { String(name.prefix(1)).uppercased() }
}

@MainActor
final class LauncherModel: ObservableObject {
    static let shared = LauncherModel()

    @Published var showingLauncher = true
    @Published var session = 0
    @Published var background: UIImage?
    @Published var items: [LaunchItem] { didSet { save() } }

    private init() {
        if let data = UserDefaults.standard.data(forKey: "items"),
           let saved = try? JSONDecoder().decode([LaunchItem].self, from: data) {
            items = saved
        } else {
            items = []
        }
        addSeedApps()
    }

    // Runs once. Keeps existing entries and adds the missing ones.
    private func addSeedApps() {
        guard !UserDefaults.standard.bool(forKey: "seeded") else { return }
        let existing = Set(items.map { $0.name.lowercased() })
        items += seedApps
            .filter { !existing.contains($0.0.lowercased()) }
            .map { LaunchItem(name: $0.0, link: $0.1) }
        save()
        UserDefaults.standard.set(true, forKey: "seeded")
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(items), forKey: "items")
    }

    var sorted: [LaunchItem] {
        items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func present(_ image: UIImage?) {
        background = image
        showingLauncher = true
        session += 1
    }

    func reset() {
        finish("")
        showingLauncher = true
        background = nil
        session += 1
    }

    func showSetup() {
        showingLauncher = false
    }

    // Must match the shortcut's name exactly.
    static let shortcutName = "Open App by Name"

    private var pending: CheckedContinuation<String, Never>?

    // Used by the Open Launcher intent. Waits until an app is picked
    // (returns its name) or the launcher is dismissed (returns "").
    func waitForChoice() async -> String {
        finish("")
        return await withCheckedContinuation { continuation in
            self.pending = continuation
        }
    }

    // Hands the answer to the waiting shortcut. False if none was waiting.
    @discardableResult
    func finish(_ name: String) -> Bool {
        guard let waiting = pending else { return false }
        pending = nil
        waiting.resume(returning: name)
        return true
    }

    func open(_ item: LaunchItem) {
        // The shortcut opens the app after it receives the name.
        if finish(item.name) { return }

        // Launched by hand, with no shortcut waiting. The clipboard holds only
        // the app's name, e.g. "Instagram", and the shortcut opens it.
        UIPasteboard.general.string = item.name
        let name = Self.shortcutName
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        guard let url = URL(string: "shortcuts://run-shortcut?name=\(name)") else { return }
        UIApplication.shared.open(url)
    }

    func goHome() {
        let wasWaiting = finish("")
        // Both are fine for sideloading, not for the App Store.
        // Animate to the home screen, then terminate.
        UIApplication.shared.perform(NSSelectorFromString("suspend"))
        DispatchQueue.main.asyncAfter(deadline: .now() + (wasWaiting ? 1.0 : 0.5)) {
            exit(0)
        }
    }
}
