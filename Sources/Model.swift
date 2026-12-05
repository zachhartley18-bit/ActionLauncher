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
        showingLauncher = true
        background = nil
        session += 1
    }

    func showSetup() {
        showingLauncher = false
    }

    func open(_ item: LaunchItem) {
        guard let url = URL(string: item.link) else { return }
        // If the link fails, try a shortcut named "Open <app name>".
        let name = "Open \(item.name)"
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        UIApplication.shared.open(url, options: [:]) { opened in
            if !opened,
               let fallback = URL(string: "shortcuts://run-shortcut?name=\(name)") {
                UIApplication.shared.open(fallback)
            }
        }
    }

    func goHome() {
        // Both are fine for sideloading, not for the App Store.
        // Animate to the home screen, then terminate.
        UIApplication.shared.perform(NSSelectorFromString("suspend"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            exit(0)
        }
    }
}
