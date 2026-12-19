import AppKit
import SwiftUI

struct DrawingCanvas: View {
    @State private var drawingModel = DrawingModel()
    private let windowController: WindowController
    private let screenFrame: CGRect
    @State private var isModifierPressed = false
    @State private var isDrawing = false
    @State private var cursorPosition: CGPoint?
    @State private var eventMonitors: [Any] = []

    init(windowController: WindowController, screenFrame: CGRect) {
        self.windowController = windowController
        self.screenFrame = screenFrame
    }

    /// Only redraw while there is something on screen; idle frames would burn CPU for nothing
    private var isAnimating: Bool {
        isModifierPressed || isDrawing || !drawingModel.strokes.isEmpty
    }

    var body: some View {
        // Read here rather than in the Canvas closure so the body tracks changes
        let strokes = drawingModel.strokes
        let currentStrokePoints = drawingModel.currentStrokePoints

        ZStack {
            TimelineView(.animation(minimumInterval: DrawingConstants.frameDuration, paused: !isAnimating)) { context in
                Canvas { canvasContext, _ in
                    let currentTime = context.date

                    // Render completed strokes
                    for stroke in strokes {
                        drawStroke(stroke.points, opacity: stroke.opacity(at: currentTime), on: canvasContext)
                    }

                    // Render current stroke
                    drawStroke(currentStrokePoints, opacity: 1.0, on: canvasContext)

                    // Render glow effect
                    if isModifierPressed, let cursorPosition {
                        drawGlowEffect(at: cursorPosition, time: currentTime.timeIntervalSinceReferenceDate, on: canvasContext)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        cursorPosition = value.location
                        if isModifierPressed {
                            if !isDrawing {
                                drawingModel.startStroke(at: value.location)
                                isDrawing = true
                            } else {
                                drawingModel.addPoint(value.location)
                            }
                        }
                    }
                    .onEnded { _ in
                        if isDrawing {
                            drawingModel.endStroke()
                            isDrawing = false
                        }
                    }
            )
            .onContinuousHover { phase in
                switch phase {
                case let .active(location):
                    cursorPosition = location
                case .ended:
                    cursorPosition = nil
                }
            }
        }
        .onAppear {
            startKeyMonitoring()
        }
        .onDisappear {
            stopKeyMonitoring()
        }
    }

    private func drawStroke(_ points: [CGPoint], opacity: Double, on context: GraphicsContext) {
        guard points.count > 1 else { return }

        var path = Path()
        path.move(to: points[0])

        // Curve through the midpoints so fast strokes look round instead of angular
        for (point, next) in zip(points.dropFirst(), points.dropFirst(2)) {
            let midpoint = CGPoint(x: (point.x + next.x) / 2, y: (point.y + next.y) / 2)
            path.addQuadCurve(to: midpoint, control: point)
        }
        path.addLine(to: points[points.count - 1])

        context.stroke(path, with: .color(.green.opacity(opacity * 0.25)), style: DrawingConstants.strokeGlowStyle2)
        context.stroke(path, with: .color(.green.opacity(opacity * 0.5)), style: DrawingConstants.strokeGlowStyle1)
        context.stroke(path, with: .color(.green.opacity(opacity)), style: DrawingConstants.strokeStyle)
    }

    private func drawGlowEffect(at position: CGPoint, time: TimeInterval, on context: GraphicsContext) {
        let pulse = sin(time * DrawingConstants.glowPulseSpeed) * DrawingConstants.glowPulseAmount + 1.0
        for (radius, opacity) in [
            (DrawingConstants.glowOuterRadius, 0.1),
            (DrawingConstants.glowMiddleRadius, 0.3),
            (DrawingConstants.glowInnerRadius, 0.6),
        ] {
            let adjustedRadius = radius * pulse
            let gradient = Gradient(colors: [.white.opacity(opacity * pulse), .clear])
            let rect = CGRect(center: position, size: CGSize(width: adjustedRadius * 2, height: adjustedRadius * 2))

            context.fill(
                Circle().path(in: rect),
                with: .radialGradient(gradient, center: position, startRadius: 0, endRadius: adjustedRadius)
            )
        }
    }

    private func startKeyMonitoring() {
        let globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged]) { event in
            let optionShiftPressed = event.modifierFlags.contains([.option, .shift])
            if optionShiftPressed != isModifierPressed {
                isModifierPressed = optionShiftPressed
                cursorPosition = currentCursorPosition()
                windowController.setIgnoreMouseEvents(!optionShiftPressed)
                if !optionShiftPressed, isDrawing {
                    drawingModel.endStroke()
                    isDrawing = false
                }
            }
        }

        let localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged]) { event in
            let optionShiftPressed = event.modifierFlags.contains([.option, .shift])
            if optionShiftPressed != isModifierPressed {
                isModifierPressed = optionShiftPressed
                cursorPosition = currentCursorPosition()
                windowController.setIgnoreMouseEvents(!optionShiftPressed)
                if !optionShiftPressed, isDrawing {
                    drawingModel.endStroke()
                    isDrawing = false
                }
            }
            return event
        }

        eventMonitors = [globalMonitor, localMonitor].compactMap { $0 }
    }

    private func stopKeyMonitoring() {
        eventMonitors.forEach(NSEvent.removeMonitor)
        eventMonitors = []
    }

    /// The cursor in this canvas's coordinates, or nil if it's on another screen
    private func currentCursorPosition() -> CGPoint? {
        let location = NSEvent.mouseLocation
        guard NSMouseInRect(location, screenFrame, false) else { return nil }
        return CGPoint(x: location.x - screenFrame.minX, y: screenFrame.maxY - location.y)
    }
}
