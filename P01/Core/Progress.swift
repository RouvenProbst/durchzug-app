import Foundation

struct Situation: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var goal: Int?
    var archived = false
    var icon: AidIcon?
    var startDifficulty = 5

    init(id: UUID = UUID(), name: String, goal: Int?, archived: Bool = false,
         icon: AidIcon? = nil, startDifficulty: Int = 5) {
        self.id = id
        self.name = name
        self.goal = goal
        self.archived = archived
        self.icon = icon
        self.startDifficulty = min(5, max(1, startDifficulty))
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        goal = try values.decodeIfPresent(Int.self, forKey: .goal)
        archived = try values.decodeIfPresent(Bool.self, forKey: .archived) ?? false
        icon = try values.decodeIfPresent(AidIcon.self, forKey: .icon)
        startDifficulty = min(5, max(1, try values.decodeIfPresent(Int.self, forKey: .startDifficulty) ?? 5))
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, goal, archived, icon, startDifficulty
    }

    func difficulty(after successes: Int) -> Int {
        guard let goal, goal > 0 else { return startDifficulty }
        return max(1, startDifficulty - successes / goal)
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

enum RewardKind: String, Codable { case situation, milestone, legacy }

struct RewardRequirement: Codable, Identifiable, Equatable {
    var id = UUID()
    var difficulty: Int
    var count: Int
}

struct Reward: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var kind: RewardKind
    var requirements: [RewardRequirement]
    var milestone: HealthMilestone?
    var createdAt: Date?
    var redeemedAt: Date?

    var displayName: String {
        if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return name }
        return milestone.map { "Belohnung · \($0.title)" } ?? "Neue Belohnung"
    }

    init(id: UUID = UUID(), name: String, kind: RewardKind = .situation,
         requirements: [RewardRequirement] = [], milestone: HealthMilestone? = nil,
         createdAt: Date? = nil, redeemedAt: Date? = nil) {
        self.id = id
        self.name = name
        self.kind = kind
        self.requirements = requirements
        self.milestone = milestone
        self.createdAt = createdAt
        self.redeemedAt = redeemedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        kind = try container.decodeIfPresent(RewardKind.self, forKey: .kind) ?? .legacy
        requirements = try container.decodeIfPresent([RewardRequirement].self, forKey: .requirements) ?? []
        milestone = try container.decodeIfPresent(HealthMilestone.self, forKey: .milestone)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        redeemedAt = try container.decodeIfPresent(Date.self, forKey: .redeemedAt)
    }
}

enum RewardStatus: Equatable { case locked, available, reached, redeemed }

struct SmokingEvent: Codable, Identifiable, Equatable {
    var id = UUID()
    let date: Date
}

struct QuitProgress: Codable, Equatable {
    let version: Int
    var timeZoneID: String
    var streakStartedAt: Date?
    var achievementTrackingStartedAt: Date?
    var consumption: FormerConsumption?
    var acknowledgedAchievements: Set<Achievement>?
    var milestoneNotificationsEnabled: Bool?
    var situations: [Situation] = []
    var aids: [Aid] = []
    var completions: [Completion] = []
    var rewards: [Reward] = []
    var celebratedRewardIDs: Set<UUID> = []
    var smokingEvents: [SmokingEvent] = []

    init(timeZone: TimeZone = .current) {
        version = 1
        timeZoneID = timeZone.identifier
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = try values.decode(Int.self, forKey: .version)
        timeZoneID = try values.decode(String.self, forKey: .timeZoneID)
        streakStartedAt = try values.decodeIfPresent(Date.self, forKey: .streakStartedAt)
        achievementTrackingStartedAt = try values.decodeIfPresent(Date.self, forKey: .achievementTrackingStartedAt)
        consumption = try values.decodeIfPresent(FormerConsumption.self, forKey: .consumption)
        acknowledgedAchievements = try values.decodeIfPresent(Set<Achievement>.self, forKey: .acknowledgedAchievements)
        milestoneNotificationsEnabled = try values.decodeIfPresent(Bool.self, forKey: .milestoneNotificationsEnabled)
        situations = try values.decode([Situation].self, forKey: .situations)
        aids = try values.decode([Aid].self, forKey: .aids)
        completions = try values.decode([Completion].self, forKey: .completions)
        rewards = try values.decode([Reward].self, forKey: .rewards)
        celebratedRewardIDs = try values.decodeIfPresent(Set<UUID>.self, forKey: .celebratedRewardIDs) ?? []
        smokingEvents = try values.decodeIfPresent([SmokingEvent].self, forKey: .smokingEvents) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case version, timeZoneID, streakStartedAt, achievementTrackingStartedAt, consumption, acknowledgedAchievements
        case milestoneNotificationsEnabled, situations, aids, completions, rewards, celebratedRewardIDs, smokingEvents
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
        let due = achievement.dueDate(from: streakStartedAt, calendar: calendar)
        guard now >= due else { return false }
        return achievementTrackingStartedAt.map { due > $0 } ?? true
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
            guard achievementTrackingStartedAt.map({ date > $0 }) ?? true else { return nil }
            let days = calendar.dateComponents([.day], from: start, to: date).day ?? 0
            let week = (days + 6) / 7
            return (3...weeks).contains(week) ? week : nil
        })
        let eligibleWeeks = (3...weeks).filter { week in
            guard let date = calendar.date(byAdding: .day, value: week * 7, to: start) else { return false }
            return achievementTrackingStartedAt.map { date > $0 } ?? true
        }
        return 5 * eligibleWeeks.filter { !milestoneWeeks.contains($0) }.count
    }

    func level(at now: Date = .now) -> Int { LevelProgress(points: points(at: now)).level }

    func count(for situation: Situation) -> Int {
        completions.lazy.filter { $0.situationID == situation.id }.count
    }

    mutating func recordSmokingEvent(now: Date = .now) {
        smokingEvents.append(SmokingEvent(date: now))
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
        var saved = situation
        saved.startDifficulty = min(5, max(1, saved.startDifficulty))
        guard let index = situations.firstIndex(where: { $0.id == saved.id }) else {
            situations.append(saved)
            return
        }
        let history = completions.filter { $0.situationID == saved.id }
        if let last = completions.lastIndex(where: { $0.situationID == saved.id }), completions[last].nextDifficulty == nil {
            completions[last].nextDifficulty = situations[index].round(in: history).difficulty
        }
        situations[index] = saved
    }

    mutating func moveSituations(from source: IndexSet, to destination: Int, archived: Bool) {
        Self.moveSubset(&situations, from: source, to: destination) { $0.archived == archived }
    }

    mutating func moveAids(from source: IndexSet, to destination: Int) {
        aids = Self.moved(aids, from: source, to: destination)
    }

    mutating func moveRewards(from source: IndexSet, to destination: Int, in visibleIDs: Set<UUID>) {
        Self.moveSubset(&rewards, from: source, to: destination) { visibleIDs.contains($0.id) }
    }

    private static func moveSubset<Element>(
        _ elements: inout [Element],
        from source: IndexSet,
        to destination: Int,
        matching: (Element) -> Bool
    ) {
        let visible = moved(elements.filter(matching), from: source, to: destination)
        var iterator = visible.makeIterator()
        elements = elements.map { element in
            matching(element) ? (iterator.next() ?? element) : element
        }
    }

    private static func moved<Element>(_ elements: [Element], from source: IndexSet, to destination: Int) -> [Element] {
        let validSource = source.filter(elements.indices.contains)
        guard !validSource.isEmpty else { return elements }
        let movedElements = validSource.map { elements[$0] }
        var result = elements.enumerated().compactMap { validSource.contains($0.offset) ? nil : $0.element }
        let adjustedDestination = destination - validSource.filter { $0 < destination }.count
        let insertion = min(max(0, adjustedDestination), result.count)
        result.insert(contentsOf: movedElements, at: insertion)
        return result
    }

    @discardableResult
    mutating func startStreak(on date: Date, consumption: FormerConsumption? = nil, now: Date = .now) -> Bool {
        guard streakStartedAt == nil, date <= now, consumption?.isValid != false else { return false }
        streakStartedAt = calendar.startOfDay(for: date)
        achievementTrackingStartedAt = now
        self.consumption = consumption
        _ = ensureMilestoneRewards()
        return true
    }

    @discardableResult
    mutating func restartProgress(on date: Date, consumption: FormerConsumption? = nil, now: Date = .now) -> Bool {
        guard date <= now, consumption?.isValid != false else { return false }
        streakStartedAt = calendar.startOfDay(for: date)
        achievementTrackingStartedAt = now
        self.consumption = consumption
        acknowledgedAchievements = nil
        completions.removeAll()
        for index in rewards.indices {
            rewards[index].redeemedAt = nil
            if rewards[index].kind == .situation {
                rewards[index].createdAt = now
            }
        }
        celebratedRewardIDs.removeAll()
        _ = ensureMilestoneRewards()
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

    func completionCount(difficulty: Int) -> Int {
        completions.lazy.filter { $0.points == difficulty }.count
    }

    func completionCount(difficulty: Int, for reward: Reward) -> Int {
        guard let start = reward.createdAt ?? rewards.first(where: { $0.id == reward.id })?.createdAt else { return 0 }
        return completions.lazy.filter { $0.points == difficulty && $0.date >= start }.count
    }

    func progress(for reward: Reward, now: Date = .now) -> (earned: Int, target: Int) {
        guard reward.kind == .situation else { return (0, 1) }
        let target = max(1, reward.requirements.reduce(0) { $0 + max(1, $1.count) })
        let earned = reward.requirements.reduce(0) { total, requirement in
            total + min(completionCount(difficulty: requirement.difficulty, for: reward), max(1, requirement.count))
        }
        return (earned, target)
    }

    func healthMilestoneReached(_ milestone: HealthMilestone, now: Date = .now) -> Bool {
        guard let start = streakStartedAt,
              let due = calendar.date(byAdding: .day, value: milestone.day, to: start) else { return false }
        return now >= due
    }

    func status(of reward: Reward, now: Date = .now) -> RewardStatus {
        if reward.redeemedAt != nil { return .redeemed }
        let unlocked: Bool
        switch reward.kind {
        case .situation:
            unlocked = !reward.requirements.isEmpty && reward.requirements.allSatisfy {
                completionCount(difficulty: $0.difficulty, for: reward) >= max(1, $0.count)
            }
        case .milestone:
            unlocked = reward.milestone.map { healthMilestoneReached($0, now: now) } ?? false
            if unlocked && reward.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return .reached
            }
        case .legacy:
            unlocked = false
        }
        return unlocked ? .available : .locked
    }

    func uncelebratedRewards(now: Date = .now) -> [Reward] {
        rewards.filter { $0.kind != .legacy && status(of: $0, now: now) == .available &&
            !celebratedRewardIDs.contains($0.id) }
    }

    @discardableResult
    mutating func ensureAchievementTrackingStart(now: Date = .now) -> Bool {
        guard streakStartedAt != nil, achievementTrackingStartedAt == nil else { return false }
        achievementTrackingStartedAt = now
        acknowledgedAchievements = []
        return true
    }

    @discardableResult
    mutating func ensureMilestoneRewards() -> Bool {
        let relevant = HealthMilestone.timeline(for: consumption?.product)
        let before = rewards
        rewards.removeAll { reward in
            guard reward.kind == .milestone, reward.redeemedAt == nil,
                  let milestone = reward.milestone else { return false }
            return !relevant.contains(milestone)
        }
        let existing = Set(rewards.compactMap(\.milestone))
        let additions = relevant.filter { !existing.contains($0) }.map {
            Reward(name: "", kind: .milestone, milestone: $0)
        }
        rewards.append(contentsOf: additions)
        return before != rewards
    }

    @discardableResult
    mutating func ensureSituationRewardStarts(now: Date = .now) -> Bool {
        var changed = false
        for index in rewards.indices where rewards[index].kind == .situation && rewards[index].createdAt == nil {
            rewards[index].createdAt = now
            changed = true
        }
        return changed
    }

    @discardableResult
    mutating func saveReward(_ reward: Reward, now: Date = .now) -> Bool {
        guard reward.kind != .legacy else { return false }
        var saved = reward
        if saved.kind == .situation {
            let existing = rewards.first(where: { $0.id == saved.id })
            saved.createdAt = existing?.createdAt ?? now
            var seen = Set<Int>()
            saved.requirements = saved.requirements.compactMap { requirement -> RewardRequirement? in
                let difficulty = min(5, max(1, requirement.difficulty))
                guard seen.insert(difficulty).inserted else { return nil }
                return RewardRequirement(id: requirement.id, difficulty: difficulty, count: max(1, requirement.count))
            }
            guard !saved.requirements.isEmpty else { return false }
            saved.milestone = nil
        } else {
            guard let milestone = saved.milestone else { return false }
            saved.requirements = []
            if let duplicate = rewards.first(where: { $0.id != saved.id && $0.milestone == milestone }) {
                saved.id = duplicate.id
            }
        }
        if let index = rewards.firstIndex(where: { $0.id == saved.id }) {
            rewards[index] = saved
        } else {
            rewards.append(saved)
        }
        return true
    }

    mutating func markRewardsCelebrated(_ rewardIDs: [UUID]) {
        celebratedRewardIDs.formUnion(rewardIDs)
    }

    mutating func redeem(_ id: UUID, now: Date = .now) -> Bool {
        guard let index = rewards.firstIndex(where: { $0.id == id }),
              status(of: rewards[index], now: now) == .available else { return false }
        rewards[index].redeemedAt = now
        return true
    }
}