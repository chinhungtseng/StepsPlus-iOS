import Foundation

nonisolated enum StepSpreadMode: String, CaseIterable, Identifiable, Sendable {
    case instant
    case naturalWalk

    var id: String { rawValue }
}

nonisolated struct StepSampleChunk: Equatable, Sendable {
    let start: Date
    let end: Date
    let steps: Double
}

/// Deterministic helper that converts a requested step injection into either a single
/// timestamped sample (`.instant`) or realistic reconciled walking chunks (`.naturalWalk`).
nonisolated enum StepBackdateSpread {
    private static let nominalCadenceSPM: Double = 100
    private static let minDurationSeconds: TimeInterval = 5 * 60
    private static let maxDurationSeconds: TimeInterval = 180 * 60
    private static let targetChunkSeconds: TimeInterval = 5 * 60
    private static let maxChunkCount: Int = 24

    static func estimatedDurationMinutes(for steps: Double) -> Int {
        guard steps.isFinite, steps > 0 else { return 5 }
        let rawSeconds = (steps / nominalCadenceSPM) * 60.0
        let clampedSeconds = min(maxDurationSeconds, max(minDurationSeconds, rawSeconds))
        return max(1, Int((clampedSeconds / 60.0).rounded()))
    }

    static func makeChunks(
        steps: Double,
        endingAt endDate: Date,
        mode: StepSpreadMode,
        calendar: Calendar = .current
    ) -> [StepSampleChunk] {
        let totalSteps = Int(steps.rounded())
        guard totalSteps > 0 else { return [] }

        switch mode {
        case .instant:
            return [StepSampleChunk(start: endDate, end: endDate, steps: Double(totalSteps))]

        case .naturalWalk:
            let durationSeconds = Double(estimatedDurationMinutes(for: Double(totalSteps))) * 60.0
            let dayStart = calendar.startOfDay(for: endDate)
            let startDate = max(dayStart, endDate.addingTimeInterval(-durationSeconds))
            let actualSpan = endDate.timeIntervalSince(startDate)

            // If user picked right after midnight (< 60s available) or very tiny step count, emit one clean sample
            guard actualSpan >= 60, totalSteps >= 20 else {
                return [StepSampleChunk(start: startDate, end: endDate, steps: Double(totalSteps))]
            }

            let desiredChunks = Int((actualSpan / targetChunkSeconds).rounded(.up))
            let chunkCount = min(maxChunkCount, max(2, min(desiredChunks, totalSteps)))
            let sliceDuration = actualSpan / Double(chunkCount)

            // Smooth organic cadence profile (gentle warm-up -> steady stride -> slight cool-down)
            let weights: [Double] = (0..<chunkCount).map { index in
                let progress = Double(index) / Double(max(1, chunkCount - 1))
                let arc = sin(progress * .pi)  // 0 at ends, 1 in middle
                let ripple = (index % 2 == 0) ? 1.05 : 0.95
                return (0.88 + 0.24 * arc) * ripple
            }
            let weightSum = weights.reduce(0, +)

            var chunks: [StepSampleChunk] = []
            chunks.reserveCapacity(chunkCount)
            var allocated = 0

            for index in 0..<chunkCount {
                let chunkStart = startDate.addingTimeInterval(Double(index) * sliceDuration)
                let chunkEnd =
                    index == chunkCount - 1
                    ? endDate
                    : startDate.addingTimeInterval(Double(index + 1) * sliceDuration)

                let chunkSteps: Int
                if index == chunkCount - 1 {
                    chunkSteps = max(1, totalSteps - allocated)
                } else {
                    let remainingSlots = chunkCount - index - 1
                    let ideal = Int(((Double(totalSteps) * weights[index]) / weightSum).rounded())
                    let maxAllowed = max(1, totalSteps - allocated - remainingSlots)
                    chunkSteps = min(maxAllowed, max(1, ideal))
                }

                allocated += chunkSteps
                chunks.append(StepSampleChunk(start: chunkStart, end: chunkEnd, steps: Double(chunkSteps)))
            }

            // Reconcile any rare rounding overshoot/undershoot on the largest middle chunk
            let diff = totalSteps - chunks.reduce(0) { $0 + Int($1.steps) }
            if diff != 0, let lastIndex = chunks.indices.last {
                let adjusted = max(1, Int(chunks[lastIndex].steps) + diff)
                chunks[lastIndex] = StepSampleChunk(
                    start: chunks[lastIndex].start,
                    end: chunks[lastIndex].end,
                    steps: Double(adjusted)
                )
            }

            return chunks
        }
    }
}
