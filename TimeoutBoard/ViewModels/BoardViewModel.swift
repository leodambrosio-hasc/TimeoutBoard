import Observation
import SwiftData
import SwiftUI

@Observable
@MainActor
final class BoardViewModel {
    private(set) var play: Play?

    var frames: [PlayFrame]
    var currentFrameIndex: Int = 0
    var courtType: CourtType
    var courtTheme: CourtTheme

    var selectedTool: DrawingTool = .move
    var selectedColor: StrokePalette = .orange

    private(set) var undoStack: [PlayFrame] = []
    private(set) var redoStack: [PlayFrame] = []
    private let maxUndoHistory = 40

    var isPlaying: Bool = false
    var playbackSpeed: Double = 1.0
    private var playbackTask: Task<Void, Never>?

    // Dynamic Stroke & Reactive Defense Simulation
    var isSimulatingStrokes: Bool = false
    var simulationProgress: Double = 0.0
    var defensiveCoverage: DefensiveCoverage = .manHelp
    private(set) var simulatedPlayers: [PlayerToken]? = nil
    private(set) var simulatedBall: CourtPoint? = nil
    private var simulationTask: Task<Void, Never>?

    /// Initializes in Quick Timeout mode (in-memory) or bound to an existing SwiftData `Play`.
    init(play: Play? = nil, defaultFormation: FormationPreset = .fiveOut) {
        self.play = play
        if let play {
            self.courtType = play.courtType
            self.courtTheme = play.theme
            self.frames = play.frames.map { frame in
                if frame.showDefense {
                    return frame
                }
                var normalized = frame
                normalized.players.removeAll { $0.team == .defense }
                return normalized
            }
        } else {
            self.courtType = .half
            self.courtTheme = .tacticalDark
            self.frames = [
                defaultFormation.buildFrame(courtType: .half, showDefense: true, title: "Timeout")
            ]
        }
    }

    // MARK: - Current Frame Accessors

    var safeFrameIndex: Int {
        guard !frames.isEmpty else { return 0 }
        return min(max(currentFrameIndex, 0), frames.count - 1)
    }

    var currentFrame: PlayFrame {
        get {
            guard !frames.isEmpty else {
                return FormationPreset.fiveOut.buildFrame(courtType: courtType, showDefense: true)
            }
            return frames[safeFrameIndex]
        }
        set {
            guard !frames.isEmpty else { return }
            frames[safeFrameIndex] = newValue
            persistIfBound()
        }
    }

    var visiblePlayers: [PlayerToken] {
        currentFrame.players
    }

    var displayedPlayers: [PlayerToken] {
        simulatedPlayers ?? visiblePlayers
    }

    var displayedBallPosition: CourtPoint {
        simulatedBall ?? currentFrame.ballPosition
    }

    var isAnyAnimationRunning: Bool {
        isPlaying || isSimulatingStrokes
    }

    var hasAnimatableStrokes: Bool {
        currentFrame.strokes.contains {
            $0.tool == .cut || $0.tool == .pass || $0.tool == .dribble || $0.tool == .screen
        }
    }

    var offenseCount: Int {
        currentFrame.players.filter { $0.team == .offense }.count
    }

    var defenseCount: Int {
        currentFrame.players.filter { $0.team == .defense }.count
    }

    var matchupLabel: String {
        "\(offenseCount)v\(defenseCount)"
    }

    func isPlayerOnCourt(team: PlayerTeam, number: Int) -> Bool {
        currentFrame.players.contains { $0.team == team && $0.number == number }
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    // MARK: - Undo / Redo

    func recordUndoSnapshot() {
        undoStack.append(currentFrame)
        if undoStack.count > maxUndoHistory {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        stopPlayback()
        redoStack.append(currentFrame)
        currentFrame = previous
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        stopPlayback()
        undoStack.append(currentFrame)
        currentFrame = next
    }

    // MARK: - Canvas Mutations

    func movePlayer(id: UUID, to point: CourtPoint) {
        var frame = currentFrame
        guard let index = frame.players.firstIndex(where: { $0.id == id }) else { return }
        frame.players[index].position = point.clamped()
        currentFrame = frame
    }

    func moveBall(to point: CourtPoint) {
        var frame = currentFrame
        frame.ballPosition = point.clamped()
        currentFrame = frame
    }

    func addStroke(_ stroke: TacticalStroke) {
        guard stroke.points.count >= 2 else { return }
        recordUndoSnapshot()
        var frame = currentFrame
        frame.strokes.append(stroke)
        currentFrame = frame
    }

    func clearStrokes() {
        guard !currentFrame.strokes.isEmpty else { return }
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame
        frame.strokes.removeAll()
        currentFrame = frame
    }

    func togglePlayer(team: PlayerTeam, number: Int) {
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame

        if frame.players.contains(where: { $0.team == team && $0.number == number }) {
            frame.players.removeAll { $0.team == team && $0.number == number }
        } else {
            var pos = FormationPreset.defaultPosition(for: team, number: number, courtType: courtType)
            if frame.players.contains(where: { hypot($0.position.x - pos.x, $0.position.y - pos.y) < 0.06 }) {
                pos = CourtPoint(x: pos.x + 0.05, y: pos.y + 0.05).clamped()
            }
            frame.players.append(PlayerToken(number: number, team: team, position: pos))
        }

        frame.showDefense = frame.players.contains { $0.team == .defense }
        currentFrame = frame
    }

    func removePlayer(id: UUID) {
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame
        frame.players.removeAll { $0.id == id }
        frame.showDefense = frame.players.contains { $0.team == .defense }
        currentFrame = frame
    }

    func toggleBall() {
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame
        frame.showBall.toggle()
        currentFrame = frame
    }

    func clearAllPlayers() {
        guard !currentFrame.players.isEmpty else { return }
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame
        frame.players.removeAll()
        frame.showDefense = false
        currentFrame = frame
    }

    func applyQuickMatchup(offense: Int, defense: Int) {
        stopPlayback()
        recordUndoSnapshot()
        var frame = currentFrame
        var updated: [PlayerToken] = []

        for num in 1...5 where num <= offense {
            if let existing = frame.players.first(where: { $0.team == .offense && $0.number == num }) {
                updated.append(existing)
            } else {
                let pos = FormationPreset.defaultPosition(for: .offense, number: num, courtType: courtType)
                updated.append(PlayerToken(number: num, team: .offense, position: pos))
            }
        }

        for num in 1...5 where num <= defense {
            if let existing = frame.players.first(where: { $0.team == .defense && $0.number == num }) {
                updated.append(existing)
            } else {
                let pos = FormationPreset.defaultPosition(for: .defense, number: num, courtType: courtType)
                updated.append(PlayerToken(number: num, team: .defense, position: pos))
            }
        }

        frame.players = updated
        frame.showDefense = defense > 0
        currentFrame = frame
    }

    func toggleDefense() {
        recordUndoSnapshot()
        var frame = currentFrame
        let hasDefense = frame.players.contains { $0.team == .defense }
        if hasDefense {
            frame.players.removeAll { $0.team == .defense }
            frame.showDefense = false
        } else {
            let defaults = FormationPreset.fiveOut.buildFrame(courtType: courtType, showDefense: true)
                .players.filter { $0.team == .defense }
            frame.players.append(contentsOf: defaults)
            frame.showDefense = true
        }
        currentFrame = frame
    }

    func applyFormation(_ preset: FormationPreset) {
        stopPlayback()
        recordUndoSnapshot()
        let existingTitle = currentFrame.title
        let includeDefense: Bool
        if preset == .empty {
            includeDefense = false
        } else if currentFrame.players.isEmpty {
            includeDefense = true
        } else {
            includeDefense = defenseCount > 0
        }
        currentFrame = preset.buildFrame(courtType: courtType, showDefense: includeDefense, title: existingTitle)
    }

    func setCourtType(_ newType: CourtType) {
        guard newType != courtType else { return }
        stopPlayback()
        recordUndoSnapshot()
        let oldType = courtType
        courtType = newType

        // Scale coordinates smoothly between Half and Full court so coaches never lose work
        for idx in frames.indices {
            frames[idx].players = frames[idx].players.map { token in
                var updated = token
                updated.position = convertPoint(token.position, from: oldType, to: newType)
                return updated
            }
            frames[idx].ballPosition = convertPoint(frames[idx].ballPosition, from: oldType, to: newType)
            frames[idx].strokes = frames[idx].strokes.map { stroke in
                TacticalStroke(
                    id: stroke.id,
                    tool: stroke.tool,
                    color: stroke.color,
                    points: stroke.points.map { convertPoint($0, from: oldType, to: newType) }
                )
            }
        }
        persistIfBound()
    }

    func setCourtTheme(_ theme: CourtTheme) {
        courtTheme = theme
        persistIfBound()
    }

    private func convertPoint(_ point: CourtPoint, from oldType: CourtType, to newType: CourtType) -> CourtPoint {
        switch (oldType, newType) {
        case (.half, .full):
            return CourtPoint(x: point.x, y: point.y * 0.48).clamped()
        case (.full, .half):
            let scaledY = min(max(point.y / 0.48, 0.03), 0.96)
            return CourtPoint(x: point.x, y: scaledY).clamped()
        default:
            return point
        }
    }

    // MARK: - Multi-Frame Timeline

    func selectFrame(at index: Int) {
        guard frames.indices.contains(index), index != currentFrameIndex else { return }
        stopPlayback()
        undoStack.removeAll()
        redoStack.removeAll()
        withAnimation(.easeInOut(duration: 0.35)) {
            currentFrameIndex = index
        }
    }

    func addNextStep() {
        stopPlayback()
        let nextIndex = frames.count + 1
        let newFrame = currentFrame.nextStep(title: "Step \(nextIndex)")
        frames.insert(newFrame, at: safeFrameIndex + 1)
        undoStack.removeAll()
        redoStack.removeAll()
        withAnimation(.easeInOut(duration: 0.25)) {
            currentFrameIndex = safeFrameIndex + 1
        }
        persistIfBound()
    }

    func duplicateCurrentFrame() {
        stopPlayback()
        let copy = currentFrame.duplicated(title: "Step \(frames.count + 1)")
        frames.insert(copy, at: safeFrameIndex + 1)
        undoStack.removeAll()
        redoStack.removeAll()
        currentFrameIndex = safeFrameIndex + 1
        persistIfBound()
    }

    func deleteFrame(at index: Int) {
        guard frames.count > 1, frames.indices.contains(index) else { return }
        stopPlayback()
        frames.remove(at: index)
        if currentFrameIndex >= frames.count {
            currentFrameIndex = frames.count - 1
        }
        undoStack.removeAll()
        redoStack.removeAll()
        persistIfBound()
    }

    // MARK: - Smooth Play Animation

    func togglePlayback() {
        if isPlaying {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    func cyclePlaybackSpeed() {
        switch playbackSpeed {
        case 0.5: playbackSpeed = 1.0
        case 1.0: playbackSpeed = 1.5
        default: playbackSpeed = 0.5
        }
    }

    func startPlayback() {
        guard frames.count > 1 else { return }
        stopPlayback()
        isPlaying = true
        currentFrameIndex = 0

        playbackTask = Task { @MainActor in
            while isPlaying && !Task.isCancelled {
                let stepDuration = 1.35 / playbackSpeed
                try? await Task.sleep(for: .seconds(stepDuration * 0.55))
                guard isPlaying, !Task.isCancelled else { break }

                if currentFrameIndex < frames.count - 1 {
                    withAnimation(.easeInOut(duration: stepDuration * 0.85)) {
                        currentFrameIndex += 1
                    }
                    try? await Task.sleep(for: .seconds(stepDuration * 0.9))
                } else {
                    try? await Task.sleep(for: .seconds(0.8))
                    guard isPlaying, !Task.isCancelled else { break }
                    withAnimation(.easeInOut(duration: 0.45)) {
                        currentFrameIndex = 0
                    }
                    try? await Task.sleep(for: .seconds(0.5))
                }
            }
        }
    }

    func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        isPlaying = false
        stopStrokeSimulation()
    }

    // MARK: - Dynamic Tactical Simulation (Strokes + Reactive Defense)

    private struct BoundMotion {
        let playerID: UUID
        let tool: DrawingTool
        let points: [CourtPoint]
        let startT: Double
        let endT: Double
    }

    private struct BoundPass {
        let points: [CourtPoint]
        let startT: Double
        let endT: Double
    }

    @discardableResult
    func toggleStrokeSimulation() -> Bool {
        if isSimulatingStrokes {
            stopStrokeSimulation()
            return true
        }
        guard hasAnimatableStrokes else { return false }
        startStrokeSimulation()
        return true
    }

    func setDefensiveCoverage(_ coverage: DefensiveCoverage) {
        guard coverage != defensiveCoverage else { return }
        defensiveCoverage = coverage
        if isSimulatingStrokes {
            startStrokeSimulation()
        }
    }

    func stopStrokeSimulation() {
        simulationTask?.cancel()
        simulationTask = nil
        isSimulatingStrokes = false
        simulationProgress = 0.0
        simulatedPlayers = nil
        simulatedBall = nil
    }

    func startStrokeSimulation() {
        guard hasAnimatableStrokes else { return }
        stopPlayback()

        let baseFrame = currentFrame
        let basePlayers = baseFrame.players
        let baseBall = baseFrame.ballPosition
        let court = courtType

        // 1. Bind Cut / Dribble / Screen strokes to nearest matching players
        let movementStrokes = baseFrame.strokes.filter {
            ($0.tool == .cut || $0.tool == .dribble || $0.tool == .screen) && $0.points.count >= 2
        }
        let passStrokes = baseFrame.strokes.filter {
            $0.tool == .pass && $0.points.count >= 2
        }

        var assignedPlayerIDs = Set<UUID>()
        var motions: [BoundMotion] = []

        func timeWindow(for tool: DrawingTool) -> (Double, Double) {
            switch tool {
            case .screen: return (0.00, 0.48)
            case .dribble: return (0.04, 0.84)
            case .cut: return (0.10, 0.92)
            default: return (0.08, 0.88)
            }
        }

        // First pass: bind each stroke to closest unassigned player near stroke start
        var unboundStrokes: [TacticalStroke] = []
        for stroke in movementStrokes {
            guard let startPt = stroke.points.first else { continue }
            var bestID: UUID?
            var bestScore = Double.greatestFiniteMagnitude

            for player in basePlayers where !assignedPlayerIDs.contains(player.id) {
                let d = hypot(player.position.x - startPt.x, player.position.y - startPt.y)
                // Slightly prefer offensive players unless a defender is right on the start point
                let penalty = (player.team == .defense) ? 0.05 : 0.0
                if d <= 0.28 && (d + penalty) < bestScore {
                    bestScore = d + penalty
                    bestID = player.id
                }
            }

            if let matchedID = bestID {
                assignedPlayerIDs.insert(matchedID)
                let (sT, eT) = timeWindow(for: stroke.tool)
                motions.append(BoundMotion(
                    playerID: matchedID,
                    tool: stroke.tool,
                    points: stroke.points,
                    startT: sT,
                    endT: eT
                ))
            } else {
                unboundStrokes.append(stroke)
            }
        }

        // Second pass: chain secondary actions drawn from an already-assigned player's endpoint
        for stroke in unboundStrokes {
            guard let startPt = stroke.points.first else { continue }
            var chainedMotion: BoundMotion?
            var bestDist = Double.greatestFiniteMagnitude
            for existing in motions {
                guard let prevEnd = existing.points.last else { continue }
                let d = hypot(prevEnd.x - startPt.x, prevEnd.y - startPt.y)
                if d <= 0.22 && d < bestDist {
                    bestDist = d
                    chainedMotion = existing
                }
            }
            if let prev = chainedMotion {
                let startT = min(prev.endT + 0.02, 0.82)
                let endT = min(startT + 0.42, 0.98)
                motions.append(BoundMotion(
                    playerID: prev.playerID,
                    tool: stroke.tool,
                    points: stroke.points,
                    startT: startT,
                    endT: endT
                ))
            }
        }

        // 2. Schedule Pass strokes sequentially
        var passes: [BoundPass] = []
        if !passStrokes.isEmpty {
            let count = Double(passStrokes.count)
            let span = 0.72 / count
            for (idx, pass) in passStrokes.enumerated() {
                let sT = 0.08 + Double(idx) * span
                let eT = min(sT + min(0.28, span * 0.85), 0.94)
                passes.append(BoundPass(points: pass.points, startT: sT, endT: eT))
            }
        }

        // Determine initial ball-carrier (nearest player to initial ball if within 0.16)
        let initialCarrierID: UUID? = basePlayers
            .filter { $0.team == .offense }
            .min {
                hypot($0.position.x - baseBall.x, $0.position.y - baseBall.y) <
                    hypot($1.position.x - baseBall.x, $1.position.y - baseBall.y)
            }
            .flatMap { candidate in
                hypot(candidate.position.x - baseBall.x, candidate.position.y - baseBall.y) < 0.16 ? candidate.id : nil
            }

        // 3. Initial Defense -> Offense matchups
        let offensePlayers = basePlayers.filter { $0.team == .offense }
        var initialMatchups: [UUID: UUID] = [:]
        var usedOffense = Set<UUID>()
        for def in basePlayers where def.team == .defense {
            if let sameNum = offensePlayers.first(where: { $0.number == def.number && !usedOffense.contains($0.id) }) {
                initialMatchups[def.id] = sameNum.id
                usedOffense.insert(sameNum.id)
            } else if let nearest = offensePlayers
                .filter({ !usedOffense.contains($0.id) })
                .min(by: {
                    hypot($0.position.x - def.position.x, $0.position.y - def.position.y) <
                        hypot($1.position.x - def.position.x, $1.position.y - def.position.y)
                }) {
                initialMatchups[def.id] = nearest.id
                usedOffense.insert(nearest.id)
            } else if let fallback = offensePlayers.min(by: {
                hypot($0.position.x - def.position.x, $0.position.y - def.position.y) <
                    hypot($1.position.x - def.position.x, $1.position.y - def.position.y)
            }) {
                initialMatchups[def.id] = fallback.id
            }
        }

        let scriptedPlayerIDs = Set(motions.map(\.playerID))
        let hoop = CourtPoint(x: 0.50, y: court == .half ? 0.112 : 0.055)
        let helpY: Double = court == .half ? 0.28 : 0.14

        isSimulatingStrokes = true
        simulationProgress = 0.0
        simulatedPlayers = basePlayers
        simulatedBall = baseBall

        simulationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let fps = 60.0
            let dt = 1.0 / fps
            let totalDuration = 2.8 / self.playbackSpeed

            while self.isSimulatingStrokes && !Task.isCancelled {
                var livePlayers = basePlayers
                var liveBall = baseBall
                var matchups = initialMatchups
                var switchedScreeners = Set<UUID>()
                var elapsed = 0.0

                self.simulatedPlayers = livePlayers
                self.simulatedBall = liveBall
                self.simulationProgress = 0.0

                // Brief start pause so coach sees starting alignment
                try? await Task.sleep(for: .seconds(0.32))
                guard self.isSimulatingStrokes && !Task.isCancelled else { break }

                while elapsed <= totalDuration && self.isSimulatingStrokes && !Task.isCancelled {
                    let t = min(elapsed / totalDuration, 1.0)
                    self.simulationProgress = t

                    // A. Update scripted players along their drawn tactical paths
                    var posByID: [UUID: CourtPoint] = Dictionary(
                        uniqueKeysWithValues: livePlayers.map { ($0.id, $0.position) }
                    )

                    for player in basePlayers where scriptedPlayerIDs.contains(player.id) {
                        let playerMotions = motions
                            .filter { $0.playerID == player.id }
                            .sorted { $0.startT < $1.startT }
                        var computedPos = player.position
                        for motion in playerMotions where t >= motion.startT {
                            let localT = min(max((t - motion.startT) / max(motion.endT - motion.startT, 0.01), 0), 1)
                            let eased = Self.easeInOutCubic(localT)
                            computedPos = Self.samplePolyline(motion.points, at: eased).clamped()
                        }
                        posByID[player.id] = computedPos
                    }

                    // B. Update Ball position (in-flight pass > active dribbler > pass receiver/initial carrier)
                    if let activePass = passes.first(where: { t >= $0.startT && t <= $0.endT }) {
                        let pT = min(max((t - activePass.startT) / max(activePass.endT - activePass.startT, 0.01), 0), 1)
                        let eased = Self.easeInOutCubic(pT)
                        liveBall = Self.samplePolyline(activePass.points, at: eased).clamped()
                    } else if let activeDribble = motions.first(where: {
                        $0.tool == .dribble && t >= $0.startT && t <= $0.endT
                    }), let dribblerPos = posByID[activeDribble.playerID] {
                        liveBall = CourtPoint(x: dribblerPos.x + 0.025, y: dribblerPos.y - 0.025).clamped()
                    } else if let completedPass = passes.last(where: { t > $0.endT }),
                              let passEnd = completedPass.points.last {
                        if let receiver = livePlayers
                            .filter({ $0.team == .offense })
                            .min(by: {
                                let pA = posByID[$0.id] ?? $0.position
                                let pB = posByID[$1.id] ?? $1.position
                                return hypot(pA.x - passEnd.x, pA.y - passEnd.y) <
                                    hypot(pB.x - passEnd.x, pB.y - passEnd.y)
                            }),
                           let receiverPos = posByID[receiver.id],
                           hypot(receiverPos.x - passEnd.x, receiverPos.y - passEnd.y) < 0.20 {
                            liveBall = CourtPoint(x: receiverPos.x + 0.028, y: receiverPos.y - 0.022).clamped()
                        } else {
                            liveBall = passEnd.clamped()
                        }
                    } else if let nextPass = passes.first, let passStart = nextPass.points.first {
                        if let passer = livePlayers
                            .filter({ $0.team == .offense })
                            .min(by: {
                                let pA = posByID[$0.id] ?? $0.position
                                let pB = posByID[$1.id] ?? $1.position
                                return hypot(pA.x - passStart.x, pA.y - passStart.y) <
                                    hypot(pB.x - passStart.x, pB.y - passStart.y)
                            }),
                           let passerPos = posByID[passer.id],
                           hypot(passerPos.x - passStart.x, passerPos.y - passStart.y) < 0.20 {
                            liveBall = CourtPoint(x: passerPos.x + 0.028, y: passerPos.y - 0.022).clamped()
                        } else {
                            liveBall = baseBall
                        }
                    } else if let carrierID = initialCarrierID, let carrierPos = posByID[carrierID] {
                        liveBall = CourtPoint(x: carrierPos.x + 0.028, y: carrierPos.y - 0.022).clamped()
                    }

                    // C. Reactive Basketball Defense Engine (Help / Switch / Drop)
                    let activeScreens = motions.filter {
                        $0.tool == .screen && t >= max($0.endT - 0.22, 0.14) && t <= 0.88
                    }
                    let coverage = self.defensiveCoverage

                    var screenerDefReactions: [UUID: (target: CourtPoint, speed: Double)] = [:]
                    var screenedDefenderIDs = Set<UUID>()

                    for screen in activeScreens {
                        guard let screenerPos = posByID[screen.playerID] else { continue }
                        let screenerDefID = matchups.first(where: { $0.value == screen.playerID })?.key

                        // Find offensive user being freed near the screen
                        let screenedUser = offensePlayers
                            .filter { $0.id != screen.playerID }
                            .min {
                                let pA = posByID[$0.id] ?? $0.position
                                let pB = posByID[$1.id] ?? $1.position
                                return hypot(pA.x - screenerPos.x, pA.y - screenerPos.y) <
                                    hypot(pB.x - screenerPos.x, pB.y - screenerPos.y)
                            }

                        if let user = screenedUser,
                           let userPos = posByID[user.id],
                           hypot(userPos.x - screenerPos.x, userPos.y - screenerPos.y) < 0.26,
                           let userDefID = matchups.first(where: { $0.value == user.id })?.key {
                            screenedDefenderIDs.insert(userDefID)

                            switch coverage {
                            case .switchAll:
                                if let sDefID = screenerDefID,
                                   !switchedScreeners.contains(screen.playerID),
                                   let userDefPos = posByID[userDefID],
                                   hypot(screenerPos.x - userDefPos.x, screenerPos.y - userDefPos.y) < 0.17 {
                                    matchups[sDefID] = user.id
                                    matchups[userDefID] = screen.playerID
                                    switchedScreeners.insert(screen.playerID)
                                }
                            case .drop:
                                if let sDefID = screenerDefID {
                                    let dropTarget = CourtPoint(
                                        x: screenerPos.x + (hoop.x - screenerPos.x) * 0.45,
                                        y: screenerPos.y + (hoop.y - screenerPos.y) * 0.48
                                    ).clamped()
                                    screenerDefReactions[sDefID] = (dropTarget, 0.15)
                                }
                            case .manHelp:
                                if let sDefID = screenerDefID, t < 0.70 {
                                    let hedgeTarget = CourtPoint(
                                        x: screenerPos.x + (userPos.x - screenerPos.x) * 0.42,
                                        y: max(screenerPos.y - 0.04, hoop.y + 0.06)
                                    ).clamped()
                                    screenerDefReactions[sDefID] = (hedgeTarget, 0.16)
                                }
                            }
                        }
                    }

                    // Move every unscripted defender smoothly toward their tactical read position
                    for def in livePlayers where def.team == .defense && !scriptedPlayerIDs.contains(def.id) {
                        let currentPos = posByID[def.id] ?? def.position
                        let target: CourtPoint
                        let responsiveness: Double

                        if let special = screenerDefReactions[def.id] {
                            target = special.target
                            responsiveness = special.speed
                        } else if let manID = matchups[def.id], let manPos = posByID[manID] {
                            let dxHoop = hoop.x - manPos.x
                            let dyHoop = hoop.y - manPos.y
                            let distHoop = max(hypot(dxHoop, dyHoop), 0.001)
                            let ux = dxHoop / distHoop
                            let uy = dyHoop / distHoop

                            let distToBall = hypot(manPos.x - liveBall.x, manPos.y - liveBall.y)
                            let sameSideAsBall = (manPos.x - 0.50) * (liveBall.x - 0.50) >= -0.02 || abs(manPos.x - 0.50) < 0.08

                            if distToBall < 0.15 {
                                // On-ball containment: ball-you-man
                                target = CourtPoint(x: manPos.x + ux * 0.088, y: manPos.y + uy * 0.088).clamped()
                                responsiveness = screenedDefenderIDs.contains(def.id) ? 0.085 : 0.18
                            } else if sameSideAsBall || coverage == .switchAll {
                                // One-pass-away gap / deny shading toward ball & hoop
                                let ballVecX = liveBall.x - manPos.x
                                let ballVecY = liveBall.y - manPos.y
                                let bDist = max(hypot(ballVecX, ballVecY), 0.001)
                                target = CourtPoint(
                                    x: manPos.x + ux * 0.082 + (ballVecX / bDist) * 0.028,
                                    y: manPos.y + uy * 0.082 + (ballVecY / bDist) * 0.028
                                ).clamped()
                                responsiveness = screenedDefenderIDs.contains(def.id) ? 0.085 : 0.15
                            } else {
                                // Weak-side I-help sag toward midline paint
                                let helpSpot = CourtPoint(x: 0.50, y: min(max(manPos.y, hoop.y + 0.09), helpY))
                                let sagFactor = (coverage == .drop) ? 0.48 : 0.38
                                target = CourtPoint(
                                    x: manPos.x + (helpSpot.x - manPos.x) * sagFactor,
                                    y: manPos.y + (helpSpot.y - manPos.y) * sagFactor
                                ).clamped()
                                responsiveness = 0.13
                            }
                        } else {
                            target = currentPos
                            responsiveness = 0.12
                        }

                        var nextPos = CourtPoint(
                            x: currentPos.x + (target.x - currentPos.x) * responsiveness,
                            y: currentPos.y + (target.y - currentPos.y) * responsiveness
                        ).clamped()

                        // Soft separation from offensive screeners/players so defenders navigate around bodies
                        for off in offensePlayers {
                            let oPos = posByID[off.id] ?? off.position
                            let sdx = nextPos.x - oPos.x
                            let sdy = nextPos.y - oPos.y
                            let sdist = hypot(sdx, sdy)
                            if sdist > 0.001 && sdist < 0.068 {
                                let push = (0.068 - sdist) * 0.55
                                nextPos = CourtPoint(
                                    x: nextPos.x + (sdx / sdist) * push,
                                    y: nextPos.y + (sdy / sdist) * push
                                ).clamped()
                            }
                        }

                        posByID[def.id] = nextPos
                    }

                    // Commit updated live positions
                    for i in livePlayers.indices {
                        if let updated = posByID[livePlayers[i].id] {
                            livePlayers[i].position = updated
                        }
                    }

                    self.simulatedPlayers = livePlayers
                    self.simulatedBall = liveBall

                    try? await Task.sleep(for: .seconds(dt))
                    elapsed += dt
                }

                // Hold final positions briefly so coach can explain the read, then loop cleanly
                guard self.isSimulatingStrokes && !Task.isCancelled else { break }
                self.simulationProgress = 1.0
                try? await Task.sleep(for: .seconds(1.0))
            }
        }
    }

    private static func easeInOutCubic(_ t: Double) -> Double {
        t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
    }

    private static func samplePolyline(_ points: [CourtPoint], at progress: Double) -> CourtPoint {
        guard points.count >= 2 else { return points.first ?? CourtPoint(x: 0.5, y: 0.5) }
        let clampedT = min(max(progress, 0), 1)

        var lengths: [Double] = []
        lengths.reserveCapacity(points.count - 1)
        var totalLength = 0.0

        for i in 1..<points.count {
            let seg = hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
            lengths.append(seg)
            totalLength += seg
        }
        guard totalLength > 0.0001 else { return points[0] }

        let targetDist = clampedT * totalLength
        var walked = 0.0
        for i in 0..<lengths.count {
            let seg = lengths[i]
            if walked + seg >= targetDist {
                let segT = seg > 0.0001 ? (targetDist - walked) / seg : 0
                let a = points[i]
                let b = points[i + 1]
                return CourtPoint(
                    x: a.x + (b.x - a.x) * segT,
                    y: a.y + (b.y - a.y) * segT
                )
            }
            walked += seg
        }
        return points[points.count - 1]
    }

    // MARK: - Persistence

    func persistIfBound() {
        guard let play else { return }
        play.courtType = courtType
        play.theme = courtTheme
        play.frames = frames
    }

    @discardableResult
    func saveQuickBoardAsPlay(title: String, category: PlayCategory, notes: String, in context: ModelContext) -> Play {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = trimmed.isEmpty ? "Quick Timeout Play" : trimmed
        let newPlay = Play(
            title: finalTitle,
            category: category,
            courtType: courtType,
            theme: courtTheme,
            notes: notes,
            isFavorite: false,
            frames: frames
        )
        context.insert(newPlay)
        try? context.save()
        return newPlay
    }
}
