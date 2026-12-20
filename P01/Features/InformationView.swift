import SwiftUI
import UserNotifications

struct ConfigurationView: View {
    private enum StartAction: Hashable, Identifiable {
        case first, restart, consumption
        var id: Self { self }
    }

    let model: AppProgress
    @Binding var openStart: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var startAction: StartAction?
    @State private var didRestart = false
    @State private var requestingNotifications = false
    @State private var notificationsBlocked = false
    @State private var notificationError = false

    var body: some View {
        NavigationStack {
            if let progress = model.progress {
                    List {
                        Section("Rauchfrei-Serie") {
                            if let start = progress.streakStartedAt {
                                LabeledContent("Rauchfrei seit") {
                                    Text(start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted,
                                        locale: Locale(identifier: "de_DE"), calendar: progress.calendar,
                                        timeZone: progress.calendar.timeZone)))
                                }
                                Button(progress.consumption == nil ? "Verbrauch nachtragen" : "Verbrauch und Kosten bearbeiten") {
                                    startAction = .consumption
                                }
                            } else {
                                Button("Rauchfrei-Serie starten", systemImage: "flag") { startAction = .first }
                            }
                        }
                        Section("Mitteilungen") {
                            Toggle("Meilenstein-Mitteilungen", isOn: Binding(
                                get: { progress.milestoneNotificationsEnabled == true && !notificationsBlocked },
                                set: setNotifications
                            ))
                            .disabled(requestingNotifications || notificationsBlocked)
                            if notificationsBlocked {
                                Button("iOS-Mitteilungseinstellungen öffnen") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                                }
                            }
                            if notificationError { Text("Mitteilungen konnten nicht aktiviert werden.") }
                        }
                        if progress.streakStartedAt != nil {
                            Section {
                                Button("Neu starten", systemImage: "arrow.clockwise") { startAction = .restart }
                                if didRestart { Text("Dein neuer Start steht. Ein Schritt nach dem anderen.") }
                            }
                        }
                        Section {
                            NavigationLink("Datenschutz") { PrivacyView(model: model) }
                                .accessibilityIdentifier("configurationPrivacy")
                        }
                    }
                    .rauchfreiList()
                    .navigationTitle("Konfiguration")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } }
                    }
            }
        }
        .onChange(of: openStart, initial: true) { _, open in
            guard open else { return }
            openStart = false
            if model.progress?.streakStartedAt == nil { startAction = .first }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            if !Task.isCancelled { notificationsBlocked = settings.authorizationStatus == .denied }
        }
        .sheet(item: $startAction) { action in
            if let progress = model.progress {
                StartDateEditor(calendar: progress.calendar, isRestart: action == .restart,
                                editsConsumptionOnly: action == .consumption, previous: progress.consumption) { date, consumption in
                    saveStart(date, consumption: consumption, action: action)
                }
            }
        }
    }

    private func saveStart(_ date: Date, consumption: FormerConsumption, action: StartAction) -> Bool {
        if action == .consumption { return model.update { $0.consumption = consumption } }
        let now = Date.now
        guard date <= now, let progress = model.progress,
              action == .restart || progress.streakStartedAt == nil else { return false }
        let saved = model.update {
            if action == .restart {
                $0.restartProgress(on: date, consumption: consumption, now: now)
            } else {
                $0.startStreak(on: date, consumption: consumption, now: now)
            }
        }
        if saved && action == .restart { didRestart = true }
        return saved
    }

    private func setNotifications(_ enabled: Bool) {
        if !enabled {
            model.update { $0.milestoneNotificationsEnabled = false }
            return
        }
        requestingNotifications = true
        notificationError = false
        Task {
            defer { requestingNotifications = false }
            do {
                let center = UNUserNotificationCenter.current()
                let allowed = try await center.requestAuthorization(options: [.alert, .sound])
                notificationsBlocked = !allowed
                if allowed { model.update { $0.milestoneNotificationsEnabled = true } }
            } catch {
                notificationError = true
            }
        }
    }
}