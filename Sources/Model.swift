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
    @Published var background: UIImage?
    @Published var items: [LaunchItem] { didSet { save() } }

    private init() {
        if let data = UserDefaults.standard.data(forKey: "items"),
           let saved = try? JSONDecoder().decode([LaunchItem].self, from: data) {
            items = saved
        } else {
            items = [
                LaunchItem(name: "Maps", link: "maps://"),
                LaunchItem(name: "Music", link: "music://"),
                LaunchItem(name: "Shortcuts", link: "shortcuts://")
            ]
        }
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
    }

    func reset() {
        showingLauncher = true
        background = nil
    }

    func showSetup() {
        showingLauncher = false
    }

    func open(_ item: LaunchItem) {
        guard let url = URL(string: item.link) else { return }
        UIApplication.shared.open(url)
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
