import SwiftData
import SwiftUI

struct PracticeDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Play.title) private var allPlays: [Play]

    @Bindable var plan: PracticePlan
    @State private var showAddBlockSheet = false

    private var blocks: [PracticeBlock] {
        plan.blocks
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(plan.date.formatted(date: .complete, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(plan.focus.isEmpty ? "Court Session" : plan.focus)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("\(plan.totalMinutes)")
                                .font(.title2.weight(.heavy).monospacedDigit())
                                .foregroundStyle(Color.accentColor)
                            Text("TOTAL MIN")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Overview")
            }

            Section {
                if blocks.isEmpty {
                    Text("No drills yet. Tap + Add Block to structure this session.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(blocks) { block in
                        blockRow(block)
                    }
                    .onDelete(perform: deleteBlocks)
                    .onMove(perform: moveBlocks)
                }
            } header: {
                HStack {
                    Text("Drill Timeline")
                    Spacer()
                    EditButton()
                        .font(.caption)
                }
            }
        }
        .navigationTitle(plan.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddBlockSheet = true
                } label: {
                    Label("Add Block", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddBlockSheet) {
            AddPracticeBlockSheet(plays: allPlays) { newBlock in
                var updated = plan.blocks
                updated.append(newBlock)
                plan.blocks = updated
                try? modelContext.save()
            }
        }
    }

    @ViewBuilder
    private func blockRow(_ block: PracticeBlock) -> some View {
        let linkedPlay = allPlays.first(where: { $0.id == block.linkedPlayID })

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(block.title)
                    .font(.headline)
                Spacer()
                Text("\(block.durationMinutes) min")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accentColor, in: Capsule())
            }

            if !block.notes.isEmpty {
                Text(block.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let linkedPlay {
                NavigationLink {
                    PlayEditorView(play: linkedPlay)
                } label: {
                    HStack(spacing: 10) {
                        if let first = linkedPlay.frames.first {
                            BoardSnapshotView(
                                frame: first,
                                courtType: linkedPlay.courtType,
                                theme: linkedPlay.theme,
                                isCompact: true
                            )
                            .frame(width: 44, height: 42)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(linkedPlay.title)
                                .font(.caption.weight(.bold))
                            Text("Open Tactical Diagram")
                                .font(.caption2)
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func deleteBlocks(at offsets: IndexSet) {
        var updated = plan.blocks
        updated.remove(atOffsets: offsets)
        plan.blocks = updated
        try? modelContext.save()
    }

    private func moveBlocks(from source: IndexSet, to destination: Int) {
        var updated = plan.blocks
        updated.move(fromOffsets: source, toOffset: destination)
        plan.blocks = updated
        try? modelContext.save()
    }
}

private struct AddPracticeBlockSheet: View {
    @Environment(\.dismiss) private var dismiss

    let plays: [Play]
    let onAdd: (PracticeBlock) -> Void

    @State private var title = ""
    @State private var duration = 15
    @State private var notes = ""
    @State private var selectedPlayID: UUID?

    var body: some View {
        NavigationStack {
            Form {
                Section("Drill / Segment") {
                    TextField("Title (e.g. 3v3 Closeouts)", text: $title)
                    Stepper("Duration: \(duration) min", value: $duration, in: 5...90, step: 5)
                    TextField("Coaching points...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section("Link Playbook Diagram (Optional)") {
                    Picker("Play", selection: $selectedPlayID) {
                        Text("None").tag(Optional<UUID>.none)
                        ForEach(plays) { play in
                            Text("\(play.title) (\(play.category.rawValue))")
                                .tag(Optional(play.id))
                        }
                    }
                }
            }
            .navigationTitle("Add Drill Block")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let block = PracticeBlock(
                            title: clean.isEmpty ? "Court Drill" : clean,
                            durationMinutes: duration,
                            notes: notes,
                            linkedPlayID: selectedPlayID
                        )
                        onAdd(block)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
