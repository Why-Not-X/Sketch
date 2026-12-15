import Foundation
import simd

/// Bounding boxes of every stroke, so hit tests skip far-away ink cheaply. Rebuild it
/// whenever the document changes (commit, erase, undo).
public struct InkIndex: Sendable {
    public struct Box: Sendable { public var minX, minY, maxX, maxY: Float }
    public private(set) var boxes: [Box] = []

    public init() {}

    public init(_ doc: InkDocument) {
        boxes = doc.strokes.map { s in
            var b = Box(minX: .greatestFiniteMagnitude, minY: .greatestFiniteMagnitude,
                        maxX: -.greatestFiniteMagnitude, maxY: -.greatestFiniteMagnitude)
            var pad: Float = 0
            for p in s.points {
                b.minX = min(b.minX, p.x); b.maxX = max(b.maxX, p.x)
                b.minY = min(b.minY, p.y); b.maxY = max(b.maxY, p.y)
                pad = max(pad, p.width * 0.5)
            }
            for p in s.partner ?? [] {
                b.minX = min(b.minX, p.x); b.maxX = max(b.maxX, p.x)
                b.minY = min(b.minY, p.y); b.maxY = max(b.maxY, p.y)
            }
            b.minX -= pad; b.minY -= pad; b.maxX += pad; b.maxY += pad
            return b
        }
    }

    func near(_ k: Int, x0: Float, y0: Float, x1: Float, y1: Float, pad: Float) -> Bool {
        guard k < boxes.count else { return false }
        let b = boxes[k]
        return max(x0, x1) + pad >= b.minX && min(x0, x1) - pad <= b.maxX
            && max(y0, y1) + pad >= b.minY && min(y0, y1) - pad <= b.maxY
    }
}

/// Answers from ink queries, in canvas units.
public struct InkHit: Equatable, Sendable {
    public var strokeID: UInt32
    public var x: Float, y: Float
    public var along: Float
    public var length: Float
}

public struct InkCrossing: Equatable, Sendable {
    public var strokeID: UInt32
    public var x: Float, y: Float
    public var dirX: Float, dirY: Float
}

extension InkDocument {
    /// G27: the stroke line nearest to (x, y) within `radius` (plus half its width).
    public func hit(x: Float, y: Float, radius: Float, index: InkIndex) -> InkHit? {
        var best: InkHit? = nil
        var bestD = Float.greatestFiniteMagnitude
        for (k, s) in strokes.enumerated() where s.points.count >= 2 {
            guard index.near(k, x0: x, y0: y, x1: x, y1: y, pad: radius) else { continue }
            var along: Float = 0
            var total: Float = 0
            for j in 1..<s.points.count { total += hypot(s.points[j].x - s.points[j - 1].x, s.points[j].y - s.points[j - 1].y) }
            for j in 1..<s.points.count {
                let a = s.points[j - 1], b = s.points[j]
                let dx = b.x - a.x, dy = b.y - a.y
                let len2 = dx * dx + dy * dy
                let t = len2 > 0 ? max(0, min(1, ((x - a.x) * dx + (y - a.y) * dy) / len2)) : 0
                let px = a.x + dx * t, py = a.y + dy * t
                let d = hypot(x - px, y - py)
                let reach = radius + max(a.width, b.width) * 0.5
                if d <= reach && d < bestD {
                    bestD = d
                    best = InkHit(strokeID: s.id, x: px, y: py, along: along + len2.squareRoot() * t, length: total)
                }
                along += len2.squareRoot()
            }
        }
        return best
    }

    /// G28: where the segment from (x0, y0) to (x1, y1) first crosses a stroke line.
    public func crossing(x0: Float, y0: Float, x1: Float, y1: Float, index: InkIndex) -> InkCrossing? {
        var best: InkCrossing? = nil
        var bestT = Float.greatestFiniteMagnitude
        let rx = x1 - x0, ry = y1 - y0
        for (k, s) in strokes.enumerated() where s.points.count >= 2 {
            guard index.near(k, x0: x0, y0: y0, x1: x1, y1: y1, pad: 0) else { continue }
            for j in 1..<s.points.count {
                let a = s.points[j - 1], b = s.points[j]
                let sx = b.x - a.x, sy = b.y - a.y
                let denom = rx * sy - ry * sx
                guard abs(denom) > 1e-12 else { continue }
                let qx = a.x - x0, qy = a.y - y0
                let t = (qx * sy - qy * sx) / denom      // along the new segment
                let u = (qx * ry - qy * rx) / denom      // along the stroke segment
                guard t >= 0, t <= 1, u >= 0, u <= 1, t < bestT else { continue }
                bestT = t
                let len = max(1e-9, (sx * sx + sy * sy).squareRoot())
                best = InkCrossing(strokeID: s.id, x: x0 + rx * t, y: y0 + ry * t, dirX: sx / len, dirY: sy / len)
            }
        }
        return best
    }
}

/// G29: fills the inside of a closed stroke. Only the loop is filled: an overshoot
/// past the start (or a lead-in before it) is cut off, so the outline doesn't cross
/// itself. The loop is thinned to evenly spaced points (dropping the near-duplicate
/// samples of slow finger movement) and triangulated by ear clipping; an outline that
/// still crosses itself falls back to a fan from its centroid.
public enum FillTessellator {
    public static func append(_ outline: [InkPoint], alpha: Float, maxPoints: Int = 96, tint: Float = 0,
                              into out: inout [InkVertex]) {
        let poly = polygon(outline, maxPoints: maxPoints)
        guard poly.count >= 3 else { return }
        func v(_ p: SIMD2<Float>) -> InkVertex { InkVertex(x: p.x, y: p.y, u: 0, coreFrac: 1, alpha: alpha, along: 0, halfWidth: 1, tint: tint) }
        if let tris = earClip(poly) {
            for t in tris { out.append(v(poly[t.0])); out.append(v(poly[t.1])); out.append(v(poly[t.2])) }
        } else {
            let c = poly.reduce(SIMD2<Float>(0, 0), +) / Float(poly.count)
            for k in 0..<poly.count { out.append(v(c)); out.append(v(poly[k])); out.append(v(poly[(k + 1) % poly.count])) }
        }
    }

    /// The closed loop of `outline` as a clean polygon (see the type's comment).
    static func polygon(_ outline: [InkPoint], maxPoints: Int) -> [SIMD2<Float>] {
        let pts = outline.map { SIMD2($0.x, $0.y) }
        let n = pts.count
        guard n >= 3 else { return [] }
        // Tightest closure between the first and last 35% of the outline.
        let head = max(1, Int(Float(n) * 0.35)), step = max(1, head / 120)
        var best = Float.greatestFiniteMagnitude, bi = 0, bj = n - 1
        var i = 0
        while i < head {
            var j = n - 1
            while j >= n - head && j > i {
                let d = simd_distance(pts[i], pts[j])
                if d < best { best = d; bi = i; bj = j }
                j -= step
            }
            i += step
        }
        guard bj > bi + 2 else { return [] }
        let loop = Array(pts[bi...bj])
        var perimeter: Float = 0
        for k in 1..<loop.count { perimeter += simd_distance(loop[k], loop[k - 1]) }
        let spacing = perimeter / Float(maxPoints)
        var poly: [SIMD2<Float>] = [loop[0]]
        for q in loop.dropFirst() where simd_distance(q, poly[poly.count - 1]) >= spacing { poly.append(q) }
        while poly.count > 3, simd_distance(poly[0], poly[poly.count - 1]) < spacing { poly.removeLast() }
        return poly
    }

    /// Ear clipping for a simple polygon. Returns nil if it gets stuck (self-intersecting).
    static func earClip(_ p: [SIMD2<Float>]) -> [(Int, Int, Int)]? {
        var area: Float = 0
        for k in 0..<p.count { let a = p[k], b = p[(k + 1) % p.count]; area += a.x * b.y - b.x * a.y }
        let ccw = area > 0
        var idx = Array(p.indices)
        var tris: [(Int, Int, Int)] = []
        func cross(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>) -> Float {
            (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        }
        func inside(_ q: SIMD2<Float>, _ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>) -> Bool {
            let d1 = cross(a, b, q), d2 = cross(b, c, q), d3 = cross(c, a, q)
            let neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0
            return !(neg && pos)
        }
        var guardCount = 0
        while idx.count > 3 {
            guardCount += 1
            if guardCount > p.count * p.count { return nil }
            var clipped = false
            for k in 0..<idx.count {
                let i0 = idx[(k + idx.count - 1) % idx.count], i1 = idx[k], i2 = idx[(k + 1) % idx.count]
                let c = cross(p[i0], p[i1], p[i2])
                guard ccw ? c > 0 : c < 0 else { continue }
                var ear = true
                for j in idx where j != i0 && j != i1 && j != i2 {
                    if inside(p[j], p[i0], p[i1], p[i2]) { ear = false; break }
                }
                guard ear else { continue }
                tris.append((i0, i1, i2))
                idx.remove(at: k)
                clipped = true
                break
            }
            if !clipped { return nil }
        }
        tris.append((idx[0], idx[1], idx[2]))
        return tris
    }
}
