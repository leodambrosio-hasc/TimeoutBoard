import Foundation
import SwiftData

struct PracticeBlock: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var durationMinutes: Int
    var notes: String
    var linkedPlayID: UUID?
}

@Model
final class PracticePlan {
    var id: UUID
    var title: String
    var focus: String
    var date: Date
    var blocksData: Data

    init(
        id: UUID = UUID(),
        title: String,
        focus: String = "",
        date: Date = Date(),
        blocks: [PracticeBlock] = []
    ) {
        self.id = id
        self.title = title
        self.focus = focus
        self.date = date
        self.blocksData = (try? JSONEncoder().encode(blocks)) ?? Data()
    }

    var blocks: [PracticeBlock] {
        get {
            (try? JSONDecoder().decode([PracticeBlock].self, from: blocksData)) ?? []
        }
        set {
            blocksData = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }

    var totalMinutes: Int {
        blocks.reduce(0) { $0 + $1.durationMinutes }
    }
}
