import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Main interactive tactical canvas handling both player/ball dragging and smooth vector drawing.
struct InteractiveBoardView: View {
    @Bindable var viewModel: BoardViewModel

    @State private var liveStrokePoints: [CourtPoint] = []
    @State private var activeDragTarget: UUID?
    @State private var isDraggingBall: Bool = false

    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private var liveStroke: TacticalStroke? {
        guard viewModel.selectedTool != .move, liveStrokePoints.count >= 2 else { return nil }
        return TacticalStroke(
            tool: viewModel.selectedTool,
            color: viewModel.selectedColor,
            points: liveStrokePoints
        )
    }

    var body: some View {
        GeometryReader { outer in
            ZStack {
                courtSurface
                    .aspectRatio(viewModel.courtType.aspectRatio, contentMode: .fit)
                    .frame(maxWidth: outer.size.width, maxHeight: outer.size.height)
                    .shadow(color: .black.opacity(0.28), radius: 14, y: 6)
            }
            .frame(width: outer.size.width, height: outer.size.height)
        }
    }

    private var courtSurface: some View {
        GeometryReader { geo in
            let size = geo.size
            let tokenSize = tokenDiameter(for: size)
            let isMoveMode = viewModel.selectedTool == .move && !viewModel.isAnyAnimationRunning

            ZStack {
                BasketballCourtView(
                    courtType: viewModel.courtType,
                    theme: viewModel.courtTheme
                )

                TacticalStrokeRenderer(
                    strokes: viewModel.currentFrame.strokes,
                    inProgressStroke: liveStroke
                )
                .opacity(viewModel.isSimulatingStrokes ? 0.52 : 1.0)

                // Players
                ForEach(viewModel.displayedPlayers) { token in
                    PlayerTokenBadge(
                        token: token,
                        theme: viewModel.courtTheme,
                        diameter: tokenSize,
                        isActive: activeDragTarget == token.id
                    )
                    .position(token.position.cgPoint(in: size))
                    .allowsHitTesting(isMoveMode)
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.removePlayer(id: token.id)
                        } label: {
                            Label(
                                "Remove \(token.team == .offense ? "#\(token.number)" : "X\(token.number)") from Court",
                                systemImage: "person.badge.minus"
                            )
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .named("courtCanvas"))
                            .onChanged { value in
                                guard isMoveMode else { return }
                                if activeDragTarget != token.id {
                                    activeDragTarget = token.id
                                    viewModel.recordUndoSnapshot()
                                    haptic.impactOccurred()
                                }
                                viewModel.movePlayer(
                                    id: token.id,
                                    to: CourtPoint.from(value.location, in: size)
                                )
                            }
                            .onEnded { _ in
                                activeDragTarget = nil
                            }
                    )
                }

                // Basketball
                if viewModel.currentFrame.showBall {
                    BasketballTokenBadge(
                        diameter: tokenSize * 0.66,
                        isActive: isDraggingBall
                    )
                    .position(viewModel.displayedBallPosition.cgPoint(in: size))
                    .allowsHitTesting(isMoveMode)
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.toggleBall()
                        } label: {
                            Label("Hide Ball", systemImage: "eye.slash")
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .named("courtCanvas"))
                            .onChanged { value in
                                guard isMoveMode else { return }
                                if !isDraggingBall {
                                    isDraggingBall = true
                                    viewModel.recordUndoSnapshot()
                                    haptic.impactOccurred()
                                }
                                viewModel.moveBall(
                                    to: CourtPoint.from(value.location, in: size)
                                )
                            }
                            .onEnded { _ in
                                isDraggingBall = false
                            }
                    )
                }

                // Drawing overlay active when any drawing tool is selected
                if viewModel.selectedTool != .move && !viewModel.isAnyAnimationRunning {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 2, coordinateSpace: .named("courtCanvas"))
                                .onChanged { value in
                                    let nextPoint = CourtPoint.from(value.location, in: size)
                                    if let last = liveStrokePoints.last {
                                        let dx = nextPoint.x - last.x
                                        let dy = nextPoint.y - last.y
                                        if hypot(dx, dy) > 0.008 {
                                            liveStrokePoints.append(nextPoint)
                                        }
                                    } else {
                                        liveStrokePoints = [
                                            CourtPoint.from(value.startLocation, in: size),
                                            nextPoint
                                        ]
                                    }
                                }
                                .onEnded { _ in
                                    if liveStrokePoints.count >= 2 {
                                        viewModel.addStroke(
                                            TacticalStroke(
                                                tool: viewModel.selectedTool,
                                                color: viewModel.selectedColor,
                                                points: liveStrokePoints
                                            )
                                        )
                                    }
                                    liveStrokePoints.removeAll()
                                }
                        )
                }
            }
            .coordinateSpace(name: "courtCanvas")
        }
    }

    private func tokenDiameter(for size: CGSize) -> CGFloat {
        let base = min(size.width, size.height)
        return min(max(base * 0.092, 22), 42)
    }
}

// MARK: - Token Views

struct PlayerTokenBadge: View {
    let token: PlayerToken
    let theme: CourtTheme
    let diameter: CGFloat
    var isActive: Bool = false

    var body: some View {
        ZStack {
            if token.team == .offense {
                Circle()
                    .fill(theme.offenseTokenFill)
                    .overlay(
                        Circle()
                            .strokeBorder(.white, lineWidth: max(1.5, diameter * 0.08))
                    )
                Text("\(token.number)")
                    .font(.system(size: diameter * 0.48, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .fill(theme.defenseTokenFill)
                    .overlay(
                        Circle()
                            .strokeBorder(theme.defenseTokenBorder, lineWidth: max(1.5, diameter * 0.08))
                    )
                Text("X\(token.number)")
                    .font(.system(size: diameter * 0.40, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.defenseTokenBorder)
            }
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: .black.opacity(isActive ? 0.45 : 0.28), radius: isActive ? 7 : 3, y: isActive ? 4 : 2)
        .scaleEffect(isActive ? 1.16 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isActive)
    }
}

struct BasketballTokenBadge: View {
    let diameter: CGFloat
    var isActive: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.90, green: 0.36, blue: 0.06))
                .overlay(
                    Circle()
                        .strokeBorder(Color(red: 0.20, green: 0.10, blue: 0.04), lineWidth: max(1.2, diameter * 0.09))
                )
            Image(systemName: "basketball.fill")
                .font(.system(size: diameter * 0.85))
                .foregroundStyle(Color(red: 0.22, green: 0.09, blue: 0.02))
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: .black.opacity(0.32), radius: isActive ? 6 : 2, y: 2)
        .scaleEffect(isActive ? 1.2 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isActive)
    }
}

// MARK: - Non-Interactive Snapshot & High-Res PNG Export

struct BoardSnapshotView: View {
    let frame: PlayFrame
    let courtType: CourtType
    let theme: CourtTheme
    var isCompact: Bool = true

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let tokenSize = min(max(min(size.width, size.height) * 0.095, 11), 40)
            let visiblePlayers = frame.showDefense ? frame.players : frame.players.filter { $0.team == .offense }

            ZStack {
                BasketballCourtView(
                    courtType: courtType,
                    theme: theme,
                    isCompact: isCompact
                )

                TacticalStrokeRenderer(
                    strokes: frame.strokes,
                    isCompact: isCompact
                )

                ForEach(visiblePlayers) { token in
                    PlayerTokenBadge(
                        token: token,
                        theme: theme,
                        diameter: tokenSize
                    )
                    .position(token.position.cgPoint(in: size))
                }

                if frame.showBall {
                    BasketballTokenBadge(diameter: tokenSize * 0.65)
                        .position(frame.ballPosition.cgPoint(in: size))
                }
            }
        }
        .aspectRatio(courtType.aspectRatio, contentMode: .fit)
    }
}

struct BoardExportItem: Transferable {
    let title: String
    let frame: PlayFrame
    let courtType: CourtType
    let theme: CourtTheme

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            try await MainActor.run {
                guard let data = renderPNG(item: item) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                return data
            }
        }
        .suggestedFileName { item in
            let clean = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
            return clean.isEmpty ? "TimeoutBoard.png" : "\(clean).png"
        }
    }

    @MainActor
    private static func renderPNG(item: BoardExportItem) -> Data? {
        let width: CGFloat = 1200
        let height = width / item.courtType.aspectRatio

        let exportView = VStack(spacing: 16) {
            HStack {
                Text(item.title.isEmpty ? "Timeout Board" : item.title)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text(item.frame.title)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.976, green: 0.451, blue: 0.086))
            }
            BoardSnapshotView(
                frame: item.frame,
                courtType: item.courtType,
                theme: item.theme,
                isCompact: false
            )
            .frame(width: width, height: height)
        }
        .padding(32)
        .background(Color(red: 0.06, green: 0.08, blue: 0.11))

        let renderer = ImageRenderer(content: exportView)
        renderer.scale = 2.0
        return renderer.uiImage?.pngData()
    }
}
