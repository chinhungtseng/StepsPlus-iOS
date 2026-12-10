import ActivityKit
import Foundation

nonisolated struct WalkAttributes: ActivityAttributes, Sendable {
    public nonisolated struct ContentState: Codable, Hashable, Sendable {
        var timeRemaining: String
        var stepsInjected: Int
        var endDate: Date?
        var isPaused: Bool
    }

    var targetTotal: Int
}
