import SwiftData
import SwiftUI

/// Instant-launch whiteboard built for real-time 60-second game timeouts.
struct TimeoutBoardView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel = BoardViewModel()
    @State private var showPlayerBench = false
    @State private var showSaveSheet = false
    @State private var savedBannerVisible = false
    @State private var emptyDrawHintVisible = false

    @State private var saveTitle = ""
    @State private var saveCategory: PlayCategory = .ato
    @State private var saveNotes = ""

    var body: some View {
        NavigationStack {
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
                                    compactSidebarControls

                                    if showPlayerBench && !viewModel.isSimulatingStrokes {
                                        PlayerBenchBar(viewModel: viewModel, isCompact: true)
                                            .transition(.opacity)
                                    }

                                    if viewModel.isSimulatingStrokes {
                                        LiveReadsBar(viewModel: viewModel)
                                            .transition(.opacity)
                                    }

                                    FloatingToolPalette(viewModel: viewModel, isSidebar: true)
                                }
                                .padding(.vertical, 6)
                                .padding(.trailing, 8)
                            }
                            .frame(width: min(max(proxy.size.width * 0.34, 232), 280))
                        }
                    } else {
                        VStack(spacing: 10) {
                            quickControlsBar
                                .padding(.horizontal)

                            if showPlayerBench && !viewModel.isSimulatingStrokes {
                                PlayerBenchBar(viewModel: viewModel)
                                    .padding(.horizontal, 12)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }

                            if viewModel.isSimulatingStrokes {
                                LiveReadsBar(viewModel: viewModel)
                                    .padding(.horizontal, 12)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }

                            InteractiveBoardView(viewModel: viewModel)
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
            .navigationTitle("Timeout Board")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ShareLink(
                        item: BoardExportItem(
                            title: "Timeout Huddle",
                            frame: viewModel.currentFrame,
                            courtType: viewModel.courtType,
                            theme: viewModel.courtTheme
                        ),
                        preview: SharePreview("Timeout Huddle", image: Image(systemName: "sportscourt.fill"))
                    ) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        if !viewModel.toggleStrokeSimulation() {
                            withAnimation {
                                emptyDrawHintVisible = true
                            }
                            Task {
                                try? await Task.sleep(for: .seconds(2.2))
                                withAnimation {
                                    emptyDrawHintVisible = false
                                }
                            }
                        }
                    } label: {
                        Image(systemName: viewModel.isSimulatingStrokes ? "stop.circle.fill" : "play.circle.fill")
                            .font(.title3)
                            .foregroundStyle(viewModel.isSimulatingStrokes ? Color.red : Color.accentColor)
                    }
                    .accessibilityLabel(viewModel.isSimulatingStrokes ? "Stop Tactical Simulation" : "Play Tactical Simulation")

                    Menu {
                        Section("Court Surface") {
                            ForEach(CourtTheme.allCases) { theme in
                                Button {
                                    viewModel.setCourtTheme(theme)
                                } label: {
                                    Label(
                                        theme.title,
                                        systemImage: viewModel.courtTheme == theme ? "checkmark" : theme.systemImage
                                    )
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "paintpalette")
                    }

                    Button {
                        saveTitle = ""
                        saveNotes = ""
                        saveCategory = .ato
                        showSaveSheet = true
                    } label: {
                        Label("Save", systemImage: "square.and.arrow.down")
                            .labelStyle(.titleAndIcon)
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
            .overlay(alignment: .top) {
                if savedBannerVisible {
                    Label("Saved to Playbook", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Color.green.gradient, in: Capsule())
                        .shadow(radius: 8, y: 3)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else if emptyDrawHintVisible {
                    Label("Draw Cut, Pass, Dribble, or Screen arrows first", systemImage: "scribble.variable")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color.accentColor.gradient, in: Capsule())
                        .shadow(radius: 8, y: 3)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showSaveSheet) {
                savePlaySheet
            }
            .onDisappear {
                viewModel.stopPlayback()
            }
        }
    }

    private var compactSidebarControls: some View {
        VStack(spacing: 6) {
            Picker("Court", selection: Binding(
                get: { viewModel.courtType },
                set: { viewModel.setCourtType($0) }
            )) {
                ForEach(CourtType.allCases) { type in
                    Text(type.fullTitle).tag(type)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 6) {
                Menu {
                    ForEach(FormationPreset.allCases) { preset in
                        Button {
                            viewModel.applyFormation(preset)
                        } label: {
                            Label(preset.rawValue, systemImage: preset.systemImage)
                        }
                    }
                } label: {
                    Label("Align", systemImage: "rectangle.3.group")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                }

                Button {
                    showPlayerBench.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.caption2.weight(.bold))
                        Text(viewModel.matchupLabel)
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    .foregroundStyle(showPlayerBench ? .white : Color.accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        showPlayerBench ? Color.accentColor : Color(.secondarySystemGroupedBackground),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var quickControlsBar: some View {
        HStack(spacing: 10) {
            Picker("Court", selection: Binding(
                get: { viewModel.courtType },
                set: { viewModel.setCourtType($0) }
            )) {
                ForEach(CourtType.allCases) { type in
                    Text(type.title).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 136)

            Spacer()

            Menu {
                ForEach(FormationPreset.allCases) { preset in
                    Button {
                        viewModel.applyFormation(preset)
                    } label: {
                        Label(preset.rawValue, systemImage: preset.systemImage)
                    }
                }
            } label: {
                Label("Align", systemImage: "rectangle.3.group")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
            }

            Button {
                showPlayerBench.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "person.2.fill")
                        .font(.caption.weight(.bold))
                    Text(viewModel.matchupLabel)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                    Image(systemName: showPlayerBench ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(showPlayerBench ? .white : Color.accentColor)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    showPlayerBench ? Color.accentColor : Color(.secondarySystemGroupedBackground),
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Customize Players on Court")
        }
    }

    private var savePlaySheet: some View {
        NavigationStack {
            Form {
                Section("Play Info") {
                    TextField("Play Name (e.g. Horns Backdoor)", text: $saveTitle)
                    Picker("Category", selection: $saveCategory) {
                        ForEach(PlayCategory.allCases) { category in
                            Label(category.rawValue, systemImage: category.systemImage)
                                .tag(category)
                        }
                    }
                }

                Section("Coaching Notes") {
                    TextField("Key reads, options, timing...", text: $saveNotes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Save to Playbook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showSaveSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.saveQuickBoardAsPlay(
                            title: saveTitle,
                            category: saveCategory,
                            notes: saveNotes,
                            in: modelContext
                        )
                        showSaveSheet = false
                        withAnimation {
                            savedBannerVisible = true
                        }
                        Task {
                            try? await Task.sleep(for: .seconds(2.2))
                            withAnimation {
                                savedBannerVisible = false
                            }
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
