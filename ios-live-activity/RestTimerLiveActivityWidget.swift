import ActivityKit
import SwiftUI
import WidgetKit

@main
struct HypertrophyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivityWidget()
    }
}

struct RestTimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            // Vista Schermata di Blocco / Centro Notifiche
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: context.state.isPaused ? "pause.fill" : "timer")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.orange)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("RECUPERO · HYPERTROPHY")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.orange)
                    Text(context.state.exerciseName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }

                Spacer()

                if context.state.isPaused {
                    Text(formatSeconds(context.state.remainingSeconds))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.gray)
                } else {
                    Text(timerInterval: Date()...context.state.endTime, countsDown: true)
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 84, alignment: .trailing)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .activityBackgroundTint(Color(red: 0.08, green: 0.08, blue: 0.09))
            .activitySystemActionForegroundColor(.orange)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: "dumbbell.fill")
                            .foregroundColor(.orange)
                        Text("Recupero")
                            .font(.caption.bold())
                            .foregroundColor(.orange)
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isPaused {
                        Text(formatSeconds(context.state.remainingSeconds))
                            .font(.title3.bold())
                            .monospacedDigit()
                            .foregroundColor(.gray)
                    } else {
                        Text(timerInterval: Date()...context.state.endTime, countsDown: true)
                            .font(.title3.bold())
                            .monospacedDigit()
                            .foregroundColor(.white)
                            .frame(width: 68, alignment: .trailing)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.exerciseName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .foregroundColor(.orange)
            } compactTrailing: {
                if context.state.isPaused {
                    Text(formatSeconds(context.state.remainingSeconds))
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .foregroundColor(.gray)
                } else {
                    Text(timerInterval: Date()...context.state.endTime, countsDown: true)
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .foregroundColor(.orange)
                        .frame(width: 42, alignment: .trailing)
                }
            } minimal: {
                Image(systemName: "timer")
                    .foregroundColor(.orange)
            }
            .keylineTint(.orange)
        }
    }

    private func formatSeconds(_ sec: Int) -> String {
        let s = max(0, sec)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
