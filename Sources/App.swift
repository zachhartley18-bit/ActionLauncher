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
            .onOpenURL { _ in model.present(nil) }   // actionlauncher://open
            .onChange(of: phase) { _, new in
                if new == .background { model.reset() }
            }
        }
    }
}