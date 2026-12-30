import SwiftUI

/// Renders an accurate FIBA basketball court (half or full) using SwiftUI Canvas.
struct BasketballCourtView: View {
    let courtType: CourtType
    let theme: CourtTheme
    var isCompact: Bool = false

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            context.fill(Path(rect), with: .color(theme.backgroundColor))

            drawSurfaceTexture(in: rect, context: &context)

            let lineWidth: CGFloat = isCompact ? max(1.0, size.width * 0.0055) : max(1.75, size.width * 0.0055)

            switch courtType {
            case .half:
                drawHalfCourtLines(
                    in: rect,
                    metersHeight: 14.0,
                    mirroredFromBottom: false,
                    lineWidth: lineWidth,
                    context: &context
                )
            case .full:
                let topHalf = CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.5)
                let bottomHalf = CGRect(x: 0, y: size.height * 0.5, width: size.width, height: size.height * 0.5)
                drawHalfCourtLines(
                    in: topHalf,
                    metersHeight: 14.0,
                    mirroredFromBottom: false,
                    lineWidth: lineWidth,
                    context: &context
                )
                drawHalfCourtLines(
                    in: bottomHalf,
                    metersHeight: 14.0,
                    mirroredFromBottom: true,
                    lineWidth: lineWidth,
                    context: &context
                )
                drawCenterCourt(in: rect, lineWidth: lineWidth, context: &context)
            }

            // Crisp outer court boundary
            let inset = lineWidth * 0.5
            let boundary = rect.insetBy(dx: inset, dy: inset)
            context.stroke(
                Path(roundedRect: boundary, cornerRadius: isCompact ? 6 : 12),
                with: .color(theme.lineColor),
                style: StrokeStyle(lineWidth: lineWidth)
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: isCompact ? 8 : 16, style: .continuous))
    }

    private func drawSurfaceTexture(in rect: CGRect, context: inout GraphicsContext) {
        switch theme {
        case .hardwood:
            let plankCount = 12
            let plankWidth = rect.width / CGFloat(plankCount)
            for i in 0..<plankCount where i % 2 == 1 {
                let strip = CGRect(x: CGFloat(i) * plankWidth, y: 0, width: plankWidth, height: rect.height)
                context.fill(Path(strip), with: .color(theme.subtleDetailColor))
            }
        case .tacticalDark, .blueprint:
            let step = max(18, rect.width / 15.0)
            var gridPath = Path()
            var x: CGFloat = step
            while x < rect.width {
                gridPath.move(to: CGPoint(x: x, y: 0))
                gridPath.addLine(to: CGPoint(x: x, y: rect.height))
                x += step
            }
            var y: CGFloat = step
            while y < rect.height {
                gridPath.move(to: CGPoint(x: 0, y: y))
                gridPath.addLine(to: CGPoint(x: rect.width, y: y))
                y += step
            }
            context.stroke(gridPath, with: .color(theme.subtleDetailColor), lineWidth: 0.6)
        }
    }

    private func drawHalfCourtLines(
        in halfRect: CGRect,
        metersHeight: CGFloat,
        mirroredFromBottom: Bool,
        lineWidth: CGFloat,
        context: inout GraphicsContext
    ) {
        // FIBA standard: 15m wide, 14m half-court depth
        let metersWidth: CGFloat = 15.0
        let scaleX = halfRect.width / metersWidth
        let scaleY = halfRect.height / metersHeight
        let unit = min(scaleX, scaleY)

        func pt(_ xm: CGFloat, _ ym: CGFloat) -> CGPoint {
            let px = halfRect.minX + xm * scaleX
            let py = mirroredFromBottom
                ? (halfRect.maxY - ym * scaleY)
                : (halfRect.minY + ym * scaleY)
            return CGPoint(x: px, y: py)
        }

        // 1. Paint / Key (4.9m wide, 5.8m deep)
        let keyLeft = (15.0 - 4.9) * 0.5
        let keyRight = keyLeft + 4.9
        let keyTop = pt(keyLeft, 0.0)
        let keyBottom = pt(keyRight, 5.8)
        let keyRect = CGRect(
            x: min(keyTop.x, keyBottom.x),
            y: min(keyTop.y, keyBottom.y),
            width: abs(keyBottom.x - keyTop.x),
            height: abs(keyBottom.y - keyTop.y)
        )
        context.fill(Path(keyRect), with: .color(theme.paintColor))
        context.stroke(Path(keyRect), with: .color(theme.lineColor), lineWidth: lineWidth)

        // 2. Free Throw Circle (center at (7.5, 5.8), radius 1.8m)
        let ftCenter = pt(7.5, 5.8)
        let ftRadius = 1.8 * unit
        let solidCircle = Path { p in
            p.addArc(
                center: ftCenter,
                radius: ftRadius,
                startAngle: .degrees(mirroredFromBottom ? 180 : 0),
                endAngle: .degrees(mirroredFromBottom ? 360 : 180),
                clockwise: false
            )
        }
        context.stroke(solidCircle, with: .color(theme.lineColor), lineWidth: lineWidth)

        if !isCompact {
            let dashedCircle = Path { p in
                p.addArc(
                    center: ftCenter,
                    radius: ftRadius,
                    startAngle: .degrees(mirroredFromBottom ? 0 : 180),
                    endAngle: .degrees(mirroredFromBottom ? 180 : 360),
                    clockwise: false
                )
            }
            context.stroke(
                dashedCircle,
                with: .color(theme.lineColor.opacity(0.65)),
                style: StrokeStyle(lineWidth: lineWidth * 0.85, dash: [4, 4])
            )
        }

        // 3. 3-Point Line (FIBA: 6.75m arc centered at basket (7.5, 1.575), straight corners at 0.9m from sideline)
        let rimCenter = pt(7.5, 1.575)
        let threeRadius = 6.75 * unit
        let dyIntercept: CGFloat = 1.415 // sqrt(6.75^2 - 6.6^2)
        let interceptY = 1.575 + dyIntercept
        let cornerLeftStart = pt(0.9, 0.0)
        let cornerLeftEnd = pt(0.9, interceptY)
        let cornerRightStart = pt(14.1, 0.0)
        let cornerRightEnd = pt(14.1, interceptY)

        let angleOffset = atan2(dyIntercept, 6.6) * 180.0 / .pi
        let threePath = Path { p in
            p.move(to: cornerLeftStart)
            p.addLine(to: cornerLeftEnd)
            if mirroredFromBottom {
                p.addArc(
                    center: rimCenter,
                    radius: threeRadius,
                    startAngle: .degrees(180 + angleOffset),
                    endAngle: .degrees(360 - angleOffset),
                    clockwise: false
                )
            } else {
                p.addArc(
                    center: rimCenter,
                    radius: threeRadius,
                    startAngle: .degrees(180 - angleOffset),
                    endAngle: .degrees(angleOffset),
                    clockwise: true
                )
            }
            p.addLine(to: cornerRightEnd)
            p.addLine(to: cornerRightStart)
        }
        context.stroke(threePath, with: .color(theme.lineColor), lineWidth: lineWidth)

        // 4. Restricted Area Arc (radius 1.25m)
        if !isCompact {
            let raRadius = 1.25 * unit
            let raPath = Path { p in
                p.addArc(
                    center: rimCenter,
                    radius: raRadius,
                    startAngle: .degrees(mirroredFromBottom ? 180 : 0),
                    endAngle: .degrees(mirroredFromBottom ? 360 : 180),
                    clockwise: false
                )
            }
            context.stroke(raPath, with: .color(theme.lineColor.opacity(0.8)), lineWidth: lineWidth * 0.85)
        }

        // 5. Half-court arc on single half-court view
        if courtType == .half {
            let centerSpot = pt(7.5, 14.0)
            let centerArc = Path { p in
                p.addArc(
                    center: centerSpot,
                    radius: 1.8 * unit,
                    startAngle: .degrees(180),
                    endAngle: .degrees(360),
                    clockwise: false
                )
            }
            context.stroke(centerArc, with: .color(theme.lineColor), lineWidth: lineWidth)
        }

        // 6. Backboard (y = 1.2m, width 1.8m) & Rim
        let boardLeft = pt(6.6, 1.2)
        let boardRight = pt(8.4, 1.2)
        var boardPath = Path()
        boardPath.move(to: boardLeft)
        boardPath.addLine(to: boardRight)
        context.stroke(
            boardPath,
            with: .color(theme.lineColor),
            style: StrokeStyle(lineWidth: lineWidth * 1.4, lineCap: .round)
        )

        let rimRadius = max(isCompact ? 2.5 : 5.0, 0.25 * unit)
        let rimRect = CGRect(
            x: rimCenter.x - rimRadius,
            y: rimCenter.y - rimRadius,
            width: rimRadius * 2,
            height: rimRadius * 2
        )
        context.stroke(
            Path(ellipseIn: rimRect),
            with: .color(theme.rimColor),
            lineWidth: lineWidth * 1.25
        )
    }

    private func drawCenterCourt(in rect: CGRect, lineWidth: CGFloat, context: inout GraphicsContext) {
        var midLine = Path()
        midLine.move(to: CGPoint(x: 0, y: rect.midY))
        midLine.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        context.stroke(midLine, with: .color(theme.lineColor), lineWidth: lineWidth)

        let radius = (rect.width / 15.0) * 1.8
        let circleRect = CGRect(
            x: rect.midX - radius,
            y: rect.midY - radius,
            width: radius * 2,
            height: radius * 2
        )
        context.stroke(Path(ellipseIn: circleRect), with: .color(theme.lineColor), lineWidth: lineWidth)
    }
}
