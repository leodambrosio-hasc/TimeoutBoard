import SwiftData
import SwiftUI

/// Multi-frame play editor with animated player transitions and step timeline.
struct PlayEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var play: Play

    @State private var viewModel: BoardViewModel
    @State private var showPlayerBench = false
    @State private var showNotesSheet = false

    init(play: Play) {
        self.play = play
        self._viewModel = State(initialValue: BoardViewModel(play: play))
    }

    var body: some View {
        GeometryReader { proxy in
            let isLandscape = proxy.size.width > proxy.size.height

            Group {
                if isLandscape {
                    HStack(spacing: 10) {
                        InteractiveBoardView(viewModel: viewModel)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(.leading, 8)
                            .padding(.vertical, 6)

                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 8) {
                                if showPlayerBench && !viewModel.isSimulatingStrokes {
                                    PlayerBenchBar(viewModel: viewModel, isCompact: true)
                                        .transition(.opacity)
                                }

                                if viewModel.isSimulatingStrokes {
                                    LiveReadsBar(viewModel: viewModel)
                                        .transition(.opacity)
                                }

                                frameTimelineBar

                                FloatingToolPalette(viewModel: viewModel, isSidebar: true)
                            }
                            .padding(.vertical, 6)
                            .padding(.trailing, 8)
                        }
                        .frame(width: min(max(proxy.size.width * 0.35, 236), 286))
                    }
                } else {
                    VStack(spacing: 8) {
                        if showPlayerBench && !viewModel.isSimulatingStrokes {
                            PlayerBenchBar(viewModel: viewModel)
                                .padding(.horizontal, 12)
                                .padding(.top, 4)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        if viewModel.isSimulatingStrokes {
                            LiveReadsBar(viewModel: viewModel)
                                .padding(.horizontal, 12)
                                .padding(.top, 4)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        InteractiveBoardView(viewModel: viewModel)
                            .padding(.horizontal, 12)
                            .padding(.top, 6)

                        frameTimelineBar
                            .padding(.horizontal, 12)

                        FloatingToolPalette(viewModel: viewModel)
                            .padding(.horizontal, 14)
                            .padding(.bottom, 8)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: showPlayerBench)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: viewModel.isSimulatingStrokes)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(play.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showPlayerBench.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.caption)
                        Text(viewModel.matchupLabel)
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(showPlayerBench ? Color.white : Color.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        showPlayerBench ? Color.accentColor : Color.accentColor.opacity(0.14),
                        in: Capsule()
                    )
                }

                Button {
                    showNotesSheet = true
                } label: {
                    Image(systemName: "note.text")
                }

                ShareLink(
                    item: BoardExportItem(
                        title: play.title,
                        frame: viewModel.currentFrame,
                        courtType: viewModel.courtType,
                        theme: viewModel.courtTheme
                    ),
                    preview: SharePreview(play.title, image: Image(systemName: "sportscourt.fill"))
                ) {
                    Image(systemName: "square.and.arrow.up")
                }

                Menu {
                    Section("Court Layout") {
                        ForEach(CourtType.allCases) { type in
                            Button {
                                viewModel.setCourtType(type)
                            } label: {
                                Label(
                                    type.fullTitle,
                                    systemImage: viewModel.courtType == type ? "checkmark" : type.systemImage
                                )
                            }
                        }
                    }

                    Section("Court Style") {
                        ForEach(CourtTheme.allCases) { style in
                            Button {
                                viewModel.setCourtTheme(style)
                            } label: {
                                Label(
                                    style.title,
                                    systemImage: viewModel.courtTheme == style ? "checkmark" : style.systemImage
                                )
                            }
                        }
                    }

                    Section("Players & Alignment") {
                        Button {
                            showPlayerBench.toggle()
                        } label: {
                            Label(
                                showPlayerBench ? "Hide Players Bench" : "Customize Players (\(viewModel.matchupLabel))",
                                systemImage: "person.2"
                            )
                        }

                        Button(role: .destructive) {
                            viewModel.clearAllPlayers()
                        } label: {
                            Label("Clear All Players (0v0)", systemImage: "person.2.slash")
                        }

                        Menu("Reset Step to Formation") {
                            ForEach(FormationPreset.allCases) { preset in
                                Button(preset.rawValue) {
                                    viewModel.applyFormation(preset)
                                }
                            }
                        }
                    }

                    Section("Play") {
                        Button {
                            play.isFavorite.toggle()
                            try? modelContext.save()
                        } label: {
                            Label(
                                play.isFavorite ? "Unfavorite" : "Favorite",
                                systemImage: play.isFavorite ? "star.slash" : "star.fill"
                            )
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showNotesSheet) {
            playDetailsSheet
        }
        .onDisappear {
            viewModel.stopPlayback()
            try? modelContext.save()
        }
    }

    // MARK: - Step Timeline & Animation Controls

    private var frameTimelineBar: some View {
        let canPlay = viewModel.frames.count > 1 || viewModel.hasAnimatableStrokes

        return HStack(spacing: 8) {
            Button {
                if viewModel.frames.count > 1 {
                    viewModel.togglePlayback()
                } else {
                    viewModel.toggleStrokeSimulation()
                }
            } label: {
                Image(systemName: viewModel.isAnyAnimationRunning ? "pause.fill" : "play.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(
                        canPlay ? Color.accentColor : Color.secondary.opacity(0.35),
                        in: Circle()
                    )
            }
            .disabled(!canPlay)
            .accessibilityLabel(viewModel.isAnyAnimationRunning ? "Pause Play" : "Animate Play")

            if viewModel.frames.count > 1 {
                Button {
                    viewModel.cyclePlaybackSpeed()
                } label: {
                    Text(speedLabel)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(viewModel.frames.enumerated()), id: \.element.id) { idx, frame in
                        let isSelected = idx == viewModel.safeFrameIndex
                        Button {
                            viewModel.selectFrame(at: idx)
                        } label: {
                            Text("Step \(idx + 1)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isSelected ? .white : .primary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                                )
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                viewModel.selectFrame(at: idx)
                                viewModel.duplicateCurrentFrame()
                            } label: {
                                Label("Duplicate Step", systemImage: "plus.square.on.square")
                            }

                            if viewModel.frames.count > 1 {
                                Button(role: .destructive) {
                                    viewModel.deleteFrame(at: idx)
                                } label: {
                                    Label("Delete Step", systemImage: "trash")
                                }
                            }
                        }
                        .accessibilityLabel(frame.title)
                    }
                }
            }

            Button {
                viewModel.addNextStep()
            } label: {
                Label("Step", systemImage: "plus")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isAnyAnimationRunning)
        }
    }

    private var speedLabel: String {
        switch viewModel.playbackSpeed {
        case 0.5: return "0.5x"
        case 1.5: return "1.5x"
        default: return "1x"
        }
    }

    // MARK: - Play Details Sheet

    private var playDetailsSheet: some View {
        NavigationStack {
            Form {
                Section("Play Info") {
                    TextField("Title", text: $play.title)
                    Picker("Category", selection: Binding(
                        get: { play.category },
                        set: { play.category = $0 }
                    )) {
                        ForEach(PlayCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.systemImage).tag(cat)
                        }
                    }
                }

                Section("Coaching Notes") {
                    TextField("Key reads, options, counters...", text: $play.notes, axis: .vertical)
                        .lineLimit(4...10)
                }
            }
            .navigationTitle("Play Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        play.updatedAt = Date()
                        try? modelContext.save()
                        showNotesSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
