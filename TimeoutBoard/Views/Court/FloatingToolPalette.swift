import SwiftUI
import UIKit

/// Apple Freeform-inspired floating bottom pill for effortless thumb-reach switching between tools.
struct FloatingToolPalette: View {
    @Bindable var viewModel: BoardViewModel
    var isSidebar: Bool = false

    var body: some View {
        Group {
            if isSidebar {
                sidebarLayout
            } else {
                VStack(spacing: 8) {
                    if viewModel.selectedTool != .move {
                        colorRow
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    HStack(spacing: 6) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(DrawingTool.allCases) { tool in
                                    toolButton(tool)
                                }
                            }
                        }

                        Divider()
                            .frame(height: 24)

                        actionButtonsRow
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(.white.opacity(0.14), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.24), radius: 12, y: 5)
                }
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: viewModel.selectedTool)
    }

    private var sidebarLayout: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(DrawingTool.allCases) { tool in
                    toolButton(tool, expanded: true)
                }
            }

            if viewModel.selectedTool != .move {
                HStack(spacing: 8) {
                    ForEach(StrokePalette.allCases) { swatch in
                        Button {
                            viewModel.selectedColor = swatch
                        } label: {
                            Circle()
                                .fill(swatch.color)
                                .frame(width: 20, height: 20)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            .white,
                                            lineWidth: viewModel.selectedColor == swatch ? 2.5 : 0.7
                                        )
                                )
                                .scaleEffect(viewModel.selectedColor == swatch ? 1.15 : 1.0)
                        }
                        .accessibilityLabel(swatch.title)
                    }
                }
                .padding(.vertical, 2)
            }

            Divider()

            HStack {
                Spacer()
                actionButtonsRow
                Spacer()
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private var actionButtonsRow: some View {
        HStack(spacing: isSidebar ? 12 : 2) {
            Button {
                viewModel.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
            }
            .disabled(!viewModel.canUndo || viewModel.isAnyAnimationRunning)
            .accessibilityLabel("Undo")

            Button {
                viewModel.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
            }
            .disabled(!viewModel.canRedo || viewModel.isAnyAnimationRunning)
            .accessibilityLabel("Redo")

            Button(role: .destructive) {
                viewModel.clearStrokes()
            } label: {
                Image(systemName: "eraser.line.dashed")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
            }
            .disabled(viewModel.currentFrame.strokes.isEmpty || viewModel.isAnyAnimationRunning)
            .accessibilityLabel("Clear Drawings")
        }
    }

    private var colorRow: some View {
        HStack(spacing: 10) {
            ForEach(StrokePalette.allCases) { swatch in
                Button {
                    viewModel.selectedColor = swatch
                } label: {
                    Circle()
                        .fill(swatch.color)
                        .frame(width: 22, height: 22)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    .white,
                                    lineWidth: viewModel.selectedColor == swatch ? 2.5 : 0.7
                                )
                        )
                        .scaleEffect(viewModel.selectedColor == swatch ? 1.15 : 1.0)
                }
                .accessibilityLabel(swatch.title)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func toolButton(_ tool: DrawingTool, expanded: Bool = false) -> some View {
        let isSelected = viewModel.selectedTool == tool

        return Button {
            viewModel.selectedTool = tool
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tool.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                Text(tool.title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .frame(maxWidth: expanded ? .infinity : nil)
            .padding(.horizontal, expanded ? 4 : 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: expanded ? 12 : 999, style: .continuous)
                    .fill(isSelected ? Color.accentColor : (expanded ? Color(.tertiarySystemGroupedBackground) : Color.clear))
            )
        }
        .buttonStyle(.plain)
    }
}

/// Interactive roster bench allowing coaches to add or remove any individual offensive/defensive player or the ball.
struct PlayerBenchBar: View {
    @Bindable var viewModel: BoardViewModel
    var isCompact: Bool = false

    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private var circleSize: CGFloat { isCompact ? 26 : 32 }
    private var rowSpacing: CGFloat { isCompact ? 4 : 6 }

    var body: some View {
        VStack(spacing: isCompact ? 6 : 8) {
            // Offense row (1...5) + Ball toggle
            HStack(spacing: rowSpacing) {
                Text("OFF")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: isCompact ? 24 : 28, alignment: .leading)

                ForEach(1...5, id: \.self) { number in
                    playerToggleButton(team: .offense, number: number)
                }

                Spacer(minLength: 2)

                Button {
                    haptic.impactOccurred()
                    viewModel.toggleBall()
                } label: {
                    Image(systemName: "basketball.fill")
                        .font(.system(size: isCompact ? 12 : 14, weight: .bold))
                        .foregroundStyle(
                            viewModel.currentFrame.showBall
                                ? Color(red: 0.22, green: 0.09, blue: 0.02)
                                : .secondary
                        )
                        .frame(width: circleSize, height: circleSize)
                        .background(
                            Circle().fill(
                                viewModel.currentFrame.showBall
                                    ? Color(red: 0.90, green: 0.36, blue: 0.06)
                                    : Color.clear
                            )
                        )
                        .overlay(
                            Circle().strokeBorder(
                                viewModel.currentFrame.showBall
                                    ? Color(red: 0.20, green: 0.10, blue: 0.04)
                                    : Color.secondary.opacity(0.45),
                                style: viewModel.currentFrame.showBall
                                    ? StrokeStyle(lineWidth: 1.5)
                                    : StrokeStyle(lineWidth: 1.2, dash: [3, 3])
                            )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.currentFrame.showBall ? "Hide Ball" : "Show Ball")
            }

            // Defense row (X1...X5) + Clear all players
            HStack(spacing: rowSpacing) {
                Text("DEF")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(viewModel.courtTheme.defenseTokenBorder)
                    .frame(width: isCompact ? 24 : 28, alignment: .leading)

                ForEach(1...5, id: \.self) { number in
                    playerToggleButton(team: .defense, number: number)
                }

                Spacer(minLength: 2)

                Button {
                    haptic.impactOccurred()
                    viewModel.clearAllPlayers()
                } label: {
                    Image(systemName: "person.2.slash")
                        .font(.system(size: isCompact ? 11 : 13, weight: .semibold))
                        .foregroundStyle(viewModel.visiblePlayers.isEmpty ? Color.secondary.opacity(0.4) : Color.red)
                        .frame(width: circleSize, height: circleSize)
                        .background(Color(.tertiarySystemGroupedBackground), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.visiblePlayers.isEmpty)
                .accessibilityLabel("Clear All Players")
            }

            // Quick matchup shortcuts
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    quickPresetButton(title: "5v5", offense: 5, defense: 5)
                    quickPresetButton(title: "5v0", offense: 5, defense: 0)
                    quickPresetButton(title: "4v4", offense: 4, defense: 4)
                    quickPresetButton(title: "3v3", offense: 3, defense: 3)
                    quickPresetButton(title: "3v0", offense: 3, defense: 0)
                    quickPresetButton(title: "2v2", offense: 2, defense: 2)
                    quickPresetButton(title: "1v1", offense: 1, defense: 1)
                    quickPresetButton(title: "1v0", offense: 1, defense: 0)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
    }

    private func playerToggleButton(team: PlayerTeam, number: Int) -> some View {
        let isOnCourt = viewModel.isPlayerOnCourt(team: team, number: number)
        let label = team == .offense ? "\(number)" : "X\(number)"

        return Button {
            haptic.impactOccurred()
            viewModel.togglePlayer(team: team, number: number)
        } label: {
            Text(label)
                .font(.system(size: isCompact ? (team == .offense ? 12 : 10.5) : (team == .offense ? 14 : 12), weight: .heavy, design: .rounded))
                .foregroundStyle(
                    isOnCourt
                        ? (team == .offense ? Color.white : viewModel.courtTheme.defenseTokenBorder)
                        : .secondary
                )
                .frame(width: circleSize, height: circleSize)
                .background(
                    Circle().fill(
                        isOnCourt
                            ? (team == .offense ? viewModel.courtTheme.offenseTokenFill : viewModel.courtTheme.defenseTokenFill)
                            : Color.clear
                    )
                )
                .overlay(
                    Circle().strokeBorder(
                        isOnCourt
                            ? (team == .offense ? Color.white : viewModel.courtTheme.defenseTokenBorder)
                            : Color.secondary.opacity(0.45),
                        style: isOnCourt
                            ? StrokeStyle(lineWidth: 1.6)
                            : StrokeStyle(lineWidth: 1.2, dash: [3, 3])
                    )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(team == .offense ? "Offense \(number)" : "Defense X\(number)") \(isOnCourt ? "on court" : "off court")")
    }

    private func quickPresetButton(title: String, offense: Int, defense: Int) -> some View {
        let isCurrent = viewModel.offenseCount == offense && viewModel.defenseCount == defense

        return Button {
            haptic.impactOccurred()
            viewModel.applyQuickMatchup(offense: offense, defense: defense)
        } label: {
            Text(title)
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(isCurrent ? .white : .primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(isCurrent ? Color.accentColor : Color(.tertiarySystemGroupedBackground))
                )
        }
        .buttonStyle(.plain)
    }
}

/// Compact floating control shown during live tactical simulation to switch defensive reads (Help / Switch / Drop).
struct LiveReadsBar: View {
    @Bindable var viewModel: BoardViewModel

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Label("Reads", systemImage: "eye.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.accentColor)

                Picker("Defense Coverage", selection: Binding(
                    get: { viewModel.defensiveCoverage },
                    set: { viewModel.setDefensiveCoverage($0) }
                )) {
                    ForEach(DefensiveCoverage.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Button {
                    viewModel.cyclePlaybackSpeed()
                } label: {
                    Text(speedText)
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            ProgressView(value: viewModel.simulationProgress)
                .tint(Color.accentColor)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.28), lineWidth: 1)
        )
    }

    private var speedText: String {
        switch viewModel.playbackSpeed {
        case 0.5: return "0.5x"
        case 1.5: return "1.5x"
        default: return "1x"
        }
    }
}
