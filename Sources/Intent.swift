import AppIntents
import UIKit
import UniformTypeIdentifiers

struct OpenLauncherIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Launcher"
    static let openAppWhenRun = true

    @Parameter(title: "Screenshot", supportedContentTypes: [.image])
    var screenshot: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Open Launcher over \(\.$screenshot)")
    }

    // Shows the launcher, then waits. Returns the picked app's name,
    // or an empty string if the launcher was dismissed.
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let model = LauncherModel.shared
        model.present(UIImage(data: screenshot.data))
        let name = await model.waitForChoice()
        return .result(value: name)
    }
}
