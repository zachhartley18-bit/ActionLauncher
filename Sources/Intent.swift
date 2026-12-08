import AppIntents
import UIKit
import UniformTypeIdentifiers

struct OpenLauncherIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Launcher"
    static let openAppWhenRun = true

    // Optional: with no screenshot, the launcher uses its stock background.
    @Parameter(title: "Screenshot", supportedContentTypes: [.image])
    var screenshot: IntentFile?

    static var parameterSummary: some ParameterSummary {
        Summary("Open Launcher over \(\.$screenshot)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let image = screenshot.flatMap { UIImage(data: $0.data) }
        LauncherModel.shared.present(image)
        return .result()
    }
}
