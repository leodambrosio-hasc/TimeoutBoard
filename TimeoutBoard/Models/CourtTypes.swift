import SwiftUI

/// Half-court vs. full-court orientation using official FIBA dimensions (15m x 14m half, 15m x 28m full).
enum CourtType: String, Codable, CaseIterable, Identifiable {
    case half
    case full

    var id: String { rawValue }

    var title: String {
        switch self {
        case .half: return "Half"
        case .full: return "Full"
        }
    }

    var fullTitle: String {
        switch self {
        case .half: return "Half Court"
        case .full: return "Full Court"
        }
    }

    var systemImage: String {
        switch self {
        case .half: return "rectangle.split.1x2"
        case .full: return "sportscourt"
        }
    }

    /// Width-to-height aspect ratio.
    var aspectRatio: CGFloat {
        switch self {
        case .half: return 15.0 / 14.0
        case .full: return 15.0 / 28.0
        }
    }
}

/// Visual surface styles for the tactical court.
enum CourtTheme: String, Codable, CaseIterable, Identifiable {
    case hardwood
    case tacticalDark
    case blueprint

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hardwood: return "Hardwood"
        case .tacticalDark: return "Tactical Dark"
        case .blueprint: return "Blueprint"
        }
    }

    var systemImage: String {
        switch self {
        case .hardwood: return "square.grid.3x1.below.line.grid.1x2"
        case .tacticalDark: return "moon.fill"
        case .blueprint: return "ruler"
        }
    }

    var backgroundColor: Color {
        switch self {
        case .hardwood: return Color(red: 0.87, green: 0.72, blue: 0.53)
        case .tacticalDark: return Color(red: 0.086, green: 0.106, blue: 0.133)
        case .blueprint: return Color(red: 0.059, green: 0.161, blue: 0.259)
        }
    }

    var paintColor: Color {
        switch self {
        case .hardwood: return Color(red: 0.76, green: 0.34, blue: 0.16).opacity(0.24)
        case .tacticalDark: return Color(red: 0.976, green: 0.451, blue: 0.086).opacity(0.14)
        case .blueprint: return Color.white.opacity(0.08)
        }
    }

    var lineColor: Color {
        switch self {
        case .hardwood: return Color.white.opacity(0.92)
        case .tacticalDark: return Color.white.opacity(0.78)
        case .blueprint: return Color.white.opacity(0.84)
        }
    }

    var subtleDetailColor: Color {
        switch self {
        case .hardwood: return Color(red: 0.68, green: 0.50, blue: 0.31).opacity(0.22)
        case .tacticalDark: return Color.white.opacity(0.05)
        case .blueprint: return Color.cyan.opacity(0.10)
        }
    }

    var rimColor: Color {
        Color(red: 0.976, green: 0.451, blue: 0.086)
    }

    var offenseTokenFill: Color {
        switch self {
        case .hardwood: return Color(red: 0.95, green: 0.38, blue: 0.07)
        case .tacticalDark: return Color(red: 0.976, green: 0.451, blue: 0.086)
        case .blueprint: return Color(red: 0.976, green: 0.451, blue: 0.086)
        }
    }

    var defenseTokenFill: Color {
        switch self {
        case .hardwood: return Color(red: 0.12, green: 0.16, blue: 0.23)
        case .tacticalDark: return Color(red: 0.14, green: 0.23, blue: 0.35)
        case .blueprint: return Color(red: 0.09, green: 0.27, blue: 0.44)
        }
    }

    var defenseTokenBorder: Color {
        switch self {
        case .hardwood: return Color.white
        case .tacticalDark: return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .blueprint: return Color.cyan
        }
    }
}

/// Interactive tactical tools exposed in the floating palette.
enum DrawingTool: String, Codable, CaseIterable, Identifiable {
    case move
    case cut
    case pass
    case dribble
    case screen
    case freehand

    var id: String { rawValue }

    var title: String {
        switch self {
        case .move: return "Move"
        case .cut: return "Cut"
        case .pass: return "Pass"
        case .dribble: return "Dribble"
        case .screen: return "Screen"
        case .freehand: return "Pen"
        }
    }

    var systemImage: String {
        switch self {
        case .move: return "hand.draw"
        case .cut: return "arrow.up.right"
        case .pass: return "arrow.turn.up.right"
        case .dribble: return "scribble"
        case .screen: return "t.square"
        case .freehand: return "pencil.tip"
        }
    }
}

/// High-contrast tactical stroke palette.
enum StrokePalette: String, Codable, CaseIterable, Identifiable {
    case orange
    case white
    case cyan
    case yellow
    case red
    case green

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }

    var color: Color {
        switch self {
        case .orange: return Color(red: 0.976, green: 0.451, blue: 0.086)
        case .white: return .white
        case .cyan: return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .yellow: return Color(red: 0.98, green: 0.80, blue: 0.08)
        case .red: return Color(red: 0.94, green: 0.27, blue: 0.27)
        case .green: return Color(red: 0.13, green: 0.77, blue: 0.37)
        }
    }
}

/// Playbook categorization tags.
enum PlayCategory: String, Codable, CaseIterable, Identifiable {
    case ato = "ATO"
    case halfCourt = "Half Court"
    case blobSlob = "BLOB / SLOB"
    case zone = "Zone"
    case defense = "Defense"
    case drill = "Drills"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .ato: return "timer"
        case .halfCourt: return "sportscourt"
        case .blobSlob: return "arrow.up.forward.square"
        case .zone: return "square.grid.2x2"
        case .defense: return "shield.lefthalf.filled"
        case .drill: return "figure.basketball"
        }
    }

    var tint: Color {
        switch self {
        case .ato: return Color(red: 0.976, green: 0.451, blue: 0.086)
        case .halfCourt: return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .blobSlob: return Color(red: 0.66, green: 0.33, blue: 0.97)
        case .zone: return Color(red: 0.13, green: 0.77, blue: 0.37)
        case .defense: return Color(red: 0.94, green: 0.27, blue: 0.27)
        case .drill: return Color(red: 0.98, green: 0.80, blue: 0.08)
        }
    }
}

/// Quick-setup tactical formations for instant board resets.
enum FormationPreset: String, CaseIterable, Identifiable {
    case fiveOut = "5-Out"
    case horns = "Horns"
    case oneFourHigh = "1-4 High"
    case boxBlob = "Box BLOB"
    case twoThreeZone = "2-3 Zone"
    case empty = "Empty Court"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .fiveOut: return "pentagon"
        case .horns: return "arrow.triangle.branch"
        case .oneFourHigh: return "line.3.horizontal"
        case .boxBlob: return "square.grid.2x2"
        case .twoThreeZone: return "shield"
        case .empty: return "square.dashed"
        }
    }

    static func defaultPosition(for team: PlayerTeam, number: Int, courtType: CourtType) -> CourtPoint {
        let clampedNumber = min(max(number, 1), 5)
        let offenseSpots: [CourtPoint] = [
            CourtPoint(x: 0.50, y: 0.72),
            CourtPoint(x: 0.13, y: 0.45),
            CourtPoint(x: 0.87, y: 0.45),
            CourtPoint(x: 0.09, y: 0.16),
            CourtPoint(x: 0.91, y: 0.16)
        ]
        let defenseSpots: [CourtPoint] = [
            CourtPoint(x: 0.50, y: 0.58),
            CourtPoint(x: 0.25, y: 0.39),
            CourtPoint(x: 0.75, y: 0.39),
            CourtPoint(x: 0.22, y: 0.17),
            CourtPoint(x: 0.78, y: 0.17)
        ]

        let base = (team == .offense ? offenseSpots : defenseSpots)[clampedNumber - 1]
        switch courtType {
        case .half:
            return base
        case .full:
            return CourtPoint(x: base.x, y: base.y * 0.48)
        }
    }

    func buildFrame(courtType: CourtType, showDefense: Bool, title: String = "Step 1") -> PlayFrame {
        if self == .empty {
            let ball = courtType == .half ? CourtPoint(x: 0.50, y: 0.52) : CourtPoint(x: 0.50, y: 0.26)
            return PlayFrame(
                title: title,
                players: [],
                ballPosition: ball,
                showDefense: false,
                showBall: true,
                strokes: []
            )
        }

        let offenseCoords: [(Int, Double, Double)]
        let defenseCoords: [(Int, Double, Double)]
        let ball: CourtPoint

        switch self {
        case .fiveOut:
            offenseCoords = [
                (1, 0.50, 0.72),
                (2, 0.13, 0.45),
                (3, 0.87, 0.45),
                (4, 0.09, 0.16),
                (5, 0.91, 0.16)
            ]
            defenseCoords = [
                (1, 0.50, 0.58),
                (2, 0.25, 0.39),
                (3, 0.75, 0.39),
                (4, 0.22, 0.17),
                (5, 0.78, 0.17)
            ]
            ball = CourtPoint(x: 0.54, y: 0.69)

        case .horns:
            offenseCoords = [
                (1, 0.50, 0.72),
                (2, 0.09, 0.16),
                (3, 0.91, 0.16),
                (4, 0.33, 0.44),
                (5, 0.67, 0.44)
            ]
            defenseCoords = [
                (1, 0.50, 0.59),
                (2, 0.20, 0.17),
                (3, 0.80, 0.17),
                (4, 0.36, 0.34),
                (5, 0.64, 0.34)
            ]
            ball = CourtPoint(x: 0.54, y: 0.69)

        case .oneFourHigh:
            offenseCoords = [
                (1, 0.50, 0.72),
                (2, 0.14, 0.44),
                (3, 0.86, 0.44),
                (4, 0.34, 0.42),
                (5, 0.66, 0.42)
            ]
            defenseCoords = [
                (1, 0.50, 0.58),
                (2, 0.24, 0.37),
                (3, 0.76, 0.37),
                (4, 0.38, 0.31),
                (5, 0.62, 0.31)
            ]
            ball = CourtPoint(x: 0.54, y: 0.69)

        case .boxBlob:
            offenseCoords = [
                (1, 0.30, 0.04),
                (2, 0.35, 0.36),
                (3, 0.65, 0.36),
                (4, 0.35, 0.19),
                (5, 0.65, 0.19)
            ]
            defenseCoords = [
                (1, 0.34, 0.11),
                (2, 0.41, 0.31),
                (3, 0.59, 0.31),
                (4, 0.41, 0.17),
                (5, 0.59, 0.17)
            ]
            ball = CourtPoint(x: 0.33, y: 0.05)

        case .twoThreeZone:
            offenseCoords = [
                (1, 0.50, 0.73),
                (2, 0.14, 0.48),
                (3, 0.86, 0.48),
                (4, 0.50, 0.41),
                (5, 0.24, 0.16)
            ]
            defenseCoords = [
                (1, 0.37, 0.45),
                (2, 0.63, 0.45),
                (3, 0.24, 0.23),
                (4, 0.76, 0.23),
                (5, 0.50, 0.19)
            ]
            ball = CourtPoint(x: 0.54, y: 0.70)

        case .empty:
            offenseCoords = []
            defenseCoords = []
            ball = CourtPoint(x: 0.50, y: 0.52)
        }

        // Map half-court normalized Y (0...1 in attacking half) onto full-court top half if needed
        let mapPoint: (Double, Double) -> CourtPoint = { x, y in
            switch courtType {
            case .half:
                return CourtPoint(x: x, y: y)
            case .full:
                return CourtPoint(x: x, y: y * 0.48)
            }
        }

        var players: [PlayerToken] = offenseCoords.map { num, x, y in
            PlayerToken(number: num, team: .offense, position: mapPoint(x, y))
        }
        if showDefense {
            players.append(contentsOf: defenseCoords.map { num, x, y in
                PlayerToken(number: num, team: .defense, position: mapPoint(x, y))
            })
        }

        let mappedBall = mapPoint(ball.x, ball.y)
        return PlayFrame(
            title: title,
            players: players,
            ballPosition: mappedBall,
            showDefense: showDefense,
            showBall: true,
            strokes: []
        )
    }
}

/// Defensive reaction rules used during dynamic tactical simulation.
enum DefensiveCoverage: String, CaseIterable, Identifiable {
    case manHelp = "Help"
    case switchAll = "Switch"
    case drop = "Drop"

    var id: String { rawValue }
}
