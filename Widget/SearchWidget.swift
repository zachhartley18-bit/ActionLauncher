import ActivityKit
import SwiftUI
import WidgetKit

@main
struct LauncherWidgetBundle: WidgetBundle {
    var body: some Widget { SearchLiveActivity() }
}

struct SearchLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SearchAttributes.self) { _ in
            // Lock Screen: an empty one-point strip, so it adds no visible card.
            Color.clear
                .frame(height: 1)
                .activityBackgroundTint(.clear)
        } dynamicIsland: { _ in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    Label("Search", systemImage: "magnifyingglass")
                        .foregroundStyle(.white)
                }
            } compactLeading: {
                Image(systemName: "magnifyingglass").foregroundStyle(.white)
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.white)
                    .accessibilityLabel("Search")
            }
            // A tap on this activity opens this app, and this link opens the launcher.
            .widgetURL(URL(string: "actionlauncher://open")!)
            .keylineTint(.white.opacity(0.6))
        }
    }
}
