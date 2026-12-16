import UIKit
import GestureEngine

/// Input layer: turns UITouches into `TouchEvent`s and queues them for the next frame.
/// It does nothing else. Everything runs on the main thread (touches and the display
/// link share the main run loop), so the queue needs no lock. The queue is
/// pre-allocated and bounded.
final class TouchInput {
    static let capacity = 4096

    private(set) var queue = ContiguousArray<TouchEvent>()
    private(set) var droppedEvents = 0
    private var slots = [ObjectIdentifier?](repeating: nil, count: 32)
    /// Last event sent for each slot, so a stale touch can be cancelled where it was.
    private var lastEvent = [TouchEvent?](repeating: nil, count: 32)
    /// Stale touches cleaned up so far (shown in the HUD).
    private(set) var staleTouchesCleared = 0

    init() {
        queue.reserveCapacity(Self.capacity)
    }

    func handle(_ touches: Set<UITouch>, event: UIEvent?, phase: TouchPhase, in view: UIView) {
        if phase == .began, let all = event?.allTouches { cancelStale(all, keeping: touches) }
        for touch in touches {
            guard let id = slot(for: touch, create: phase == .began) else { continue }
            if phase == .moved {
                if let coalesced = event?.coalescedTouches(for: touch), !coalesced.isEmpty {
                    for c in coalesced { push(makeEvent(c, id: id, phase: .moved, predicted: false, in: view)) }
                } else {
                    push(makeEvent(touch, id: id, phase: .moved, predicted: false, in: view))
                }
                if let predicted = event?.predictedTouches(for: touch) {
                    for p in predicted { push(makeEvent(p, id: id, phase: .moved, predicted: true, in: view)) }
                }
            } else {
                push(makeEvent(touch, id: id, phase: phase, predicted: false, in: view))
            }
            if phase == .ended || phase == .cancelled {
                slots[Int(id)] = nil
                lastEvent[Int(id)] = nil
            }
        }
    }

    /// Hands every queued event to `body` in order, then empties the queue.
    func drain(_ body: (TouchEvent) -> Void) {
        for e in queue { body(e) }
        queue.removeAll(keepingCapacity: true)
    }

    /// Queues a pre-built event (trace replay for debugging; V4 remote events later).
    func inject(_ e: TouchEvent) { push(e) }

    /// Scripted events (debug demos), delivered by the frame loop once their time has
    /// come, with their scheduled timestamps: like real touches, which UIKit delivers
    /// once per frame, so a busy main thread cannot squash the script's timing.
    private var scripted: [TouchEvent] = []
    private var scriptedNext = 0

    func schedule(_ events: [TouchEvent]) {
        scripted = events.sorted { $0.timestamp < $1.timestamp }
        scriptedNext = 0
    }

    func deliverScripted(upTo now: Double) {
        while scriptedNext < scripted.count && scripted[scriptedNext].timestamp <= now {
            push(scripted[scriptedNext])
            scriptedNext += 1
        }
    }

    private func push(_ e: TouchEvent) {
        guard queue.count < Self.capacity else { droppedEvents += 1; return }
        queue.append(e)
        if !e.isPredicted, Int(e.touchID) < lastEvent.count { lastEvent[Int(e.touchID)] = e }
    }

    /// Device report: features stopped working until a relaunch. If UIKit ever fails to
    /// deliver a touch's end, its slot stays taken and the gesture engine keeps counting
    /// a finger that isn't there, so every later stroke looks multi-finger and single-
    /// finger gestures (flick, shapes) stop firing. On each touch-down, any slot whose
    /// touch UIKit no longer reports as down is cancelled, so the app heals itself.
    private func cancelStale(_ all: Set<UITouch>, keeping new: Set<UITouch>) {
        var live = Set<ObjectIdentifier>()
        for t in all where t.phase != .ended && t.phase != .cancelled { live.insert(ObjectIdentifier(t)) }
        for t in new { live.insert(ObjectIdentifier(t)) }
        for i in slots.indices {
            guard let key = slots[i], !live.contains(key) else { continue }
            if var e = lastEvent[i] {
                e.phase = .cancelled
                e.isPredicted = false
                push(e)
            }
            slots[i] = nil
            lastEvent[i] = nil
            staleTouchesCleared += 1
        }
    }

    private func slot(for touch: UITouch, create: Bool) -> UInt16? {
        let key = ObjectIdentifier(touch)
        for i in 0..<slots.count where slots[i] == key { return UInt16(i) }
        guard create else { return nil }
        for i in 0..<slots.count where slots[i] == nil {
            slots[i] = key
            return UInt16(i)
        }
        return nil
    }

    private func makeEvent(_ t: UITouch, id: UInt16, phase: TouchPhase, predicted: Bool, in view: UIView) -> TouchEvent {
        let isPencil = t.type == .pencil
        let p = t.preciseLocation(in: view)
        let force: Float = t.maximumPossibleForce > 0 ? Float(t.force / t.maximumPossibleForce) : -1
        return TouchEvent(
            touchID: id,
            phase: phase,
            kind: isPencil ? .pencil : .finger,
            timestamp: t.timestamp,
            x: Float(p.x), y: Float(p.y),
            force: force,
            altitude: isPencil ? Float(t.altitudeAngle) : .pi / 2,
            majorRadius: Float(t.majorRadius),
            isPredicted: predicted
        )
    }
}
