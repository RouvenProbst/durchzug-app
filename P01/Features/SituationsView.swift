import SwiftUI

struct SituationsView: View {
    private enum Sheet: Identifiable {
        case edit(Situation?), complete(Situation)

        var id: String {
            switch self {
            case .edit(let situation): return "edit-\(situation?.id.uuidString ?? "new")"
            case .complete(let situation): return "complete-\(situation.id)"
            }
        }
    }

    let model: AppProgress
    let isSelected: Bool
    var overview: OverviewHeader? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showArchive = false
    @State private var sheet: Sheet?
    @State private var pendingDelete: Situation?
    @State private var lastCompletion: Completion?
    @State private var overviewPath: [OverviewDestination] = []

    var body: some View {
        NavigationStack(path: $overviewPath) {
            if let progress = model.progress {
                List {
                    if let overview {
                        overview
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                    if !showArchive, let lastCompletion,
                       progress.completions.contains(where: { $0.id == lastCompletion.id }) {
                        Section {
                            HStack(spacing: RauchfreiDesign.iconGap) {
                                Image(systemName: "checkmark.circle.fill")
                                    .frame(width: 44, height: 44).accessibilityHidden(true)
                                Text("Erfolg erfasst · +\(lastCompletion.points) Punkte")
                            }
                                .listRowInsets(EdgeInsets(top: 0, leading: RauchfreiDesign.iconGap, bottom: 0, trailing: RauchfreiDesign.iconGap))
                                .foregroundStyle(.green)
                                .accessibilityAddTraits(.updatesFrequently)
                            Button("Erfolg rückgängig machen") { undo(lastCompletion) }
                        }
                    }
                    let situations = progress.situations.filter { $0.archived == showArchive }
                    let histories = Dictionary(grouping: progress.completions, by: \.situationID)
                    if situations.isEmpty {
                        ContentUnavailableView {
                            Label(showArchive ? "Archiv ist leer" : "Noch keine Situationen",
                                  systemImage: showArchive ? "archivebox" : "flag")
                        } actions: {
                            if !showArchive {
                                Button("Erste Situation anlegen") { sheet = .edit(nil) }
                                    .buttonStyle(.bordered)
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                    if !situations.isEmpty {
                        Section(showArchive ? "Archivierte Situationen" : "Deine Situationen") {
                            ForEach(situations) { situation in
                                row(situation, round: situation.round(in: histories[situation.id, default: []]))
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .rauchfreiList()
                .navigationTitle(overview != nil ? "Übersicht" : showArchive ? "Archiv" : "Situationen")
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: OverviewDestination.self) { _ in PrivacyView(model: model) }
                .toolbar {
                    if overview == nil {
                        ToolbarItem(placement: .topBarLeading) {
                            Button { showArchive.toggle() } label: {
                                Label(showArchive ? "Aktive Situationen" : "Archiv",
                                      systemImage: showArchive ? "list.bullet" : "archivebox")
                            }
                        }
                    }
                    if let overview {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: overview.onConfigure) { Label("Konfiguration", systemImage: "gearshape") }
                        }
                    } else if !showArchive {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button { sheet = .edit(nil) } label: { Label("Situation anlegen", systemImage: "plus") }
                        }
                    }
                }
            }
        }
        .id(isSelected)
        .onChange(of: isSelected) { _, isSelected in
            if !isSelected {
                overviewPath.removeAll()
                showArchive = false
                lastCompletion = nil
            }
        }
        .task(id: lastCompletion?.id) {
            guard let id = lastCompletion?.id else { return }
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            if lastCompletion?.id == id {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { lastCompletion = nil }
            }
        }
        .sensoryFeedback(.success, trigger: lastCompletion?.id) { _, current in current != nil }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .edit(let situation):
                SituationEditor(situation: situation, onSave: save)
            case .complete(let situation):
                let history = model.progress?.completions.filter { $0.situationID == situation.id } ?? []
                CompletionEditor(situation: situation, points: situation.round(in: history).difficulty,
                                 aids: model.progress?.aids ?? []) { aidID in
                    record(situation, aidID: aidID)
                }
            }
        }
        .confirmationDialog("Situation endgültig löschen?", isPresented: Binding(
            get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }
        ), titleVisibility: .visible, presenting: pendingDelete) { situation in
            Button("Löschen", role: .destructive) { model.update { $0.deleteSituation(situation.id) } }
        } message: { situation in
            Text("„\(situation.name)“, zugehörige Erfolge und deren Punkte werden gelöscht.")
        }
    }

    private func row(_ situation: Situation, round: SituationRound) -> some View {
        let fraction = situation.goal.map { Double(round.successes) / Double(max(1, $0)) } ?? 0
        return HStack(spacing: RauchfreiDesign.iconGap) {
            Image(systemName: situation.icon?.rawValue ?? "flag")
                .foregroundStyle(RauchfreiDesign.accent)
                .frame(width: 36, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(situation.name).font(.headline)
                Text("Schwierigkeit \(round.difficulty) von 5").font(.subheadline).foregroundStyle(.secondary)
                if let goal = situation.goal {
                    Text("\(round.successes) von \(goal) Erfolgen").font(.subheadline)
                    if round.total > round.successes {
                        Text("\(round.total) Erfolge insgesamt").font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    Text("Erfolge: \(round.total)").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !situation.archived {
                Button {
                    sheet = .complete(situation)
                } label: {
                    Image(systemName: "checkmark").font(.headline)
                        .frame(width: 44, height: 44)
                        .background(RauchfreiDesign.softAccent, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Erfolg erfassen: \(situation.name)")
            }
            Menu {
                if !situation.archived {
                    Button("Erfolg erfassen", systemImage: "checkmark") { sheet = .complete(situation) }
                }
                Button("Bearbeiten", systemImage: "pencil") { sheet = .edit(situation) }
                archiveButton(situation)
                deleteButton(situation)
            } label: {
                Label("Aktionen für \(situation.name)", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(RauchfreiDesign.iconGap)
        .progressSurface(fraction)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .accessibilityIdentifier("situation-\(situation.name)")
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if !situation.archived {
                Button { sheet = .complete(situation) } label: { Label("Geschafft", systemImage: "checkmark") }
                    .tint(RauchfreiDesign.accent)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            deleteButton(situation)
            archiveButton(situation).tint(.indigo)
        }
        .accessibilityAction(named: "Bearbeiten") { sheet = .edit(situation) }
        .accessibilityActions {
            if !situation.archived {
                Button("Erfolg erfassen") { sheet = .complete(situation) }
            }
            archiveButton(situation)
            deleteButton(situation)
        }
    }

    private func archiveButton(_ situation: Situation) -> some View {
        Button {
            model.update { progress in
                if let index = progress.situations.firstIndex(where: { $0.id == situation.id }) {
                    progress.situations[index].archived.toggle()
                }
            }
        } label: {
            Label(situation.archived ? "Wiederherstellen" : "Archivieren",
                  systemImage: situation.archived ? "arrow.uturn.backward" : "archivebox")
        }
    }

    private func deleteButton(_ situation: Situation) -> some View {
        Button(role: .destructive) { pendingDelete = situation } label: { Label("Löschen", systemImage: "trash") }
    }

    private func save(_ situation: Situation) -> Bool {
        model.update { $0.saveSituation(situation) }
    }

    private func record(_ situation: Situation, aidID: UUID?) -> Bool {
        var completion: Completion?
        guard model.progress?.situations.contains(where: { $0.id == situation.id && !$0.archived }) == true else { return false }
        return withAnimation(reduceMotion ? nil : .snappy) {
            guard model.update({ completion = $0.complete(situation.id, aidID: aidID) }), let completion else { return false }
            lastCompletion = completion
            return true
        }
    }

    private func undo(_ completion: Completion) {
        withAnimation(reduceMotion ? nil : .snappy) {
            if model.update({ $0.completions.removeAll { $0.id == completion.id } }) { lastCompletion = nil }
        }
    }
}

private struct SituationEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Situation
    @State private var hasGoal: Bool
    @State private var goal: Int
    @State private var saveFailed = false
    let onSave: (Situation) -> Bool

    init(situation: Situation?, onSave: @escaping (Situation) -> Bool) {
        _draft = State(initialValue: situation ?? Situation(name: "", goal: nil))
        _hasGoal = State(initialValue: situation?.goal != nil)
        _goal = State(initialValue: situation?.goal ?? 5)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name der Situation", text: $draft.name)
                Picker("Symbol", selection: $draft.icon) {
                    Label("Standard", systemImage: "flag").tag(nil as AidIcon?)
                    ForEach(AidIcon.allCases) { icon in
                        Label(icon.label, systemImage: icon.rawValue).tag(Optional(icon))
                    }
                }
                Toggle("Wiederholungsziel", isOn: $hasGoal)
                if hasGoal { Stepper("Ziel: \(goal) Erfolge", value: $goal, in: 1...999) }
                if saveFailed { Text("Nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle("Situation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        draft.goal = hasGoal ? goal : nil
                        if onSave(draft) { dismiss() } else { saveFailed = true }
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct CompletionEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var aidID: UUID?
    @State private var saveFailed = false
    let situation: Situation
    let points: Int
    let aids: [Aid]
    let onSave: (UUID?) -> Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(situation.name).font(.headline)
                    Label("+\(points) Punkte", systemImage: "sparkle")
                }
                Picker("Hilfsmittel", selection: $aidID) {
                    Text("Ohne Hilfsmittel").tag(nil as UUID?)
                    ForEach(aids) { aid in
                        Label(aid.name, systemImage: aid.icon.rawValue).tag(Optional(aid.id))
                    }
                }
                .pickerStyle(.inline)
                if saveFailed { Text("Erfolg nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle("Rauchfrei geschafft")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bestätigen") {
                        if onSave(aidID) { dismiss() } else { saveFailed = true }
                    }
                }
            }
        }
    }
}