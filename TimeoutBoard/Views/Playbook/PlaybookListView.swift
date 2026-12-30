import SwiftData
import SwiftUI

enum PlayFilter: Hashable {
    case all
    case favorites
    case category(PlayCategory)
}

struct PlaybookListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Play.updatedAt, order: .reverse) private var plays: [Play]

    @State private var searchText = ""
    @State private var selectedFilter: PlayFilter = .all
    @State private var showCreateSheet = false
    @State private var navigationPath = NavigationPath()

    private var filteredPlays: [Play] {
        plays.filter { play in
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .favorites:
                matchesFilter = play.isFavorite
            case .category(let cat):
                matchesFilter = play.category == cat
            }

            let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = trimmed.isEmpty
                || play.title.localizedCaseInsensitiveContains(trimmed)
                || play.notes.localizedCaseInsensitiveContains(trimmed)
                || play.category.rawValue.localizedCaseInsensitiveContains(trimmed)

            return matchesFilter && matchesSearch
        }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    filterStrip

                    if filteredPlays.isEmpty {
                        ContentUnavailableView(
                            "No Plays Found",
                            systemImage: "sportscourt",
                            description: Text("Tap + to diagram a new play or adjust your filters.")
                        )
                        .padding(.top, 48)
                    } else {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 162, maximum: 260), spacing: 14)],
                            spacing: 14
                        ) {
                            ForEach(filteredPlays) { play in
                                NavigationLink(value: play) {
                                    PlayCardView(play: play)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        play.isFavorite.toggle()
                                        try? modelContext.save()
                                    } label: {
                                        Label(
                                            play.isFavorite ? "Remove Favorite" : "Mark Favorite",
                                            systemImage: play.isFavorite ? "star.slash" : "star.fill"
                                        )
                                    }

                                    Button(role: .destructive) {
                                        modelContext.delete(play)
                                        try? modelContext.save()
                                    } label: {
                                        Label("Delete Play", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 10)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Playbook")
            .searchable(text: $searchText, prompt: "Search plays, sets, drills...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("New Play")
                }
            }
            .navigationDestination(for: Play.self) { play in
                PlayEditorView(play: play)
            }
            .sheet(isPresented: $showCreateSheet) {
                NewPlaySheet { created in
                    navigationPath.append(created)
                }
            }
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", systemImage: "square.grid.2x2", isSelected: selectedFilter == .all) {
                    selectedFilter = .all
                }
                filterChip(title: "Favorites", systemImage: "star.fill", isSelected: selectedFilter == .favorites) {
                    selectedFilter = .favorites
                }
                ForEach(PlayCategory.allCases) { category in
                    filterChip(
                        title: category.rawValue,
                        systemImage: category.systemImage,
                        isSelected: selectedFilter == .category(category)
                    ) {
                        selectedFilter = .category(category)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private func filterChip(title: String, systemImage: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Play Card Thumbnail

struct PlayCardView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var play: Play

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                if let firstFrame = play.frames.first {
                    BoardSnapshotView(
                        frame: firstFrame,
                        courtType: play.courtType,
                        theme: play.theme,
                        isCompact: true
                    )
                    .frame(maxHeight: 145)
                    .frame(maxWidth: .infinity)
                }

                Button {
                    play.isFavorite.toggle()
                    try? modelContext.save()
                } label: {
                    Image(systemName: play.isFavorite ? "star.fill" : "star")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(play.isFavorite ? .yellow : .white.opacity(0.85))
                        .padding(6)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .padding(6)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(play.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .foregroundStyle(.primary)

                HStack(spacing: 6) {
                    Text(play.category.rawValue)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(play.category.tint)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(play.category.tint.opacity(0.14), in: Capsule())

                    Spacer()

                    Label("\(play.frames.count)", systemImage: "square.stack")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
    }
}

// MARK: - New Play Modal

struct NewPlaySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var category: PlayCategory = .halfCourt
    @State private var courtType: CourtType = .half
    @State private var theme: CourtTheme = .tacticalDark
    @State private var preset: FormationPreset = .fiveOut
    @State private var showDefense = true

    let onCreated: (Play) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Play Setup") {
                    TextField("Play Name (e.g. Zipper Pin Down)", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(PlayCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.systemImage).tag(cat)
                        }
                    }
                    Picker("Court", selection: $courtType) {
                        ForEach(CourtType.allCases) { type in
                            Text(type.fullTitle).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Starting Alignment") {
                    Picker("Formation", selection: $preset) {
                        ForEach(FormationPreset.allCases) { formation in
                            Label(formation.rawValue, systemImage: formation.systemImage).tag(formation)
                        }
                    }
                    Toggle("Show Defense (X1–X5)", isOn: $showDefense)
                    Picker("Court Style", selection: $theme) {
                        ForEach(CourtTheme.allCases) { style in
                            Label(style.title, systemImage: style.systemImage).tag(style)
                        }
                    }
                }
            }
            .navigationTitle("New Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let initialFrame = preset.buildFrame(
                            courtType: courtType,
                            showDefense: showDefense,
                            title: "Step 1"
                        )
                        let newPlay = Play(
                            title: trimmed.isEmpty ? "Untitled Play" : trimmed,
                            category: category,
                            courtType: courtType,
                            theme: theme,
                            frames: [initialFrame]
                        )
                        modelContext.insert(newPlay)
                        try? modelContext.save()
                        dismiss()
                        onCreated(newPlay)
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
