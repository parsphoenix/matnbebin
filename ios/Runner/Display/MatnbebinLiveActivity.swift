import Foundation

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.1, *)
struct MatnbebinActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var statusLabel: String
        var originalLine: String
        var translatedLine: String
    }

    var sessionLabel: String
}

/// Throttled ActivityKit Live Activity coordinator displaying session status and
/// recent short subtitle text on iOS 16.1+ Lock Screen & Dynamic Island.
@available(iOS 16.1, *)
final class LiveActivityCoordinator {
    private var currentActivity: Activity<MatnbebinActivityAttributes>?
    private var lastUpdateAt: Date = .distantPast

    func update(subtitle: OverlaySubtitlePigeon) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let now = Date()
        if now.timeIntervalSince(lastUpdateAt) < 1.5 && currentActivity != nil {
            return
        }
        lastUpdateAt = now

        let state = MatnbebinActivityAttributes.ContentState(
            statusLabel: subtitle.isPaused ? "Paused" : "Live",
            originalLine: String(subtitle.originalText.prefix(90)),
            translatedLine: String(subtitle.translatedText.prefix(110))
        )

        if let activity = currentActivity {
            await activity.update(.init(state: state, staleDate: nil))
        } else {
            let attrs = MatnbebinActivityAttributes(sessionLabel: "Matnbebin")
            currentActivity = try? Activity.request(
                attributes: attrs,
                content: .init(state: state, staleDate: nil),
                pushType: nil
            )
        }
    }

    func end() async {
        guard let activity = currentActivity else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
        currentActivity = nil
    }
}
#endif
