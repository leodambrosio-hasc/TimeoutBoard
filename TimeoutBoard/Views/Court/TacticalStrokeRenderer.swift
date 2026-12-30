import SwiftUI

/// Renders standardized basketball tactical annotations (Cut, Pass, Dribble, Screen, Freehand).
struct TacticalStrokeRenderer: View {
    let strokes: [TacticalStroke]
    var inProgressStroke: TacticalStroke? = nil
    var isCompact: Bool = false

    var body: some View {
        Canvas { context, size in
            let lineWidth: CGFloat = isCompact ? max(1.4, size.width * 0.008) : max(3.0, size.width * 0.0085)

            for stroke in strokes {
                draw(stroke, in: size, lineWidth: lineWidth, context: &context)
            }
            if let live = inProgressStroke {
                draw(live, in: size, lineWidth: lineWidth, context: &context)
            }
        }
        .allowsHitTesting(false)
    }

    private func draw(
        _ stroke: TacticalStroke,
        in size: CGSize,
        lineWidth: CGFloat,
        context: inout GraphicsContext
    ) {
        let cgPoints = stroke.points.map { $0.cgPoint(in: size) }
        guard cgPoints.count >= 2 else { return }

        let color = stroke.color.color

        switch stroke.tool {
        case .move:
            break

        case .cut:
            let path = smoothPath(from: cgPoints)
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
            drawArrowHead(points: cgPoints, color: color, lineWidth: lineWidth, context: &context)

        case .pass:
            let path = smoothPath(from: cgPoints)
            let dashUnit = max(4.0, lineWidth * 2.4)
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(
                    lineWidth: lineWidth,
                    lineCap: .round,
                    lineJoin: .round,
                    dash: [dashUnit, dashUnit * 0.85]
                )
            )
            drawArrowHead(points: cgPoints, color: color, lineWidth: lineWidth, context: &context)

        case .dribble:
            let zigzag = makeZigzagPoints(from: cgPoints, step: max(4.5, lineWidth * 2.6), amplitude: max(2.2, lineWidth * 1.25))
            let path = linearPath(from: zigzag)
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(lineWidth: lineWidth * 0.9, lineCap: .round, lineJoin: .round)
            )
            drawArrowHead(points: cgPoints, color: color, lineWidth: lineWidth, context: &context)

        case .screen:
            let path = smoothPath(from: cgPoints)
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
            drawScreenBar(points: cgPoints, color: color, lineWidth: lineWidth, context: &context)

        case .freehand:
            let path = smoothPath(from: cgPoints)
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(lineWidth: lineWidth * 0.95, lineCap: .round, lineJoin: .round)
            )
        }
    }

    // MARK: - Geometry Helpers

    private func linearPath(from points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for pt in points.dropFirst() {
                path.addLine(to: pt)
            }
        }
    }

    private func smoothPath(from points: [CGPoint]) -> Path {
        guard points.count > 2 else { return linearPath(from: points) }
        return Path { path in
            path.move(to: points[0])
            for i in 1..<(points.count - 1) {
                let mid = CGPoint(
                    x: (points[i].x + points[i + 1].x) * 0.5,
                    y: (points[i].y + points[i + 1].y) * 0.5
                )
                path.addQuadCurve(to: mid, control: points[i])
            }
            if let last = points.last {
                path.addLine(to: last)
            }
        }
    }

    private func finalDirectionVector(from points: [CGPoint]) -> (tip: CGPoint, unit: CGVector)? {
        guard let tip = points.last else { return nil }
        for point in points.dropLast().reversed() {
            let dx = tip.x - point.x
            let dy = tip.y - point.y
            let length = hypot(dx, dy)
            if length > 2.5 {
                return (tip, CGVector(dx: dx / length, dy: dy / length))
            }
        }
        return nil
    }

    private func drawArrowHead(
        points: [CGPoint],
        color: Color,
        lineWidth: CGFloat,
        context: inout GraphicsContext
    ) {
        guard let (tip, dir) = finalDirectionVector(from: points) else { return }
        let arrowLength = max(7.0, lineWidth * 4.0)
        let arrowWidth = max(5.0, lineWidth * 2.8)
        let perp = CGVector(dx: -dir.dy, dy: dir.dx)

        let base = CGPoint(x: tip.x - dir.dx * arrowLength, y: tip.y - dir.dy * arrowLength)
        let left = CGPoint(x: base.x + perp.dx * arrowWidth * 0.5, y: base.y + perp.dy * arrowWidth * 0.5)
        let right = CGPoint(x: base.x - perp.dx * arrowWidth * 0.5, y: base.y - perp.dy * arrowWidth * 0.5)

        var head = Path()
        head.move(to: tip)
        head.addLine(to: left)
        head.addLine(to: right)
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }

    private func drawScreenBar(
        points: [CGPoint],
        color: Color,
        lineWidth: CGFloat,
        context: inout GraphicsContext
    ) {
        guard let (tip, dir) = finalDirectionVector(from: points) else { return }
        let halfBar = max(6.0, lineWidth * 3.4)
        let perp = CGVector(dx: -dir.dy, dy: dir.dx)

        let p1 = CGPoint(x: tip.x + perp.dx * halfBar, y: tip.y + perp.dy * halfBar)
        let p2 = CGPoint(x: tip.x - perp.dx * halfBar, y: tip.y - perp.dy * halfBar)

        var bar = Path()
        bar.move(to: p1)
        bar.addLine(to: p2)
        context.stroke(
            bar,
            with: .color(color),
            style: StrokeStyle(lineWidth: lineWidth * 1.4, lineCap: .round)
        )
    }

    private func makeZigzagPoints(from points: [CGPoint], step: CGFloat, amplitude: CGFloat) -> [CGPoint] {
        guard points.count >= 2 else { return points }

        // Resample polyline at uniform step intervals
        var resampled: [CGPoint] = [points[0]]
        var accumulated: CGFloat = 0

        for i in 1..<points.count {
            let a = points[i - 1]
            let b = points[i]
            let segLen = hypot(b.x - a.x, b.y - a.y)
            guard segLen > 0.001 else { continue }

            var distAlong = step - accumulated
            while distAlong <= segLen {
                let t = distAlong / segLen
                resampled.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                distAlong += step
            }
            accumulated = segLen - (distAlong - step)
        }

        if let last = points.last {
            resampled.append(last)
        }
        guard resampled.count > 3 else { return points }

        // Offset interior points alternating left/right perpendicular to motion
        var zigzag: [CGPoint] = [resampled[0]]
        for i in 1..<(resampled.count - 1) {
            let prev = resampled[i - 1]
            let next = resampled[i + 1]
            let dx = next.x - prev.x
            let dy = next.y - prev.y
            let len = hypot(dx, dy)
            guard len > 0.001 else {
                zigzag.append(resampled[i])
                continue
            }
            let sign: CGFloat = (i % 2 == 0) ? 1 : -1
            let nx = (-dy / len) * amplitude * sign
            let ny = (dx / len) * amplitude * sign
            zigzag.append(CGPoint(x: resampled[i].x + nx, y: resampled[i].y + ny))
        }
        zigzag.append(resampled[resampled.count - 1])
        return zigzag
    }
}
