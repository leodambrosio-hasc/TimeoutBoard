import CoreGraphics
import Foundation

/// Normalized coordinate (0.0 ... 1.0) independent of screen size or device orientation.
struct CourtPoint: Codable, Hashable {
    var x: Double
    var y: Double

    func clamped(minValue: Double = 0.03, maxValue: Double = 0.97) -> CourtPoint {
        CourtPoint(
            x: min(max(x, minValue), maxValue),
            y: min(max(y, minValue), maxValue)
        )
    }

    func cgPoint(in size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    static func from(_ point: CGPoint, in size: CGSize) -> CourtPoint {
        guard size.width > 0, size.height > 0 else {
            return CourtPoint(x: 0.5, y: 0.5)
        }
        return CourtPoint(
            x: Double(point.x / size.width),
            y: Double(point.y / size.height)
        ).clamped(minValue: 0.015, maxValue: 0.985)
    }
}

enum PlayerTeam: String, Codable, Hashable {
    case offense
    case defense
}

struct PlayerToken: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var number: Int
    var team: PlayerTeam
    var position: CourtPoint
}

struct TacticalStroke: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var tool: DrawingTool
    var color: StrokePalette
    var points: [CourtPoint]
}

/// Single step/frame in a play diagram. Animating between frames interpolates player and ball coordinates.
struct PlayFrame: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var players: [PlayerToken]
    var ballPosition: CourtPoint
    var showDefense: Bool
    var showBall: Bool = true
    var strokes: [TacticalStroke]

    enum CodingKeys: String, CodingKey {
        case id, title, players, ballPosition, showDefense, showBall, strokes
    }

    init(
        id: UUID = UUID(),
        title: String,
        players: [PlayerToken],
        ballPosition: CourtPoint,
        showDefense: Bool,
        showBall: Bool = true,
        strokes: [TacticalStroke]
    ) {
        self.id = id
        self.title = title
        self.players = players
        self.ballPosition = ballPosition
        self.showDefense = showDefense
        self.showBall = showBall
        self.strokes = strokes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? "Step"
        players = try container.decodeIfPresent([PlayerToken].self, forKey: .players) ?? []
        ballPosition = try container.decodeIfPresent(CourtPoint.self, forKey: .ballPosition) ?? CourtPoint(x: 0.54, y: 0.69)
        showDefense = try container.decodeIfPresent(Bool.self, forKey: .showDefense) ?? true
        showBall = try container.decodeIfPresent(Bool.self, forKey: .showBall) ?? true
        strokes = try container.decodeIfPresent([TacticalStroke].self, forKey: .strokes) ?? []
    }

    /// Duplicates player/ball positions for the next tactical step while clearing drawn arrows.
    func nextStep(title: String) -> PlayFrame {
        PlayFrame(
            id: UUID(),
            title: title,
            players: players,
            ballPosition: ballPosition,
            showDefense: showDefense,
            showBall: showBall,
            strokes: []
        )
    }

    /// Deep copy with a new frame ID (retains strokes).
    func duplicated(title: String) -> PlayFrame {
        PlayFrame(
            id: UUID(),
            title: title,
            players: players,
            ballPosition: ballPosition,
            showDefense: showDefense,
            showBall: showBall,
            strokes: strokes.map {
                TacticalStroke(id: UUID(), tool: $0.tool, color: $0.color, points: $0.points)
            }
        )
    }
}
