import Foundation

struct DrawingStroke: Identifiable {
    let id = UUID()
    let points: [CGPoint]
    let createdAt: Date

    func opacity(at time: Date) -> Double {
        let age = time.timeIntervalSince(createdAt)
        let fadeProgress = (age - DrawingConstants.fadeStartTime) / (DrawingConstants.totalFadeTime - DrawingConstants.fadeStartTime)
        return min(1, max(0, 1 - fadeProgress))
    }
}
