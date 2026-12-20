import SwiftUI

enum OverviewDestination: Hashable { case privacy }

struct OverviewHeader: View {
    let model: AppProgress
    let onStart: () -> Void
    let onSituations: () -> Void
    let onAids: () -> Void
    let onRewards: () -> Void
    let onBody: () -> Void
    let onConfigure: () -> Void
    @Binding var showProgress: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
            if let progress = model.progress {
                VStack(spacing: 0) {
                    JourneySummary(progress: progress) {
                        if progress.streakStartedAt == nil { onStart() } else { showProgress = true }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                                  count: textSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                            Button(action: onSituations) { tile("Situationen", icon: "flag.fill") }
                            Button(action: onAids) { tile("Hilfsmittel", icon: "hand.raised.fill") }
                            Button(action: onRewards) { tile("Belohnungen", icon: "gift.fill") }
                            Button(action: onBody) { tile("Mein Körper", icon: "heart.text.square.fill") }
                                .accessibilityIdentifier("overviewBody")
                        }
                        .buttonStyle(.plain)
                        NavigationLink("Datenschutz", value: OverviewDestination.privacy)
                            .font(.footnote)
                            .padding(.vertical, 8)
                            .accessibilityIdentifier("overviewPrivacy")
                    }
                    .padding(16)
                }
                .background(RauchfreiDesign.canvas)
            }
    }

    private func tile(_ title: String, icon: String) -> some View {
        HStack(spacing: RauchfreiDesign.iconGap) {
            Image(systemName: icon).frame(width: 24)
                .foregroundStyle(RauchfreiDesign.accent).accessibilityHidden(true)
            Text(title).font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, RauchfreiDesign.iconGap)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(RauchfreiDesign.surface, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
    }
}

struct JourneyProgressView: View {
    let model: AppProgress
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let progress = model.progress {
                TimelineView(.everyMinute) { clock in
                    let now = max(clock.date, Date.now)
                    let points = progress.points(at: now)
                    let level = LevelProgress(points: points)
                    List {
                        Section("Fortschritt") {
                            LabeledContent("Level", value: "\(level.level)")
                            LabeledContent("Punkte gesamt", value: "\(points)")
                            ProgressView(value: Double(level.earned), total: Double(level.required)) {
                                Text("\(level.earned) von \(level.required) Punkten zum nächsten Level")
                            }
                            let days = progress.daysRauchfrei(at: now)
                            if let savings = progress.consumption?.estimatedSavings(after: days) {
                                LabeledContent("Geschätzte Ersparnis") { Text(savings, format: .currency(code: "EUR")) }
                            }
                            let bonus = progress.routineBonus(at: now)
                            if bonus > 0 { LabeledContent("Wochenbonus gesamt", value: "+\(bonus)") }
                            if let next = progress.upcomingMilestones(at: now).first {
                                LabeledContent("Nächster Meilenstein", value: next.achievement.details.label)
                            }
                        }
                        Section("Auszeichnungen") {
                            ForEach(Achievement.allCases) { achievement in
                                let earned = progress.hasEarned(achievement, now: now)
                                LabeledContent {
                                    Text("+\(achievement.details.points) Punkte")
                                } label: {
                                    Label(achievement.details.label, systemImage: earned ? "medal.fill" : "circle.dotted")
                                }
                                .accessibilityHint(earned ? "Erreicht" : "Noch nicht erreicht")
                            }
                        }
                    }
                    .rauchfreiList()
                }
                .navigationTitle("Mein Fortschritt")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } }
                }
            }
        }
    }
}