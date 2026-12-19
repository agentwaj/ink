import Foundation

struct DrawingStroke: Identifiable {
    let id = UUID()
    let points: [CGPoint]
    let createdAt: Date

    /// 0 while fully visible, 1 once completely faded
    func fadeProgress(at time: Date) -> Double {
        let age = time.timeIntervalSince(createdAt)
        let progress = (age - DrawingConstants.fadeStartTime) / (DrawingConstants.totalFadeTime - DrawingConstants.fadeStartTime)
        return min(1, max(0, progress))
    }
}
