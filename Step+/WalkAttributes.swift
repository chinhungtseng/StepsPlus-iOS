import ActivityKit
import Foundation

nonisolated struct WalkAttributes: ActivityAttributes, Sendable {
    public nonisolated struct ContentState: Codable, Hashable, Sendable {
        // Fallback label when paused or finished
        var timeRemaining: String
        var stepsInjected: Int
        // Wall-clock target end date for native OS-driven Lock Screen / Dynamic Island countdowns
        var endDate: Date?
        var isPaused: Bool
    }

    // Static data (set once when the walk starts)
    var targetTotal: Int
}
