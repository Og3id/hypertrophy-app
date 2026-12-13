import ActivityKit
import Capacitor
import Foundation

@objc(LiveActivityPlugin)
public class LiveActivityPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "LiveActivityPlugin"
    public let jsName = "LiveActivityPlugin"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "startOrUpdate", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "endAll", returnType: CAPPluginReturnPromise)
    ]

    @objc func startOrUpdate(_ call: CAPPluginCall) {
        guard #available(iOS 16.2, *) else {
            call.resolve(["supported": false])
            return
        }

        let remaining = max(1, call.getInt("remainingSeconds") ?? 120)
        let exerciseName = call.getString("exerciseName") ?? "Recupero"
        let isPaused = call.getBool("isPaused") ?? false
        let endTime = Date().addingTimeInterval(TimeInterval(remaining))

        let state = RestTimerAttributes.ContentState(
            endTime: endTime,
            exerciseName: exerciseName,
            isPaused: isPaused,
            remainingSeconds: remaining
        )
        let content = ActivityContent(state: state, staleDate: isPaused ? nil : endTime.addingTimeInterval(60))

        Task {
            if let existing = Activity<RestTimerAttributes>.activities.first {
                await existing.update(content)
                // Chiude eventuali duplicati residui
                for extra in Activity<RestTimerAttributes>.activities.dropFirst() {
                    await extra.end(nil, dismissalPolicy: .immediate)
                }
                call.resolve(["started": true, "updated": true])
            } else {
                guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                    call.resolve(["started": false, "reason": "disabled"])
                    return
                }
                do {
                    _ = try Activity.request(
                        attributes: RestTimerAttributes(),
                        content: content,
                        pushType: nil
                    )
                    call.resolve(["started": true])
                } catch {
                    call.reject("Errore avvio Live Activity: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc func endAll(_ call: CAPPluginCall) {
        guard #available(iOS 16.2, *) else {
            call.resolve()
            return
        }
        Task {
            for activity in Activity<RestTimerAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            call.resolve(["ended": true])
        }
    }
}
