import SwiftUI

struct RewardsView: View {
    let model: AppProgress
    @State private var draft: Reward?
    @State private var pendingDelete: Reward?

    var body: some View {
        NavigationStack {
            if let progress = model.progress {
                TimelineView(.periodic(from: .now, by: 60)) { clock in
                    let now = max(clock.date, Date.now)
                    let available = progress.rewards.filter { progress.status(of: $0, now: now) == .available }
                    let availableIDs = Set(available.map(\.id))
                    List {
                        if progress.rewards.isEmpty {
                            ContentUnavailableView {
                                Label("Noch keine Belohnungen", systemImage: "gift")
                            } actions: {
                                Button("Erste Belohnung anlegen", action: addReward).buttonStyle(.bordered)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                        if !available.isEmpty {
                            Section("Bereit zum Einlösen") {
                                ForEach(available) { row($0, progress: progress, now: now) }
                            }
                        }
                        ForEach(RewardPeriod.allCases) { period in
                            let rewards = progress.rewards.filter { $0.period == period && !availableIDs.contains($0.id) }
                            if !rewards.isEmpty {
                                Section(period.label) {
                                    ForEach(rewards) { reward in
                                        row(reward, progress: progress, now: now)
                                    }
                                }
                            }
                        }
                    }
                    .rauchfreiList()
                }
                .navigationTitle("Belohnungen")
                .toolbar {
                    Button(action: addReward) {
                        Label("Belohnung anlegen", systemImage: "plus")
                    }
                }
            }
        }
        .sheet(item: $draft) { reward in
            RewardEditor(draft: reward, onSave: save)
        }
        .confirmationDialog("Belohnung löschen?", isPresented: Binding(
            get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }
        ), titleVisibility: .visible, presenting: pendingDelete) { reward in
            Button("Löschen", role: .destructive) {
                model.update { $0.rewards.removeAll { $0.id == reward.id } }
            }
        } message: { reward in
            Text("„\(reward.name)“ wird gelöscht. Deine Punkte bleiben erhalten.")
        }
    }

    private func addReward() {
        draft = Reward(name: "", period: .week, minimumLevel: RewardPeriod.week.suggestedLevel)
    }

    private func row(_ reward: Reward, progress: QuitProgress, now: Date) -> some View {
        let status = progress.status(of: reward, now: now)
        return HStack {
            Image(systemName: status == .redeemed ? "checkmark.seal.fill" : "gift.fill")
                .foregroundStyle(status == .available ? RauchfreiDesign.forest : RauchfreiDesign.accent)
                .frame(width: 44, height: 44)
                .background(status == .available ? RauchfreiDesign.trail : RauchfreiDesign.softAccent,
                            in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(reward.name).font(.headline)
                switch status {
                case .locked:
                    Label("Gesperrt", systemImage: "lock")
                    if let due = progress.dueDate(for: reward) {
                            Text(reward.minimumLevel > 1
                                ? "Ab \(dateLabel(due, progress: progress)) und Level \(reward.minimumLevel)"
                                : "Ab \(dateLabel(due, progress: progress))")
                            .font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        Text("Rauchfrei-Start noch offen").font(.subheadline).foregroundStyle(.secondary)
                    }
                case .available:
                    Label("Verfügbar", systemImage: "gift")
                    Button("Einlösen") { model.update { _ = $0.redeem(reward.id) } }
                        .buttonStyle(.borderedProminent)
                case .redeemed:
                    Label("Eingelöst", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
            Spacer()
            Menu {
                Button("Bearbeiten", systemImage: "pencil") { draft = reward }
                Button("Löschen", systemImage: "trash", role: .destructive) { pendingDelete = reward }
            } label: {
                Label("Aktionen für \(reward.name)", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(.vertical, 3)
        .listRowBackground(RauchfreiDesign.surface)
    }

    private func dateLabel(_ date: Date, progress: QuitProgress) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted,
                                        locale: Locale(identifier: "de_DE"), calendar: progress.calendar,
                                        timeZone: progress.calendar.timeZone))
    }

    private func save(_ reward: Reward) -> Bool {
        model.update { progress in
            if let index = progress.rewards.firstIndex(where: { $0.id == reward.id }) {
                progress.rewards[index] = reward
            } else {
                progress.rewards.append(reward)
            }
        }
    }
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
                Picker("Zeitraum", selection: $draft.period) {
                    ForEach(RewardPeriod.allCases) { period in Text(period.label).tag(period) }
                }
                .disabled(draft.redeemedAt != nil)
                .onChange(of: draft.period) { old, new in
                    if draft.minimumLevel == old.suggestedLevel { draft.minimumLevel = new.suggestedLevel }
                }
                Toggle("Mindestlevel festlegen", isOn: Binding(
                    get: { draft.minimumLevel > 1 },
                    set: { draft.minimumLevel = $0 ? draft.period.suggestedLevel : 1 }
                ))
                    .disabled(draft.redeemedAt != nil)
                if draft.minimumLevel > 1 {
                    Stepper("Mindestlevel: \(draft.minimumLevel)", value: $draft.minimumLevel, in: 2...999)
                        .disabled(draft.redeemedAt != nil)
                }
                if saveFailed { Text("Nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle("Belohnung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if onSave(draft) { dismiss() } else { saveFailed = true }
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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