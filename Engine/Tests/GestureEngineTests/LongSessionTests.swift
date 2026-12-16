import XCTest
@testable import GestureEngine

/// Device report (2026-12-15): the flick fireball (G8) stopped working after a while
/// and only came back after relaunching. These run one engine through a long, mixed
/// session and check flicks keep firing.
final class LongSessionTests: XCTestCase {
    private func flick(_ b: inout TraceBuilder, at t: Double, id: UInt16 = 0) {
        b.drag(id, at: t, from: (200, 600), to: (200, 450), duration: 0.12)
    }

    func testFlicksKeepFiringThroughALongMixedSession() {
        var b = TraceBuilder()
        var t = 0.0
        var flicks = 0
        for round in 0..<120 {
            // Ordinary use between flicks: taps, strokes, holds, two- and three-finger gestures.
            switch round % 6 {
            case 0: b.tap(at: t, x: 300, y: 300); t += 0.5
            case 1: b.drag(at: t, from: (100, 200), to: (400, 260), duration: 0.6); t += 0.9
            case 2: b.hold(at: t, x: 250, y: 700, duration: 0.9); t += 1.2
            case 3:
                b.drag(0, at: t, from: (150, 400), to: (150, 600), duration: 0.4)
                b.drag(1, at: t + 0.01, from: (250, 400), to: (250, 600), duration: 0.4)
                t += 0.8
            case 4:
                for f in 0..<3 { b.drag(UInt16(f), at: t, from: (100 + Float(f) * 80, 300), to: (100 + Float(f) * 80, 700), duration: 0.5) }
                t += 0.9
            default:
                // A touch iOS cancels part-way (system gesture, notification, alert).
                b.add(TouchEvent(touchID: 0, phase: .began, kind: .finger, timestamp: t, x: 300, y: 500))
                b.add(TouchEvent(touchID: 0, phase: .moved, kind: .finger, timestamp: t + 0.05, x: 320, y: 500))
                b.add(TouchEvent(touchID: 0, phase: .cancelled, kind: .finger, timestamp: t + 0.1, x: 320, y: 500))
                t += 0.4
            }
            flick(&b, at: t); t += 0.6
            flicks += 1
        }
        let out = runTrace(b.events, tail: 1)
        XCTAssertEqual(out.count(.g8, .fired), flicks)
    }

    func testFlicksSurviveAMultiFingerTouchThatIsCancelled() {
        var b = TraceBuilder()
        var t = 0.0
        // Two fingers down, one cancelled by the system mid-gesture, the other lifts.
        b.add(TouchEvent(touchID: 0, phase: .began, kind: .finger, timestamp: t, x: 200, y: 400))
        b.add(TouchEvent(touchID: 1, phase: .began, kind: .finger, timestamp: t + 0.01, x: 300, y: 400))
        b.add(TouchEvent(touchID: 0, phase: .moved, kind: .finger, timestamp: t + 0.1, x: 200, y: 450))
        b.add(TouchEvent(touchID: 1, phase: .moved, kind: .finger, timestamp: t + 0.1, x: 300, y: 450))
        b.add(TouchEvent(touchID: 1, phase: .cancelled, kind: .finger, timestamp: t + 0.15, x: 300, y: 450))
        b.add(TouchEvent(touchID: 0, phase: .ended, kind: .finger, timestamp: t + 0.2, x: 200, y: 460))
        t += 0.8
        for k in 0..<5 { flick(&b, at: t + Double(k) * 0.7) }
        XCTAssertEqual(runTrace(b.events, tail: 1).count(.g8, .fired), 5)
    }
}
