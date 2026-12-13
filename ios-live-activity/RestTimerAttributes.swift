import ActivityKit
import Foundation

public struct RestTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var endTime: Date
        public var exerciseName: String
        public var isPaused: Bool
        public var remainingSeconds: Int

        public init(endTime: Date, exerciseName: String, isPaused: Bool, remainingSeconds: Int) {
            self.endTime = endTime
            self.exerciseName = exerciseName
            self.isPaused = isPaused
            self.remainingSeconds = remainingSeconds
        }
    }

    public init() {}
}
