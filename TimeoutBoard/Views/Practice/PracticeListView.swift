import SwiftData
import SwiftUI

struct PracticeListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PracticePlan.date, order: .reverse) private var plans: [PracticePlan]

    @State private var showNewPlanSheet = false
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if plans.isEmpty {
                    ContentUnavailableView(
                        "No Practice Plans",
                        systemImage: "list.bullet.clipboard",
                        description: Text("Build structured training sessions and link plays directly from your Playbook.")
                    )
                } else {
                    List {
                        ForEach(plans) { plan in
                            NavigationLink(value: plan) {
                                PracticePlanRow(plan: plan)
                            }
                        }
                        .onDelete(perform: deletePlans)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Practice")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewPlanSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("New Practice Plan")
                }
            }
            .navigationDestination(for: PracticePlan.self) { plan in
                PracticeDetailView(plan: plan)
            }
            .sheet(isPresented: $showNewPlanSheet) {
                NewPracticePlanSheet { created in
                    navigationPath.append(created)
                }
            }
        }
    }

    private func deletePlans(at offsets: IndexSet) {
        for idx in offsets {
            modelContext.delete(plans[idx])
        }
        try? modelContext.save()
    }
}

private struct PracticePlanRow: View {
    let plan: PracticePlan

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(plan.title)
                    .font(.headline)
                Spacer()
                Text("\(plan.totalMinutes) min")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.14), in: Capsule())
            }

            if !plan.focus.isEmpty {
                Text(plan.focus)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 12) {
                Label(plan.date.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                Label("\(plan.blocks.count) drills", systemImage: "figure.basketball")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct NewPracticePlanSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var focus = ""
    @State private var date = Date()

    let onCreated: (PracticePlan) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Session Info") {
                    TextField("Session Title (e.g. Wednesday Practice)", text: $title)
                    TextField("Main Focus (e.g. Transition Defense & PnR)", text: $focus, axis: .vertical)
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
            }
            .navigationTitle("New Practice Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let plan = PracticePlan(
                            title: cleanTitle.isEmpty ? "Practice Session" : cleanTitle,
                            focus: focus,
                            date: date,
                            blocks: []
                        )
                        modelContext.insert(plan)
                        try? modelContext.save()
                        dismiss()
                        onCreated(plan)
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
