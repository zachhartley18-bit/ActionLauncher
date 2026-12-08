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

    // Bump this when the app list in Seed.swift changes.
    private static let seedVersion = 3

    // Replaces the list once per seedVersion, so the launcher matches the phone.
    private func addSeedApps() {
        guard UserDefaults.standard.integer(forKey: "seedVersion") < Self.seedVersion else { return }
        items = seedApps.map { LaunchItem(name: $0, link: "") }
        UserDefaults.standard.set(Self.seedVersion, forKey: "seedVersion")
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
        showingLauncher = true
        background = nil
        session += 1
    }

    func showSetup() {
        showingLauncher = false
    }

    // Picking an app copies only its name, then closes the launcher.
    // The "Launcher is closed" automation in Shortcuts opens the app.
    func open(_ item: LaunchItem) {
        UIPasteboard.general.string = item.name
        close()
    }

    // Tapping the blur clears the clipboard so the automation opens nothing.
    func cancel() {
        UIPasteboard.general.items = []
        close()
    }

    private func close() {
        // Private call: fine for sideloading, not for the App Store.
        // Animate to the home screen, then terminate.
        UIApplication.shared.perform(NSSelectorFromString("suspend"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            exit(0)
        }
    }
}
