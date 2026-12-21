import SwiftUI

@MainActor @Observable
final class AppProgress {
    private(set) var progress: QuitProgress?
    private var store: LocalProgressStore?
    var errorMessage: String?
    var pendingRewardCelebrations: [Reward] = []

    init() { reload() }

    func reload() {
#if DEBUG
        if ProcessInfo.processInfo.environment["P01_SCREENSHOT_MODE"] == "1" {
            progress = Self.screenshotProgress
            pendingRewardCelebrations = []
            return
        }
#endif
        do {
            let store = try LocalProgressStore.applicationStore()
            self.store = store
            if var saved = try store.load() {
                let hadLegacyRewards = saved.rewards.contains { $0.kind == .legacy }
                saved.rewards.removeAll { $0.kind == .legacy }
                let initializedAchievementTracking = saved.ensureAchievementTrackingStart()
                let addedMilestones = saved.ensureMilestoneRewards()
                let initializedRewardStarts = saved.ensureSituationRewardStarts()
                if hadLegacyRewards || initializedAchievementTracking || addedMilestones || initializedRewardStarts {
                    try store.save(saved)
                }
                progress = saved
                pendingRewardCelebrations = saved.uncelebratedRewards()
            } else {
                let initial = QuitProgress()
                try store.save(initial)
                progress = initial
            }
        } catch {
            progress = nil
            errorMessage = "Deine Daten konnten nicht geöffnet werden. Entsperre gegebenenfalls das Gerät und versuche es erneut."
        }
    }

    func refreshRewardCelebrations(now: Date = .now) {
        guard var draft = progress else { return }
        let added = draft.ensureMilestoneRewards()
        let newly = draft.uncelebratedRewards(now: now).filter { reward in
            !pendingRewardCelebrations.contains(where: { $0.id == reward.id })
        }
        pendingRewardCelebrations.append(contentsOf: newly)
        if added, let store {
            do {
                try store.save(draft)
                progress = draft
            } catch {
                errorMessage = "Neue Zeitbelohnungen konnten nicht gespeichert werden."
            }
        }
    }

    func celebrate(_ rewards: [Reward]) {
        let IDs = rewards.map(\.id)
        if update({ $0.markRewardsCelebrated(IDs) }) {
            pendingRewardCelebrations.removeAll { IDs.contains($0.id) }
        }
    }

    @discardableResult
    func update(_ change: (inout QuitProgress) -> Void) -> Bool {
        guard var draft = progress, let store else { return false }
        let previouslyUnlocked = Set(draft.uncelebratedRewards().map(\.id))
        change(&draft)
        _ = draft.ensureMilestoneRewards()
        _ = draft.ensureSituationRewardStarts()
        let newlyUnlocked = draft.uncelebratedRewards().filter { !previouslyUnlocked.contains($0.id) }
        do {
            try store.save(draft)
            progress = draft
            for reward in newlyUnlocked where !pendingRewardCelebrations.contains(where: { $0.id == reward.id }) {
                pendingRewardCelebrations.append(reward)
            }
            return true
        } catch {
            errorMessage = "Die Änderung wurde nicht gespeichert. Deine bisherigen Daten bleiben erhalten."
            return false
        }
    }

    func reset() -> Bool {
        update { $0 = QuitProgress() }
    }

#if DEBUG
    private static var screenshotProgress: QuitProgress {
        let now = Date.now
        var progress = QuitProgress()
        let start = Calendar.current.startOfDay(for: now.addingTimeInterval(-195 * 86_400))
        progress.streakStartedAt = start
        progress.achievementTrackingStartedAt = start
        progress.acknowledgedAchievements = Set(Achievement.allCases)
        progress.milestoneNotificationsEnabled = false
        progress.consumption = FormerConsumption(product: .cigarettes, unitsPerDay: 12,
                                                  unitsPerPurchase: 20, purchasePrice: 8.5)

        let coffee = Situation(name: "Kaffeepause", goal: 5)
        let afterWork = Situation(name: "Feierabend", goal: 3)
        let evening = Situation(name: "Abends auswärts", goal: 2)
        progress.situations = [coffee, afterWork, evening]
        progress.aids = [
            Aid(name: "Wasser trinken", icon: .drop),
            Aid(name: "Kurz rausgehen", icon: .walk),
            Aid(name: "Tief atmen", icon: .wind),
            Aid(name: "Freund anrufen", icon: .phone)
        ]

        progress.completions = (0..<12).map { index in
            let situation = index < 6 ? coffee : afterWork
            let points = index < 5 ? 5 : index < 8 ? 4 : 3
            return Completion(situationID: situation.id,
                              date: now.addingTimeInterval(-Double(28 - index * 2) * 86_400),
                              points: points,
                              aidID: progress.aids[index % progress.aids.count].id,
                              nextDifficulty: points)
        }

        let cinema = Reward(name: "Kinoabend", kind: .situation,
                            requirements: [RewardRequirement(difficulty: 5, count: 5)],
                            createdAt: now.addingTimeInterval(-30 * 86_400))
        let weekend = Reward(name: "Ausflug ans Wasser", kind: .situation,
                             requirements: [RewardRequirement(difficulty: 4, count: 6)],
                             createdAt: now.addingTimeInterval(-14 * 86_400))
        progress.rewards = [cinema, weekend]
        _ = progress.ensureMilestoneRewards()
        if let index = progress.rewards.firstIndex(where: { $0.milestone == .firstDay }) {
            progress.rewards[index].name = "Gutes Buch"
        }
        if let index = progress.rewards.firstIndex(where: { $0.milestone == .firstWeek }) {
            progress.rewards[index].name = "Langer Brunch"
        }
        progress.celebratedRewardIDs = Set(progress.uncelebratedRewards(now: now).map(\.id))
        return progress
    }
#endif
}

@main
struct RauchfreiApp: App {
    private enum Page { case overview, situations, aids, rewards, body }

    private struct MilestoneSchedule: Equatable {
        let phase: ScenePhase
        let start: Date?
        let enabled: Bool
    }

    @State private var model = AppProgress()
    @State private var selectedPage: Page = .overview
    @State private var newAchievements: [Achievement] = []
    @State private var showAchievements = false
    @State private var openStart = false
    @State private var showConfiguration = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if model.progress != nil {
                    TabView(selection: $selectedPage) {
                        SituationsView(model: model, isSelected: selectedPage == .overview, overview: OverviewHeader(model: model, onStart: {
                            openStart = true
                            showConfiguration = true
                        }, onSituations: { selectedPage = .situations }, onAids: { selectedPage = .aids },
                           onRewards: { selectedPage = .rewards }, onBody: { selectedPage = .body },
                           onConfigure: { showConfiguration = true }, showProgress: $showAchievements))
                            .tabItem { Label("Übersicht", systemImage: "house") }
                            .tag(Page.overview)
                        SituationsView(model: model, isSelected: selectedPage == .situations)
                            .tabItem { Label("Situationen", systemImage: "flag") }
                            .tag(Page.situations)
                        AidsView(model: model)
                            .tabItem { Label("Hilfsmittel", systemImage: "hand.raised") }
                            .tag(Page.aids)
                        RewardsView(model: model)
                            .tabItem { Label("Belohnungen", systemImage: "gift") }
                            .tag(Page.rewards)
                        NavigationStack { QuitHealthView(model: model) }
                            .tabItem { Label("Mein Körper", systemImage: "heart.text.square") }
                            .tag(Page.body)
                    }
                    .tint(RauchfreiDesign.accent)
                } else {
                    ContentUnavailableView {
                        Label("Daten nicht verfügbar", systemImage: "exclamationmark.lock")
                    } actions: {
                        Button("Erneut versuchen") { model.reload() }
                    }
                }
            }
            .sheet(isPresented: $showAchievements) { JourneyProgressView(model: model) }
            .sheet(isPresented: $showConfiguration, onDismiss: { openStart = false }) {
                ConfigurationView(model: model, openStart: $openStart)
            }
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                if model.progress == nil { model.reload() }
                model.refreshRewardCelebrations()
                newAchievements = model.progress?.newAchievements(at: .now) ?? []
            }
            .task(id: scenePhase) {
                while scenePhase == .active, !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(60)) } catch { return }
                    model.refreshRewardCelebrations()
                }
            }
            .onChange(of: model.progress?.streakStartedAt) { _, _ in newAchievements = [] }
            .task(id: MilestoneSchedule(phase: scenePhase, start: model.progress?.streakStartedAt,
                                        enabled: model.progress?.milestoneNotificationsEnabled == true)) {
                guard scenePhase == .active else { return }
                await MilestoneNotifications.sync(for: model.progress)
            }
            .overlay {
                if let reward = model.pendingRewardCelebrations.first {
                    RewardCelebration(reward: reward) {
                        model.celebrate([reward])
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if !newAchievements.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Neue Auszeichnungen", systemImage: "medal.fill").font(.headline)
                        Text(newAchievements.prefix(3).map { $0.details.label }.joined(separator: ", "))
                        if newAchievements.count > 3 {
                            Text("+ \(newAchievements.count - 3) weitere").foregroundStyle(.secondary)
                        }
                        HStack {
                            Button("Ansehen") {
                                dismissAchievements()
                                selectedPage = .overview
                                showAchievements = true
                            }
                            Spacer()
                            Button("Schließen", systemImage: "xmark", action: dismissAchievements)
                                .labelStyle(.iconOnly)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    .font(.subheadline)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial)
                }
            }
            .alert("Lokaler Speicher", isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
    }

    private func dismissAchievements() {
        if model.update({ $0.acknowledge(newAchievements) }) { newAchievements = [] }
    }
}