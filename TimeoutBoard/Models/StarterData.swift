import Foundation
import SwiftData

enum StarterData {
    static func seedIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<Play>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return }

        let hornsPlay = makeHornsFlarePlay()
        let spainPlay = makeSpainPnRPlay()
        let boxPlay = makeBoxLobPlay()
        let fiveOutPlay = makeFiveOutMotionPlay()
        let shellDrill = makeShellDrillPlay()

        [hornsPlay, spainPlay, boxPlay, fiveOutPlay, shellDrill].forEach {
            context.insert($0)
        }

        let starterPractice = PracticePlan(
            title: "Pre-Game Tactical Session",
            focus: "ATO execution, late-clock Spain PnR & 4v4 shell closeouts",
            date: Date(),
            blocks: [
                PracticeBlock(
                    title: "4v4 Shell Drill Warm-Up",
                    durationMinutes: 15,
                    notes: "Jump to the ball, low-man help & sprint closeouts.",
                    linkedPlayID: shellDrill.id
                ),
                PracticeBlock(
                    title: "5-Out Spacing & Backdoor Reads",
                    durationMinutes: 20,
                    notes: "Read overplay on wing entry; hit corner drift on help.",
                    linkedPlayID: fiveOutPlay.id
                ),
                PracticeBlock(
                    title: "Spain Pick & Roll Breakdown",
                    durationMinutes: 25,
                    notes: "3-on-3 top side -> full 5v5 vs drop and switch coverages.",
                    linkedPlayID: spainPlay.id
                ),
                PracticeBlock(
                    title: "ATO & BLOB Specials",
                    durationMinutes: 15,
                    notes: "Walkthrough Horns Flare and Box Lob under 4s clock.",
                    linkedPlayID: hornsPlay.id
                )
            ]
        )
        context.insert(starterPractice)
        try? context.save()
    }

    // MARK: - Helper Builders

    private static func makePlayers(
        offense: [(Int, Double, Double)],
        defense: [(Int, Double, Double)]
    ) -> [PlayerToken] {
        var tokens = offense.map { PlayerToken(number: $0.0, team: .offense, position: CourtPoint(x: $0.1, y: $0.2)) }
        tokens.append(contentsOf: defense.map { PlayerToken(number: $0.0, team: .defense, position: CourtPoint(x: $0.1, y: $0.2)) })
        return tokens
    }

    private static func stroke(_ tool: DrawingTool, _ color: StrokePalette, _ pts: [(Double, Double)]) -> TacticalStroke {
        TacticalStroke(tool: tool, color: color, points: pts.map { CourtPoint(x: $0.0, y: $0.1) })
    }

    // MARK: - 1. Horns Flare (ATO)

    private static func makeHornsFlarePlay() -> Play {
        let frame1 = PlayFrame(
            title: "Entry & Flare",
            players: makePlayers(
                offense: [(1, 0.50, 0.72), (2, 0.09, 0.16), (3, 0.91, 0.16), (4, 0.34, 0.43), (5, 0.66, 0.43)],
                defense: [(1, 0.50, 0.59), (2, 0.21, 0.17), (3, 0.79, 0.17), (4, 0.37, 0.34), (5, 0.63, 0.34)]
            ),
            ballPosition: CourtPoint(x: 0.54, y: 0.69),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.50, 0.70), (0.64, 0.45)]),
                stroke(.screen, .orange, [(0.36, 0.44), (0.47, 0.66)]),
                stroke(.cut, .orange, [(0.49, 0.72), (0.28, 0.64), (0.16, 0.46)])
            ]
        )

        let frame2 = PlayFrame(
            title: "Elbow Kick",
            players: makePlayers(
                offense: [(1, 0.15, 0.45), (2, 0.09, 0.16), (3, 0.91, 0.16), (4, 0.49, 0.63), (5, 0.66, 0.43)],
                defense: [(1, 0.28, 0.44), (2, 0.21, 0.17), (3, 0.79, 0.17), (4, 0.45, 0.48), (5, 0.63, 0.34)]
            ),
            ballPosition: CourtPoint(x: 0.64, y: 0.40),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.63, 0.43), (0.19, 0.45)]),
                stroke(.cut, .yellow, [(0.66, 0.42), (0.55, 0.20)])
            ]
        )

        let frame3 = PlayFrame(
            title: "Read / Roll",
            players: makePlayers(
                offense: [(1, 0.15, 0.45), (2, 0.09, 0.16), (3, 0.91, 0.16), (4, 0.46, 0.66), (5, 0.53, 0.19)],
                defense: [(1, 0.22, 0.43), (2, 0.21, 0.17), (3, 0.79, 0.17), (4, 0.46, 0.52), (5, 0.53, 0.14)]
            ),
            ballPosition: CourtPoint(x: 0.18, y: 0.43),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.18, 0.44), (0.49, 0.21)])
            ]
        )

        return Play(
            title: "Horns Flare",
            category: .ato,
            courtType: .half,
            theme: .tacticalDark,
            notes: "Great ATO vs switching or aggressive ball-screen defense. 1 uses 4's flare screen after entering to 5 at the elbow.",
            isFavorite: true,
            frames: [frame1, frame2, frame3]
        )
    }

    // MARK: - 2. Spain Pick & Roll

    private static func makeSpainPnRPlay() -> Play {
        let frame1 = PlayFrame(
            title: "Stack Setup",
            players: makePlayers(
                offense: [(1, 0.54, 0.73), (2, 0.10, 0.18), (3, 0.50, 0.38), (4, 0.89, 0.20), (5, 0.44, 0.58)],
                defense: [(1, 0.52, 0.61), (2, 0.22, 0.19), (3, 0.50, 0.29), (4, 0.78, 0.20), (5, 0.46, 0.47)]
            ),
            ballPosition: CourtPoint(x: 0.58, y: 0.70),
            showDefense: true,
            strokes: [
                stroke(.screen, .orange, [(0.45, 0.59), (0.51, 0.69)]),
                stroke(.dribble, .white, [(0.54, 0.73), (0.37, 0.59), (0.35, 0.44)])
            ]
        )

        let frame2 = PlayFrame(
            title: "Back Screen",
            players: makePlayers(
                offense: [(1, 0.34, 0.43), (2, 0.10, 0.18), (3, 0.46, 0.35), (4, 0.89, 0.20), (5, 0.48, 0.57)],
                defense: [(1, 0.42, 0.48), (2, 0.22, 0.19), (3, 0.48, 0.25), (4, 0.78, 0.20), (5, 0.47, 0.39)]
            ),
            ballPosition: CourtPoint(x: 0.34, y: 0.39),
            showDefense: true,
            strokes: [
                stroke(.screen, .yellow, [(0.47, 0.37), (0.47, 0.43)]),
                stroke(.cut, .orange, [(0.48, 0.55), (0.50, 0.19)]),
                stroke(.cut, .green, [(0.45, 0.35), (0.72, 0.58)])
            ]
        )

        let frame3 = PlayFrame(
            title: "Pocket / Pop",
            players: makePlayers(
                offense: [(1, 0.33, 0.34), (2, 0.10, 0.18), (3, 0.72, 0.58), (4, 0.89, 0.20), (5, 0.50, 0.18)],
                defense: [(1, 0.38, 0.39), (2, 0.22, 0.19), (3, 0.61, 0.42), (4, 0.78, 0.20), (5, 0.50, 0.13)]
            ),
            ballPosition: CourtPoint(x: 0.35, y: 0.31),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.35, 0.33), (0.49, 0.20)]),
                stroke(.pass, .yellow, [(0.35, 0.35), (0.69, 0.56)])
            ]
        )

        return Play(
            title: "Spain Pick & Roll",
            category: .halfCourt,
            courtType: .half,
            theme: .hardwood,
            notes: "3 sets a back-screen on 5's defender right as 5 rolls off the ball screen, then pops to the top for a 3.",
            isFavorite: true,
            frames: [frame1, frame2, frame3]
        )
    }

    // MARK: - 3. Box Lob (BLOB)

    private static func makeBoxLobPlay() -> Play {
        let frame1 = PlayFrame(
            title: "Box Screen",
            players: makePlayers(
                offense: [(1, 0.30, 0.04), (2, 0.35, 0.36), (3, 0.65, 0.36), (4, 0.35, 0.19), (5, 0.65, 0.19)],
                defense: [(1, 0.34, 0.11), (2, 0.41, 0.31), (3, 0.59, 0.31), (4, 0.41, 0.17), (5, 0.59, 0.17)]
            ),
            ballPosition: CourtPoint(x: 0.33, y: 0.05),
            showDefense: true,
            strokes: [
                stroke(.screen, .orange, [(0.36, 0.20), (0.40, 0.28)]),
                stroke(.cut, .orange, [(0.35, 0.36), (0.20, 0.44)]),
                stroke(.screen, .yellow, [(0.64, 0.20), (0.58, 0.29)]),
                stroke(.cut, .yellow, [(0.65, 0.36), (0.52, 0.14)])
            ]
        )

        let frame2 = PlayFrame(
            title: "Rim Lob / Safety",
            players: makePlayers(
                offense: [(1, 0.30, 0.04), (2, 0.18, 0.44), (3, 0.52, 0.14), (4, 0.38, 0.24), (5, 0.64, 0.24)],
                defense: [(1, 0.35, 0.10), (2, 0.28, 0.39), (3, 0.58, 0.21), (4, 0.43, 0.21), (5, 0.61, 0.29)]
            ),
            ballPosition: CourtPoint(x: 0.33, y: 0.05),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.31, 0.06), (0.51, 0.14)])
            ]
        )

        return Play(
            title: "Box Lob (BLOB)",
            category: .blobSlob,
            courtType: .half,
            theme: .blueprint,
            notes: "5 screens 3's man toward the middle while 3 slips behind the defense to the weakside rim.",
            isFavorite: false,
            frames: [frame1, frame2]
        )
    }

    // MARK: - 4. 5-Out Motion

    private static func makeFiveOutMotionPlay() -> Play {
        let frame1 = PlayFrame(
            title: "Pass & Cut",
            players: makePlayers(
                offense: [(1, 0.50, 0.72), (2, 0.13, 0.45), (3, 0.87, 0.45), (4, 0.09, 0.16), (5, 0.91, 0.16)],
                defense: []
            ),
            ballPosition: CourtPoint(x: 0.54, y: 0.69),
            showDefense: false,
            strokes: [
                stroke(.pass, .cyan, [(0.48, 0.71), (0.16, 0.47)]),
                stroke(.cut, .orange, [(0.50, 0.70), (0.48, 0.26), (0.85, 0.17)]),
                stroke(.cut, .white, [(0.87, 0.43), (0.53, 0.70)])
            ]
        )

        let frame2 = PlayFrame(
            title: "Fill & Flow",
            players: makePlayers(
                offense: [(1, 0.88, 0.16), (2, 0.13, 0.45), (3, 0.50, 0.72), (4, 0.09, 0.16), (5, 0.87, 0.45)],
                defense: []
            ),
            ballPosition: CourtPoint(x: 0.17, y: 0.43),
            showDefense: false,
            strokes: [
                stroke(.pass, .cyan, [(0.16, 0.47), (0.47, 0.70)])
            ]
        )

        return Play(
            title: "5-Out Motion",
            category: .halfCourt,
            courtType: .half,
            theme: .tacticalDark,
            notes: "Pass, cut to the rim, fill out to the weakside corner. Everyone rotates up one spot.",
            isFavorite: false,
            frames: [frame1, frame2]
        )
    }

    // MARK: - 5. Shell Drill 4v4

    private static func makeShellDrillPlay() -> Play {
        let frame1 = PlayFrame(
            title: "Ball Top / Help",
            players: makePlayers(
                offense: [(1, 0.36, 0.68), (2, 0.64, 0.68), (3, 0.11, 0.34), (4, 0.89, 0.34)],
                defense: [(1, 0.39, 0.56), (2, 0.53, 0.55), (3, 0.23, 0.31), (4, 0.52, 0.27)]
            ),
            ballPosition: CourtPoint(x: 0.39, y: 0.65),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.38, 0.67), (0.62, 0.67)]),
                stroke(.cut, .red, [(0.53, 0.55), (0.62, 0.58)]),
                stroke(.cut, .red, [(0.52, 0.27), (0.72, 0.31)])
            ]
        )

        let frame2 = PlayFrame(
            title: "Jump to Ball",
            players: makePlayers(
                offense: [(1, 0.36, 0.68), (2, 0.64, 0.68), (3, 0.11, 0.34), (4, 0.89, 0.34)],
                defense: [(1, 0.46, 0.54), (2, 0.61, 0.56), (3, 0.47, 0.27), (4, 0.77, 0.31)]
            ),
            ballPosition: CourtPoint(x: 0.61, y: 0.65),
            showDefense: true,
            strokes: [
                stroke(.pass, .cyan, [(0.65, 0.66), (0.87, 0.36)]),
                stroke(.cut, .red, [(0.77, 0.31), (0.83, 0.33)])
            ]
        )

        return Play(
            title: "Shell Drill 4v4",
            category: .drill,
            courtType: .half,
            theme: .blueprint,
            notes: "Defensive positioning drill emphasizing ball-you-man triangle and weakside I-help.",
            isFavorite: false,
            frames: [frame1, frame2]
        )
    }
}
