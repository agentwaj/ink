import Foundation
import Observation

@Observable
final class DrawingModel {
    private(set) var strokes: [DrawingStroke] = []
    private(set) var currentStrokePoints: [CGPoint] = []

    func startStroke(at point: CGPoint) {
        currentStrokePoints = [point]
    }

    func addPoint(_ point: CGPoint) {
        currentStrokePoints.append(point)
    }

    func endStroke() {
        guard !currentStrokePoints.isEmpty else { return }

        let stroke = DrawingStroke(points: currentStrokePoints, createdAt: Date())
        strokes.append(stroke)
        currentStrokePoints = []

        // Remove the stroke once it has faded, so the canvas can go idle
        DispatchQueue.main.asyncAfter(deadline: .now() + DrawingConstants.totalFadeTime) {
            self.strokes.removeAll { $0.id == stroke.id }
        }
    }
}
