import SwiftUI

@main
struct ActionLauncherApp: App {
    @StateObject private var model = LauncherModel.shared
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            Group {
                if model.showingLauncher {
                    LauncherView(model: model)
                } else {
                    SetupView(model: model)
                }
            }
            .onChange(of: phase) { _, new in
                if new == .background { model.reset() }
            }
        }
    }
}