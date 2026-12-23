import SwiftUI

struct SituationsView: View {
    private struct StarFlight: Identifiable {
        let id: UUID
        let origin: CGPoint?
    }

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
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private var compactRows: Bool { horizontalSizeClass == .compact && UIScreen.main.bounds.width < 380 }
    private var stackProgress: Bool { compactRows && dynamicTypeSize >= .accessibility1 }
    @State private var showArchive = false
    @State private var editMode: EditMode = .inactive
    @State private var sheet: Sheet?
    @State private var pendingDelete: Situation?
    @State private var lastCompletion: Completion?
    @State private var overviewPath: [OverviewDestination] = []
    @State private var starFrames: [UUID: CGRect] = [:]
    @State private var barFrame: CGRect?
    @State private var queuedFlight: StarFlight?
    @State private var flight: StarFlight?
    @State private var flyingStar: CGPoint?
    @State private var pendingPoints = 0

    var body: some View {
        NavigationStack(path: $overviewPath) {
            if let progress = model.progress {
                ScrollViewReader { scroll in
                List {
                    if let overview {
                        overview.content(pendingPoints: pendingPoints)
                            .id("journey-top")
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
                        Section {
                            ForEach(situations) { situation in
                                row(situation, round: situation.round(in: histories[situation.id, default: []]))
                            }
                            .onMove { source, destination in
                                model.update {
                                    $0.moveSituations(from: source, to: destination, archived: showArchive)
                                }
                            }
                        }
                    }
                    if overview != nil {
                        NavigationLink("Datenschutz", value: OverviewDestination.privacy)
                            .font(.footnote)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .accessibilityIdentifier("overviewPrivacy")
                    }
                }
                .listStyle(.plain)
                .rauchfreiList()
                .environment(\.editMode, $editMode)
                .overlay(alignment: .top) {
                    if overview != nil {
                        GeometryReader { geometry in
                            RauchfreiDesign.forest
                                .frame(height: geometry.safeAreaInsets.top)
                                .offset(y: -geometry.safeAreaInsets.top)
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
                .overlay {
                    if let flyingStar {
                        Image(systemName: "star.fill")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(RauchfreiDesign.trail)
                            .shadow(color: RauchfreiDesign.forest.opacity(0.45), radius: 3)
                            .position(flyingStar)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .coordinateSpace(name: "journey")
                .onPreferenceChange(JourneyBarFrame.self) { barFrame = $0 }
                .onPreferenceChange(SituationStarFrames.self) { starFrames = $0 }
                .task(id: flight?.id) {
                    guard let flight else { return }
                    flyingStar = flight.origin.map { CGPoint(x: $0.x, y: max(15, $0.y)) }
                    if barFrame == nil || (barFrame?.minY ?? 0) < 0 {
                        withAnimation(.easeOut(duration: 0.28)) { scroll.scrollTo("journey-top", anchor: .top) }
                        do { try await Task.sleep(for: .milliseconds(330)) } catch { return }
                    }
                    if let barFrame {
                        if flyingStar == nil { flyingStar = CGPoint(x: barFrame.midX, y: barFrame.maxY + 60) }
                        await Task.yield()
                        guard !Task.isCancelled else { return }
                        withAnimation(.easeInOut(duration: 0.36)) {
                            flyingStar = CGPoint(x: barFrame.midX, y: barFrame.maxY - 2)
                        }
                        do { try await Task.sleep(for: .milliseconds(360)) } catch { return }
                    }
                    flyingStar = nil
                    withAnimation(.easeOut(duration: 0.35)) { pendingPoints = 0 }
                    self.flight = nil
                }
                }
                .navigationTitle(overview != nil ? "" : showArchive ? "Archiv" : "Situationen")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(overview == nil ? .visible : .hidden, for: .navigationBar)
                .navigationDestination(for: OverviewDestination.self) { _ in
                    PrivacyView(model: model).toolbar(.visible, for: .navigationBar)
                }
                .toolbar {
                    if overview == nil {
                        ToolbarItem(placement: .topBarLeading) {
                            Button { showArchive.toggle() } label: {
                                Label(showArchive ? "Aktive Situationen" : "Archiv",
                                      systemImage: showArchive ? "list.bullet" : "archivebox")
                            }
                        }
                    }
                    if overview == nil {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                withAnimation(.snappy) {
                                    editMode = editMode == .active ? .inactive : .active
                                }
                            } label: {
                                Label(editMode == .active ? "Fertig" : "Sortieren",
                                      systemImage: editMode == .active ? "checkmark" : "arrow.up.arrow.down")
                            }
                        }
                    }
                    if overview == nil && !showArchive {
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
                queuedFlight = nil
                flight = nil
                flyingStar = nil
                pendingPoints = 0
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
        .sheet(item: $sheet, onDismiss: {
            flight = queuedFlight
            queuedFlight = nil
        }) { sheet in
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
    }

    private func row(_ situation: Situation, round: SituationRound) -> some View {
        let fraction = situation.goal.map { Double(round.successes) / Double(max(1, $0)) } ?? 0
        return VStack(spacing: 8) {
            HStack(alignment: stackProgress ? .top : .center, spacing: compactRows ? 8 : RauchfreiDesign.iconGap) {
                VStack(alignment: .leading, spacing: compactRows ? 5 : 7) {
                    Text(situation.name)
                        .font(compactRows ? .subheadline.weight(.semibold) : .headline)
                        .lineLimit(2)
                    HStack(spacing: compactRows ? 3 : 5) {
                        Text("Schwierigkeit:").font(.caption2).foregroundStyle(.secondary)
                        HStack(spacing: 3) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= round.difficulty ? "star.fill" : "star")
                                    .foregroundStyle(star <= round.difficulty ? RauchfreiDesign.star : Color.secondary)
                            }
                        }
                        .font(.caption2)
                    }
                    .background {
                        if overview != nil {
                            GeometryReader { geometry in
                                Color.clear.preference(key: SituationStarFrames.self,
                                    value: [situation.id: geometry.frame(in: .named("journey"))])
                            }
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Schwierigkeit \(round.difficulty) von 5")
                    if situation.goal == nil {
                        Text("\(round.total) Erfolge gesamt")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else if round.total > round.successes {
                        Text("\(round.total) gesamt")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let goal = situation.goal, !stackProgress {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("\(round.successes)/\(goal)")
                            .font(compactRows ? .subheadline.weight(.bold) : .headline.weight(.bold))
                            .monospacedDigit()
                        Text("Erfolge").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(minWidth: compactRows ? 34 : 42)
                }
                if !situation.archived {
                    Button {
                        sheet = .complete(situation)
                    } label: {
                        Image(systemName: "checkmark")
                            .font(compactRows ? .subheadline.weight(.bold) : .headline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(RauchfreiDesign.forest, in: RoundedRectangle(cornerRadius: 8))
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
            if stackProgress, let goal = situation.goal {
                HStack(spacing: 4) {
                    Text("\(round.successes)/\(goal)")
                        .font(.subheadline.weight(.bold)).monospacedDigit()
                    Text("Erfolge").font(.caption).foregroundStyle(.secondary)
                }
            }
            if pendingDelete?.id == situation.id {
                VStack(alignment: .leading, spacing: 8) {
                    Text("„\(situation.name)“ und alle zugehörigen Erfolge löschen?")
                        .font(.subheadline.weight(.semibold))
                    Text("Die Punkte dieser Situation werden entfernt.")
                        .font(.footnote).foregroundStyle(.secondary)
                    HStack {
                        Spacer()
                        Button("Behalten") { withAnimation(.snappy) { pendingDelete = nil } }
                        Button("Löschen", role: .destructive) {
                            if model.update({ $0.deleteSituation(situation.id) }) { pendingDelete = nil }
                        }
                    }
                }
                .padding(.leading, RauchfreiDesign.iconGap)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(compactRows ? 9 : RauchfreiDesign.iconGap)
        .progressSurface(fraction)
        .listRowInsets(EdgeInsets(top: 4, leading: compactRows ? 10 : 16,
                                  bottom: 4, trailing: compactRows ? 10 : 16))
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
        Button(role: .destructive) { withAnimation(.snappy) { pendingDelete = situation } } label: {
            Label("Löschen", systemImage: "trash")
        }
    }

    private func save(_ situation: Situation) -> Bool {
        model.update { $0.saveSituation(situation) }
    }

    private func record(_ situation: Situation, aidID: UUID?) -> Bool {
        var completion: Completion?
        guard model.progress?.situations.contains(where: { $0.id == situation.id && !$0.archived }) == true else { return false }
        return withAnimation(reduceMotion ? nil : .snappy) {
            let source = starFrames[situation.id].map { CGPoint(x: $0.midX, y: $0.midY) }
            guard model.update({ completion = $0.complete(situation.id, aidID: aidID) }), let completion else { return false }
            if overview != nil && !reduceMotion {
                pendingPoints += completion.points
                queuedFlight = StarFlight(id: completion.id, origin: source)
            }
            lastCompletion = completion
            return true
        }
    }

    private func undo(_ completion: Completion) {
        withAnimation(reduceMotion ? nil : .snappy) {
            if model.update({ $0.completions.removeAll { $0.id == completion.id } }) {
                lastCompletion = nil
                queuedFlight = nil
                flight = nil
                flyingStar = nil
                pendingPoints = 0
            }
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
                Section("Schwierigkeit") {
                    HStack(spacing: 12) {
                        ForEach(1...5, id: \.self) { star in
                            Button {
                                draft.startDifficulty = star
                            } label: {
                                Image(systemName: star <= draft.startDifficulty ? "star.fill" : "star")
                                    .font(.title3)
                                    .foregroundStyle(star <= draft.startDifficulty ? RauchfreiDesign.star : .secondary)
                                    .frame(width: 32, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(star) von 5 Sternen")
                            .accessibilityAddTraits(star == draft.startDifficulty ? .isSelected : [])
                        }
                    }
                    Text("\(draft.startDifficulty) von 5 Sternen · so viele Punkte gibt der nächste Erfolg")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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