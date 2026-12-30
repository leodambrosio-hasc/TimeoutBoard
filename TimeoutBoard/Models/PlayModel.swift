import Foundation
import SwiftData

@Model
final class Play {
    var id: UUID
    var title: String
    var categoryRaw: String
    var courtTypeRaw: String
    var themeRaw: String
    var notes: String
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date
    var framesData: Data

    init(
        id: UUID = UUID(),
        title: String,
        category: PlayCategory = .halfCourt,
        courtType: CourtType = .half,
        theme: CourtTheme = .tacticalDark,
        notes: String = "",
        isFavorite: Bool = false,
        frames: [PlayFrame] = [FormationPreset.fiveOut.buildFrame(courtType: .half, showDefense: true)]
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.courtTypeRaw = courtType.rawValue
        self.themeRaw = theme.rawValue
        self.notes = notes
        self.isFavorite = isFavorite
        let now = Date()
        self.createdAt = now
        self.updatedAt = now
        self.framesData = Self.encodeFrames(frames)
    }

    var category: PlayCategory {
        get { PlayCategory(rawValue: categoryRaw) ?? .halfCourt }
        set { categoryRaw = newValue.rawValue }
    }

    var courtType: CourtType {
        get { CourtType(rawValue: courtTypeRaw) ?? .half }
        set { courtTypeRaw = newValue.rawValue }
    }

    var theme: CourtTheme {
        get { CourtTheme(rawValue: themeRaw) ?? .tacticalDark }
        set { themeRaw = newValue.rawValue }
    }

    var frames: [PlayFrame] {
        get {
            guard let decoded = try? JSONDecoder().decode([PlayFrame].self, from: framesData),
                  !decoded.isEmpty else {
                return [FormationPreset.fiveOut.buildFrame(courtType: courtType, showDefense: true)]
            }
            return decoded
        }
        set {
            framesData = Self.encodeFrames(newValue)
            updatedAt = Date()
        }
    }

    private static func encodeFrames(_ frames: [PlayFrame]) -> Data {
        (try? JSONEncoder().encode(frames)) ?? Data()
    }
}
