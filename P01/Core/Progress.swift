import Foundation

struct Situation: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var goal: Int?
    var archived = false
    var icon: AidIcon?

    func difficulty(after successes: Int) -> Int {
        guard let goal, goal > 0 else { return 5 }
        return max(1, 5 - successes / goal)
    }

    func round(in history: [Completion]) -> SituationRound {
        let difficulty = history.last?.nextDifficulty ?? difficulty(after: history.count)
        return SituationRound(difficulty: difficulty,
                              successes: history.filter { $0.points == difficulty }.count,
                              total: history.count)
    }
}

struct SituationRound {
    let difficulty: Int
    let successes: Int
    let total: Int
}

enum AidIcon: String, Codable, CaseIterable, Identifiable {
    case wind, walk = "figure.walk", cup = "cup.and.saucer", drop, phone, music = "music.note", leaf, heart

    var id: Self { self }

    var label: String {
        switch self {
        case .wind: return "Atmen"
        case .walk: return "Spaziergang"
        case .cup: return "Tasse"
        case .drop: return "Wasser"
        case .phone: return "Anruf"
        case .music: return "Musik"
        case .leaf: return "Blatt"
        case .heart: return "Herz"
        }
    }
}

struct Aid: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var icon: AidIcon
}

struct Completion: Codable, Identifiable, Equatable {
    var id = UUID()
    var situationID: UUID
    var date: Date
    var points: Int
    var aidID: UUID?
    var nextDifficulty: Int?
}

enum RewardPeriod: String, Codable, CaseIterable, Identifiable {
    case week, month, halfYear, year

    var id: Self { self }

    var suggestedLevel: Int {
        switch self {
        case .week: return 5
        case .month: return 8
        case .halfYear: return 15
        case .year: return 20
        }
    }

    var label: String {
        switch self {
        case .week: return "Woche"
        case .month: return "Monat"
        case .halfYear: return "Halbjahr"
        case .year: return "Jahr"
        }
    }

    func dueDate(from start: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: start)
        if self == .week {
            return calendar.date(byAdding: .day, value: 7, to: start) ?? .distantFuture
        }
        let months = self == .month ? 1 : self == .halfYear ? 6 : 12
        return calendar.date(byAdding: .month, value: months, to: start) ?? .distantFuture
    }
}

enum Achievement: String, CaseIterable, Identifiable, Codable {
    case day1, day2, day3, day4, day5, day6, weekend, week1, week2
    case month1, month2, month3, month6, year1

    var id: Self { self }

    var details: (label: String, points: Int) {
        switch self {
        case .day1: return ("1 Tag", 5)
        case .day2: return ("2 Tage", 6)
        case .day3: return ("3 Tage", 7)
        case .day4: return ("4 Tage", 8)
        case .day5: return ("5 Tage", 9)
        case .day6: return ("6 Tage", 10)
        case .weekend: return ("1 Wochenende", 10)
        case .week1: return ("1 Woche", 15)
        case .week2: return ("2 Wochen", 25)
        case .month1: return ("1 Monat", 40)
        case .month2: return ("2 Monate", 55)
        case .month3: return ("3 Monate", 75)
        case .month6: return ("6 Monate", 125)
        case .year1: return ("1 Jahr", 200)
        }
    }

    func dueDate(from start: Date, calendar: Calendar) -> Date {
        let component: Calendar.Component
        let amount: Int
        switch self {
        case .day1: (component, amount) = (.day, 1)
        case .day2: (component, amount) = (.day, 2)
        case .day3: (component, amount) = (.day, 3)
        case .day4: (component, amount) = (.day, 4)
        case .day5: (component, amount) = (.day, 5)
        case .day6: (component, amount) = (.day, 6)
        case .week1: (component, amount) = (.day, 7)
        case .week2: (component, amount) = (.day, 14)
        case .month1: (component, amount) = (.month, 1)
        case .month2: (component, amount) = (.month, 2)
        case .month3: (component, amount) = (.month, 3)
        case .month6: (component, amount) = (.month, 6)
        case .year1: (component, amount) = (.month, 12)
        case .weekend:
            let day = calendar.startOfDay(for: start)
            let daysToSaturday = (7 - calendar.component(.weekday, from: day)) % 7
            let startsMidWeekend = daysToSaturday == 0 && start > day
            return calendar.date(byAdding: .day, value: daysToSaturday + (startsMidWeekend ? 9 : 2), to: day) ?? .distantFuture
        }
        return calendar.date(byAdding: component, value: amount, to: start) ?? .distantFuture
    }
}

struct Reward: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var period: RewardPeriod
    var minimumLevel: Int
    var redeemedAt: Date?
}

enum RewardStatus: Equatable { case locked, available, redeemed }

struct QuitProgress: Codable, Equatable {
    let version: Int
    var timeZoneID: String
    var streakStartedAt: Date?
    var consumption: FormerConsumption?
    var acknowledgedAchievements: Set<Achievement>?
    var milestoneNotificationsEnabled: Bool?
    var situations: [Situation] = []
    var aids: [Aid] = []
    var completions: [Completion] = []
    var rewards: [Reward] = []

    init(timeZone: TimeZone = .current) {
        version = 1
        timeZoneID = timeZone.identifier
    }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneID) ?? .gmt
        return calendar
    }

    var completionCounts: [UUID: Int] {
        completions.reduce(into: [:]) { $0[$1.situationID, default: 0] += 1 }
    }

    var aidUsageCounts: [UUID: Int] {
        completions.reduce(into: [:]) { counts, completion in
            if let id = completion.aidID { counts[id, default: 0] += 1 }
        }
    }

    func hasEarned(_ achievement: Achievement, now: Date) -> Bool {
        guard let streakStartedAt else { return false }
        return now >= achievement.dueDate(from: streakStartedAt, calendar: calendar)
    }

    func upcomingMilestones(at now: Date) -> [(achievement: Achievement, date: Date)] {
        guard let start = streakStartedAt else { return [] }
        return Achievement.allCases.compactMap { achievement in
            let date = achievement.dueDate(from: start, calendar: calendar)
            return date > now ? (achievement, date) : nil
        }.sorted { $0.date < $1.date }
    }

    func newAchievements(at now: Date) -> [Achievement] {
        Achievement.allCases.filter { hasEarned($0, now: now) && acknowledgedAchievements?.contains($0) != true }
    }

    mutating func acknowledge(_ achievements: [Achievement], now: Date = .now) {
        acknowledgedAchievements = (acknowledgedAchievements ?? []).union(achievements.filter { hasEarned($0, now: now) })
    }

    func points(at now: Date = .now) -> Int {
        let bonus = Achievement.allCases.reduce(0) { total, achievement in
            total + (hasEarned(achievement, now: now) ? achievement.details.points : 0)
        }
        return completions.reduce(bonus + routineBonus(at: now)) { $0 + $1.points }
    }

    func daysRauchfrei(at now: Date) -> Int {
        guard let start = streakStartedAt, now >= start else { return 0 }
        return calendar.dateComponents([.day], from: start, to: now).day ?? 0
    }

    func routineBonus(at now: Date) -> Int {
        let weeks = daysRauchfrei(at: now) / 7
        guard let start = streakStartedAt, weeks > 2 else { return 0 }
        let milestoneWeeks = Set(Achievement.allCases.compactMap { achievement -> Int? in
            let date = achievement.dueDate(from: start, calendar: calendar)
            let days = calendar.dateComponents([.day], from: start, to: date).day ?? 0
            let week = (days + 6) / 7
            return (3...weeks).contains(week) ? week : nil
        })
        return 5 * (weeks - 2 - milestoneWeeks.count)
    }

    func level(at now: Date = .now) -> Int { LevelProgress(points: points(at: now)).level }

    func count(for situation: Situation) -> Int {
        completions.lazy.filter { $0.situationID == situation.id }.count
    }

    mutating func complete(_ situationID: UUID, aidID: UUID?, now: Date = .now) -> Completion? {
        guard let situation = situations.first(where: { $0.id == situationID && !$0.archived }),
              aidID == nil || aids.contains(where: { $0.id == aidID }) else { return nil }
            let round = situation.round(in: completions.filter { $0.situationID == situationID })
            let reachedGoal = situation.goal.map { round.successes + 1 >= $0 } ?? false
            let next = reachedGoal ? max(1, round.difficulty - 1) : round.difficulty
            let completion = Completion(situationID: situationID, date: now, points: round.difficulty,
                            aidID: aidID, nextDifficulty: next)
        completions.append(completion)
        return completion
    }

    mutating func saveSituation(_ situation: Situation) {
        guard let index = situations.firstIndex(where: { $0.id == situation.id }) else {
            situations.append(situation)
            return
        }
        let history = completions.filter { $0.situationID == situation.id }
        if let last = completions.lastIndex(where: { $0.situationID == situation.id }), completions[last].nextDifficulty == nil {
            completions[last].nextDifficulty = situations[index].round(in: history).difficulty
        }
        situations[index] = situation
    }

    @discardableResult
    mutating func startStreak(on date: Date, consumption: FormerConsumption? = nil, now: Date = .now) -> Bool {
        guard streakStartedAt == nil, date <= now, consumption?.isValid != false else { return false }
        streakStartedAt = calendar.startOfDay(for: date)
        self.consumption = consumption
        return true
    }

    @discardableResult
    mutating func restartProgress(on date: Date, consumption: FormerConsumption? = nil, now: Date = .now) -> Bool {
        guard date <= now, consumption?.isValid != false else { return false }
        streakStartedAt = calendar.startOfDay(for: date)
        self.consumption = consumption
        acknowledgedAchievements = nil
        completions.removeAll()
        for index in rewards.indices { rewards[index].redeemedAt = nil }
        return true
    }

    mutating func deleteSituation(_ id: UUID) {
        situations.removeAll { $0.id == id }
        completions.removeAll { $0.situationID == id }
    }

    mutating func deleteAid(_ id: UUID) {
        aids.removeAll { $0.id == id }
        for index in completions.indices where completions[index].aidID == id {
            completions[index].aidID = nil
        }
    }

    func dueDate(for reward: Reward) -> Date? {
        streakStartedAt.map { reward.period.dueDate(from: $0, calendar: calendar) }
    }

    func status(of reward: Reward, now: Date = .now) -> RewardStatus {
        if reward.redeemedAt != nil { return .redeemed }
        guard let dueDate = dueDate(for: reward), now >= dueDate else { return .locked }
        return level(at: now) >= reward.minimumLevel ? .available : .locked
    }

    mutating func redeem(_ id: UUID, now: Date = .now) -> Bool {
        guard let index = rewards.firstIndex(where: { $0.id == id }),
              status(of: rewards[index], now: now) == .available else { return false }
        rewards[index].redeemedAt = now
        return true
    }
}