import SwiftUI

struct RewardsView: View {
    private enum RewardTab: String, CaseIterable, Identifiable {
        case open = "Belohnungen"
        case achieved = "Erreicht"
        var id: Self { self }
    }

    let model: AppProgress
    @State private var editMode: EditMode = .inactive
    @State private var selectedTab: RewardTab = .open
    @State private var draft: Reward?
    @State private var pendingDelete: Reward?
    @State private var pendingRedeem: Reward?

    var body: some View {
        NavigationStack {
            if let progress = model.progress {
                TimelineView(.periodic(from: .now, by: 60)) { clock in
                    let now = max(clock.date, Date.now)
                    let situationRewards = progress.rewards
                        .filter { $0.kind == .situation && $0.redeemedAt == nil }
                    let milestoneRewards = sortedMilestones(progress.rewards, progress: progress, now: now)
                    let achievedRewards = progress.rewards.filter { $0.redeemedAt != nil }
                    VStack(spacing: 0) {
                        Picker("Belohnungsansicht", selection: $selectedTab) {
                            ForEach(RewardTab.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        List {
                            if selectedTab == .open {
                                Section("Durch Situationen") {
                                    if situationRewards.isEmpty {
                                        ContentUnavailableView {
                                            Label("Noch keine Erfolgsbelohnung", systemImage: "gift")
                                        } actions: {
                                            Button("Erste Belohnung anlegen", action: addReward).buttonStyle(.bordered)
                                        }
                                    } else {
                                        ForEach(situationRewards) { rewardRow($0, progress: progress, now: now) }
                                            .onMove { source, destination in
                                                moveRewards(from: source, to: destination, matching: situationRewards)
                                            }
                                    }
                                }
                                Section("Körper-Meilensteine") {
                                    ForEach(milestoneRewards) { rewardRow($0, progress: progress, now: now) }
                                        .onMove { source, destination in
                                            moveRewards(from: source, to: destination, matching: milestoneRewards)
                                        }
                                }
                            } else {
                                Section {
                                    if achievedRewards.isEmpty {
                                        ContentUnavailableView("Noch nichts eingelöst", systemImage: "checkmark.seal")
                                            .listRowBackground(Color.clear)
                                    } else {
                                        ForEach(achievedRewards) { rewardRow($0, progress: progress, now: now) }
                                            .onMove { source, destination in
                                                moveRewards(from: source, to: destination, matching: achievedRewards)
                                            }
                                    }
                                }
                            }
                        }
                        .rauchfreiList()
                        .environment(\.editMode, $editMode)
                    }
                    .background(RauchfreiDesign.canvas)
                }
                .navigationTitle("Belohnungen")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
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
                    if selectedTab == .open {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: addReward) { Label("Belohnung anlegen", systemImage: "plus") }
                        }
                    }
                }
            }
        }
        .sheet(item: $draft) { reward in RewardEditor(draft: reward, onSave: save) }
        .alert("Belohnung löschen?", isPresented: Binding(
            get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }
        ), presenting: pendingDelete) { reward in
            Button("Behalten", role: .cancel) {}
            Button("Löschen", role: .destructive) {
                model.update { $0.rewards.removeAll { $0.id == reward.id } }
            }
        } message: { Text("„\($0.displayName)“ wird aus deiner Belohnungsliste entfernt.") }
        .alert("Belohnung eingelöst?", isPresented: Binding(
            get: { pendingRedeem != nil }, set: { if !$0 { pendingRedeem = nil } }
        ), presenting: pendingRedeem) { reward in
            Button("Noch nicht", role: .cancel) {}
            Button("Ja, eingelöst") {
                model.update { _ = $0.redeem(reward.id) }
                selectedTab = .achieved
            }
        } message: { Text("Bestätige erst, wenn du „\($0.displayName)“ tatsächlich eingelöst hast.") }
    }

    private func rewardRow(_ reward: Reward, progress: QuitProgress, now: Date) -> some View {
        let status = progress.status(of: reward, now: now)
        let progressValue = progress.progress(for: reward, now: now)
        let fraction: Double
        if reward.kind == .milestone {
            fraction = status == .locked ? 0 : 1
        } else {
            fraction = Double(progressValue.earned) / Double(max(1, progressValue.target))
        }
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: RauchfreiDesign.iconGap) {
                Image(systemName: status == .redeemed ? "checkmark.seal.fill" : reward.kind == .milestone ? "medal.fill" : "gift.fill")
                    .foregroundStyle(status == .available ? RauchfreiDesign.forest : RauchfreiDesign.accent)
                    .frame(width: 44, height: 44)
                    .background(status == .available ? RauchfreiDesign.trail : RauchfreiDesign.softAccent,
                                in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(reward.displayName).font(.headline)
                    if reward.kind == .situation {
                        Text(requirementSummary(reward, progress: progress))
                            .font(.subheadline.weight(.semibold))
                        ForEach(reward.requirements) { requirement in
                            let earned = min(progress.completionCount(difficulty: requirement.difficulty, for: reward), requirement.count)
                            HStack {
                                Text("\(requirement.count)× Schwierigkeit \(requirement.difficulty)")
                                Spacer()
                                Text("\(earned)/\(requirement.count)").monospacedDigit()
                            }
                            .font(.footnote).foregroundStyle(.secondary)
                        }
                    } else if let milestone = reward.milestone {
                        let detail = status == .locked
                            ? "Körper-Meilenstein an Tag \(milestone.day)"
                            : status == .reached ? "Erreicht · keine persönliche Belohnung" : milestone.title
                        Text(detail).font(.subheadline).foregroundStyle(.secondary)
                    }
                    statusLabel(status)
                }
                Spacer(minLength: 0)
                if reward.redeemedAt == nil {
                    VStack(spacing: 4) {
                        if status == .available {
                            Button("Einlösen") { pendingRedeem = reward }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                        }
                        if status != .available {
                            if reward.kind == .situation {
                                Menu {
                                    Button("Bearbeiten", systemImage: "pencil") { draft = reward }
                                    Button("Löschen", systemImage: "trash", role: .destructive) { pendingDelete = reward }
                                } label: {
                                    Label("Aktionen für \(reward.displayName)", systemImage: "ellipsis.circle")
                                        .labelStyle(.iconOnly).frame(width: 44, height: 44)
                                }
                            } else {
                                Button {
                                    draft = reward
                                } label: {
                                    Label("Belohnung benennen", systemImage: "pencil.circle")
                                        .labelStyle(.iconOnly).frame(width: 44, height: 44)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(RauchfreiDesign.iconGap)
        .progressSurface(fraction)
        .opacity(status == .reached ? 0.48 : 1)
        .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func requirementSummary(_ reward: Reward, progress: QuitProgress) -> String {
        let value = progress.progress(for: reward)
        return "\(value.earned) von \(value.target) Erfolgen"
    }

    private func statusLabel(_ status: RewardStatus) -> some View {
        switch status {
        case .locked: return AnyView(Label("Läuft", systemImage: "clock"))
        case .available: return AnyView(Label("Einlösbar", systemImage: "gift.fill").foregroundStyle(RauchfreiDesign.accent))
        case .reached: return AnyView(Label("Erreicht", systemImage: "checkmark.circle"))
        case .redeemed: return AnyView(Label("Eingelöst", systemImage: "checkmark.circle.fill").foregroundStyle(.green))
        }
    }

    private func sortedMilestones(_ rewards: [Reward], progress: QuitProgress, now: Date) -> [Reward] {
        rewards.filter { $0.kind == .milestone && $0.redeemedAt == nil }
    }

    private func moveRewards(from source: IndexSet, to destination: Int, matching rewards: [Reward]) {
        let visibleIDs = Set(rewards.map(\.id))
        model.update {
            $0.moveRewards(from: source, to: destination, in: visibleIDs)
        }
    }

    private func addReward() {
        draft = Reward(name: "", kind: .situation, requirements: [RewardRequirement(difficulty: 5, count: 5)])
    }

    private func save(_ reward: Reward) -> Bool { model.update { _ = $0.saveReward(reward) } }
}

private struct RewardEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var draft: Reward
    @State private var saveFailed = false
    let onSave: (Reward) -> Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name der Belohnung", text: $draft.name)
                if draft.kind == .situation {
                    Section("Freischaltung") {
                        ForEach($draft.requirements) { $requirement in
                            HStack(spacing: 12) {
                                Picker("Schwierigkeit", selection: $requirement.difficulty) {
                                    ForEach(1...5, id: \.self) { Text("Schwierigkeit \($0)").tag($0) }
                                }
                                Stepper("\(requirement.count) Erfolge", value: $requirement.count, in: 1...999)
                            }
                        }
                        .onDelete { draft.requirements.remove(atOffsets: $0) }
                        Button("Weitere Bedingung", systemImage: "plus") {
                            let used = Set(draft.requirements.map(\.difficulty))
                            let next = (1...5).first(where: { !used.contains($0) }) ?? 5
                            draft.requirements.append(RewardRequirement(difficulty: next, count: 1))
                        }
                        .disabled(draft.requirements.count >= 5)
                        Text("Gezählt werden nur Erfolge, die nach dem Speichern dieser Belohnung entstehen. Der gespeicherte Schwierigkeitsgrad muss passen und alle Bedingungen müssen erfüllt sein.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                } else if let milestone = draft.milestone {
                    Section("Zeitliche Freischaltung") {
                        LabeledContent("Körper-Meilenstein", value: milestone.title)
                        Text("Der Meilenstein wird automatisch nach Zeit erreicht. Nur wenn du hier eine eigene Belohnung benennst, kannst du sie anschließend einlösen.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                if saveFailed { Text("Nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle(draft.kind == .milestone ? "Zeitliche Belohnung" : "Belohnung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if onSave(draft) { dismiss() } else { saveFailed = true }
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              (draft.kind == .situation && draft.requirements.isEmpty))
                }
            }
        }
    }
}

struct StartDateEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now
    @State private var saveFailed = false
    @State private var product: TobaccoProduct
    @State private var daily: String
    @State private var units: String
    @State private var price: String
    @State private var includeCosts: Bool
    @Environment(\.locale) private var locale
    let calendar: Calendar
    let isRestart: Bool
    let editsConsumptionOnly: Bool
    let onSave: (Date, FormerConsumption) -> Bool

    init(calendar: Calendar, isRestart: Bool, editsConsumptionOnly: Bool, previous: FormerConsumption?,
         onSave: @escaping (Date, FormerConsumption) -> Bool) {
        self.calendar = calendar
        self.isRestart = isRestart
        self.editsConsumptionOnly = editsConsumptionOnly
        self.onSave = onSave
        _product = State(initialValue: previous?.product ?? .cigarettes)
        _daily = State(initialValue: previous?.unitsPerDay.formatted() ?? "")
        _units = State(initialValue: previous?.unitsPerPurchase.map(String.init) ?? "")
        _price = State(initialValue: previous?.purchasePrice?.formatted() ?? "")
        _includeCosts = State(initialValue: previous?.purchasePrice != nil)
    }

    private var consumption: FormerConsumption? {
        guard let count = decimal(daily) else { return nil }
        let purchaseUnits = includeCosts ? Int(units.trimmingCharacters(in: .whitespaces)) : nil
        let purchasePrice = includeCosts ? decimal(price) : nil
        if includeCosts && (purchaseUnits == nil || purchasePrice == nil) { return nil }
        let entry = FormerConsumption(product: product, unitsPerDay: count,
                                      unitsPerPurchase: purchaseUnits, purchasePrice: purchasePrice)
        return entry.isValid ? entry : nil
    }

    private func decimal(_ input: String) -> Decimal? {
        let text = input.trimmingCharacters(in: .whitespaces)
        return (try? Decimal(text, format: .number.locale(locale), lenient: false))
            ?? (try? Decimal(text, format: .number.locale(Locale(identifier: "de_DE")), lenient: false))
    }

    var body: some View {
        NavigationStack {
            Form {
                if !editsConsumptionOnly {
                    DatePicker("Startdatum", selection: $date, in: ...Date.now, displayedComponents: .date)
                        .environment(\.calendar, calendar)
                        .environment(\.timeZone, calendar.timeZone)
                    Text("Dieses Datum bleibt für den Durchgang fest.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Früherer Verbrauch") {
                    Picker("Produkt", selection: $product) {
                        ForEach(TobaccoProduct.allCases) { Text($0.label).tag($0) }
                    }
                    numberField(product.dailyLabel, value: $daily, keyboard: .decimalPad, id: "dailyConsumption")
                    if product == .vape {
                        Text("Beispiel: Ein Gerät für zwei Tage entspricht 0,5 pro Tag.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Toggle("Ersparnis schätzen", isOn: $includeCosts)
                    if includeCosts {
                        numberField(product.purchaseLabel, value: $units, keyboard: .numberPad, id: "purchaseUnits")
                        numberField(product.priceLabel, value: $price, keyboard: .decimalPad, id: "purchasePrice")
                    }
                }
                if isRestart {
                    Section("Ein neuer Start ist jederzeit möglich") {
                        Text("Deine Situationen, Hilfsmittel und Belohnungen bleiben. Die bisherigen Erfolge und Einlösungen werden zurückgesetzt. Punkte und Auszeichnungen zählen ab dem neuen Datum.")
                    }
                }
                if saveFailed { Text("Nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle(editsConsumptionOnly ? "Früherer Verbrauch" : isRestart ? "Neuer Start" : "Persönlicher Start")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isRestart ? "Neu beginnen" : "Speichern") {
                        guard let consumption else { return }
                        if onSave(date, consumption) { dismiss() } else { saveFailed = true }
                    }
                    .disabled(consumption == nil)
                }
            }
        }
    }

    private func numberField(_ title: String, value: Binding<String>, keyboard: UIKeyboardType, id: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.weight(.semibold)).accessibilityHidden(true)
            TextField("0", text: value)
                .keyboardType(keyboard)
                .accessibilityLabel(title)
                .accessibilityIdentifier(id)
        }
    }
}