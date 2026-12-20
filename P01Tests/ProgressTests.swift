import Foundation
import XCTest
@testable import ProgressCore

final class ProgressTests: XCTestCase {
    func testHealthMilestonesDependOnElapsedDaysAndProduct() {
        XCTAssertFalse(HealthMilestone.circulation.isReached(after: 13))
        XCTAssertTrue(HealthMilestone.circulation.isReached(after: 14))
        XCTAssertEqual(HealthMilestone.timeline(for: .cigarettes), HealthMilestone.timeline(for: .rolled))
        for product in [TobaccoProduct.vape, .sticks, nil] {
            XCTAssertEqual(HealthMilestone.timeline(for: product), [.firstDay, .thirdDay, .firstWeek, .firstMonth])
        }
    }

    func testAidUsageCountsOnlyRecordedCompletionsWithThatAid() throws {
        var progress = QuitProgress()
        let situation = Situation(name: "Pause", goal: 2)
        let aid = Aid(name: "Wasser", icon: .drop)
        progress.situations = [situation]
        progress.aids = [aid]
        let completion = try XCTUnwrap(progress.complete(situation.id, aidID: aid.id))
        _ = progress.complete(situation.id, aidID: nil)
        XCTAssertEqual(progress.aidUsageCounts, [aid.id: 1])
        progress.completions.removeAll { $0.id == completion.id }
        XCTAssertTrue(progress.aidUsageCounts.isEmpty)
    }

    func testNewAchievementsAreAcknowledgedPerRunAndPersisted() throws {
        let start = Date(timeIntervalSince1970: 0)
        let secondDay = start + 2 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        XCTAssertTrue(progress.newAchievements(at: secondDay).isEmpty)
        XCTAssertTrue(progress.startStreak(on: start, now: start))
        XCTAssertEqual(progress.newAchievements(at: secondDay), [.day1, .day2])
        progress.acknowledge([.day1, .day3], now: secondDay)
        progress.milestoneNotificationsEnabled = true
        progress = try JSONDecoder().decode(QuitProgress.self, from: JSONEncoder().encode(progress))
        XCTAssertEqual(progress.newAchievements(at: secondDay + 86_400), [.day2, .day3])
        XCTAssertTrue(progress.restartProgress(on: start, now: secondDay))
        XCTAssertEqual(progress.newAchievements(at: secondDay), [.day1, .day2])
        XCTAssertEqual(progress.milestoneNotificationsEnabled, true)
    }

    func testNotificationDatesExcludeReachedMilestonesAndFollowNewStart() throws {
        let start = Date(timeIntervalSince1970: 0)
        let now = start + 2 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        XCTAssertTrue(progress.upcomingMilestones(at: now).isEmpty)
        XCTAssertTrue(progress.startStreak(on: start, now: start))
        let remaining = progress.upcomingMilestones(at: now)
        XCTAssertTrue(remaining.allSatisfy { $0.date > now })
        XCTAssertEqual(remaining.first?.achievement, .day3)
        XCTAssertEqual(remaining.map(\.date), remaining.map(\.date).sorted())
        XCTAssertTrue(progress.restartProgress(on: now, now: now))
        XCTAssertEqual(progress.upcomingMilestones(at: now).first?.achievement, .day1)
    }

    func testLevelCostsIncreaseAndStopAtForty() {
        XCTAssertEqual(LevelProgress(points: 9).earned, 9)
        XCTAssertEqual(LevelProgress(points: 10).required, 12)
        XCTAssertEqual(LevelProgress(points: 21).level, 2)
        XCTAssertEqual(LevelProgress(points: 22).level, 3)
        XCTAssertEqual(LevelProgress(points: 359).required, 38)
        XCTAssertEqual(LevelProgress(points: 360).level, 16)
        XCTAssertEqual(LevelProgress(points: 399).earned, 39)
        XCTAssertEqual(LevelProgress(points: 400).level, 17)
        XCTAssertEqual(LevelProgress(points: 400).required, 40)
    }

    func testRoutineBonusSkipsMilestoneWeeksAndContinuesAfterAYear() {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        progress.startStreak(on: start, now: start)
        XCTAssertEqual(progress.routineBonus(at: start + 14 * 86_400), 0)
        XCTAssertEqual(progress.routineBonus(at: start + 21 * 86_400), 5)
        XCTAssertEqual(progress.routineBonus(at: start + 28 * 86_400), 10)
        XCTAssertEqual(progress.routineBonus(at: start + 35 * 86_400), 10)
        let later = start + 400 * 86_400
        XCTAssertEqual(progress.points(at: later + 7 * 86_400) - progress.points(at: later), 5)
    }

    func testEstimatedSavingsForAllProductsAndFractionalVapeUse() {
        let examples: [(TobaccoProduct, Decimal, Int, Decimal, Decimal)] = [
            (.cigarettes, 10, 20, 8, 28), (.rolled, 10, 40, 12, 21),
            (.sticks, 12, 20, 8, Decimal(336) / 10), (.vape, Decimal(5) / 10, 1, 8, 28)
        ]
        for (product, count, units, price, expected) in examples {
            let entry = FormerConsumption(product: product, unitsPerDay: count, unitsPerPurchase: units, purchasePrice: price)
            XCTAssertEqual(entry.estimatedSavings(after: 7), expected)
            XCTAssertEqual(entry.estimatedSavings(after: 0), 0)
        }
        XCTAssertNil(FormerConsumption(product: .vape, unitsPerDay: 1, unitsPerPurchase: nil, purchasePrice: nil)
            .estimatedSavings(after: 7))
        XCTAssertFalse(FormerConsumption(product: .vape, unitsPerDay: 1, unitsPerPurchase: 0, purchasePrice: 8).isValid)
    }

    func testAchievementsAwardBonusesAtTheirDueDatesAndUnlockRewards() throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-30T00:00:00Z"))
        var progress = QuitProgress(timeZone: .gmt)
        let reward = Reward(name: "Buch", period: .week, minimumLevel: 4)
        let week = start + 7 * 86_400
        XCTAssertEqual(progress.points(at: week), 0)
        XCTAssertFalse(progress.startStreak(on: week + 1, now: week))
        XCTAssertTrue(progress.startStreak(on: start + 4_000, now: week))
        XCTAssertFalse(progress.startStreak(on: week, now: week))
        XCTAssertEqual(progress.streakStartedAt, start)
        XCTAssertEqual(progress.dueDate(for: reward), week)
        XCTAssertFalse(progress.hasEarned(.day1, now: start + 86_399))
        XCTAssertEqual(progress.points(at: start + 86_400), 5)
        XCTAssertEqual(progress.status(of: reward, now: week), .available)
        let year = Achievement.year1.dueDate(from: start, calendar: progress.calendar)
        let total = Achievement.allCases.reduce(0) { $0 + $1.details.points }
        XCTAssertEqual(progress.points(at: year - 1) - progress.routineBonus(at: year - 1), total - Achievement.year1.details.points)
        XCTAssertEqual(progress.points(at: year) - progress.routineBonus(at: year), total)
        XCTAssertEqual(progress.points(at: year + 1), progress.points(at: year))
    }

    func testWeekendRequiresBothFullDays() throws {
        let saturday = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-31T00:00:00Z"))
        let progress = QuitProgress(timeZone: .gmt)
        XCTAssertEqual(Achievement.weekend.dueDate(from: saturday, calendar: progress.calendar), saturday + 2 * 86_400)
        XCTAssertEqual(Achievement.weekend.dueDate(from: saturday + 1, calendar: progress.calendar), saturday + 9 * 86_400)
    }

    func testRestartClearsProgressButKeepsPersonalEntries() throws {
        let start = Date(timeIntervalSince1970: 0)
        let restart = start + 14 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2, archived: false)
        let aid = Aid(name: "Wasser", icon: .drop)
        let reward = Reward(name: "Buch", period: .week, minimumLevel: 2)
        progress.situations = [situation]
        progress.aids = [aid]
        progress.rewards = [reward]
        progress.startStreak(on: start, now: start)
        XCTAssertEqual(progress.complete(situation.id, aidID: aid.id, now: start)?.points, 5)
        XCTAssertTrue(progress.redeem(reward.id, now: restart))
        let beforeRestart = progress
        XCTAssertFalse(progress.restartProgress(on: restart + 1, now: restart))
        XCTAssertEqual(progress, beforeRestart)
        XCTAssertTrue(progress.restartProgress(on: restart, now: restart))
        XCTAssertEqual(progress.situations, [situation])
        XCTAssertEqual(progress.aids, [aid])
        XCTAssertEqual(progress.rewards, [reward])
        XCTAssertEqual(progress.streakStartedAt, restart)
        XCTAssertEqual(progress.points(at: restart), 0)
        XCTAssertEqual(progress.level(at: restart), 1)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil, now: restart)?.points, 5)
        XCTAssertTrue(progress.restartProgress(on: restart - 7 * 86_400, now: restart))
        XCTAssertTrue(progress.hasEarned(.week1, now: restart))
    }

    func testLegacyProgressRetainsOldPointsWithoutStartingAStreak() throws {
        let legacy = """
        {
          "version":1,"startDate":0,"timeZoneID":"GMT",
          "situations":[{"id":"00000000-0000-0000-0000-000000000001","name":"Pause","difficulty":2,"archived":false}],
          "aids":[],"rewards":[],
          "completions":[{"id":"00000000-0000-0000-0000-000000000002","situationID":"00000000-0000-0000-0000-000000000001","date":0,"points":2}]
        }
        """
        var progress = try JSONDecoder().decode(QuitProgress.self, from: Data(legacy.utf8))
        XCTAssertNil(progress.streakStartedAt)
        XCTAssertEqual(progress.points(), 2)
        let situation = try XCTUnwrap(progress.situations.first)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil)?.points, 5)
        XCTAssertEqual(progress.points(), 7)
    }

    func testPointsDeclineIndependentlyForEachSituation() throws {
        var progress = QuitProgress()
        let situation = Situation(name: "Pause", goal: 2)
        let other = Situation(name: "Kneipe", goal: nil)
        progress.situations = [situation, other]
        XCTAssertEqual(progress.level(), 1)
        XCTAssertEqual((1...10).compactMap { _ in progress.complete(situation.id, aidID: nil)?.points },
                       [5, 5, 4, 4, 3, 3, 2, 2, 1, 1])
        XCTAssertEqual(progress.completionCounts[situation.id], 10)
        XCTAssertEqual(progress.points(), 30)
        XCTAssertEqual(progress.level(), 3)
        XCTAssertFalse(progress.situations[0].archived)
        XCTAssertEqual(progress.complete(other.id, aidID: nil)?.points, 5)
    }

    func testFiveSuccessGoalStartsANewRoundBeforeLoweringPoints() {
        var progress = QuitProgress()
        let situation = Situation(name: "Kneipe", goal: 5)
        let noGoal = Situation(name: "Pause", goal: nil)
        progress.situations = [situation, noGoal]
        let awards = (1...22).compactMap { _ in progress.complete(situation.id, aidID: nil)?.points }
        XCTAssertEqual(awards, [5, 4, 3, 2].flatMap { Array(repeating: $0, count: 5) } + [1, 1])
        XCTAssertEqual(situation.round(in: Array(progress.completions.prefix(4))).successes, 4)
        XCTAssertEqual(situation.round(in: Array(progress.completions.prefix(5))).successes, 0)
        XCTAssertEqual(situation.round(in: Array(progress.completions.prefix(6))).successes, 1)
        XCTAssertEqual(noGoal.difficulty(after: 50), 5)
    }

    func testEditingGoalDoesNotReuseCompletedTierSuccesses() throws {
        var progress = QuitProgress()
        var situation = Situation(name: "Pause", goal: 5)
        progress.saveSituation(situation)
        for _ in 1...5 { _ = progress.complete(situation.id, aidID: nil) }
        situation.goal = 4
        progress.saveSituation(situation)
        progress = try JSONDecoder().decode(QuitProgress.self, from: JSONEncoder().encode(progress))
        XCTAssertEqual(situation.round(in: progress.completions).difficulty, 4)
        XCTAssertEqual(situation.round(in: progress.completions).successes, 0)
        for _ in 1...4 { XCTAssertEqual(progress.complete(situation.id, aidID: nil)?.points, 4) }
        XCTAssertEqual(situation.round(in: progress.completions).difficulty, 3)
        progress.completions.removeLast()
        XCTAssertEqual(situation.round(in: progress.completions).difficulty, 4)
        XCTAssertEqual(situation.round(in: progress.completions).successes, 3)
    }

    func testArchiveAndDeletionPreserveOnlyIntendedProgress() throws {
        var progress = QuitProgress()
        let situation = Situation(name: "Pause", goal: nil)
        let aid = Aid(name: "Wasser trinken", icon: .drop)
        progress.situations = [situation]
        progress.aids = [aid]
        XCTAssertNil(progress.complete(situation.id, aidID: UUID()))
        let completion = try XCTUnwrap(progress.complete(situation.id, aidID: aid.id))
        XCTAssertEqual(completion.aidID, aid.id)
        progress.situations[0].archived = true
        XCTAssertNil(progress.complete(situation.id, aidID: nil))
        XCTAssertEqual(progress.points(), 5)
        progress.situations[0].archived = false
        XCTAssertNotNil(progress.complete(situation.id, aidID: nil))
        progress.deleteAid(aid.id)
        XCTAssertTrue(progress.aids.isEmpty)
        XCTAssertTrue(progress.completions.allSatisfy { $0.aidID == nil })
        XCTAssertEqual(progress.points(), 10)
        progress.deleteSituation(situation.id)
        XCTAssertTrue(progress.completions.isEmpty)
        XCTAssertTrue(progress.situations.isEmpty)
        XCTAssertEqual(progress.level(), 1)
    }

    func testCalendarPeriodsClampMonthEndAndUseCalendarDaysAcrossDST() throws {
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Berlin"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) throws -> Date {
            try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
        }
        let january = try date(2024, 1, 31, hour: 17)
        XCTAssertEqual(RewardPeriod.month.dueDate(from: january, calendar: calendar), try date(2024, 2, 29))
        XCTAssertEqual(RewardPeriod.year.dueDate(from: try date(2024, 2, 29), calendar: calendar), try date(2025, 2, 28))
        XCTAssertEqual(RewardPeriod.halfYear.dueDate(from: try date(2026, 8, 31), calendar: calendar), try date(2027, 2, 28))
        XCTAssertEqual(RewardPeriod.week.dueDate(from: try date(2026, 3, 26), calendar: calendar), try date(2026, 4, 2))
    }

    func testRewardRequiresBothCriteriaAndCanOnlyBeRedeemedOnce() throws {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        let reward = Reward(name: "Buch", period: .week, minimumLevel: 7)
        XCTAssertNil(progress.dueDate(for: reward))
        progress.startStreak(on: start, now: start)
        let due = try XCTUnwrap(progress.dueDate(for: reward))
        progress.rewards = [reward]
        XCTAssertFalse(progress.redeem(reward.id, now: due))
        let situation = Situation(name: "Pause", goal: nil)
        progress.situations = [situation]
        for _ in 1...4 { _ = progress.complete(situation.id, aidID: nil, now: due) }
        XCTAssertEqual(progress.status(of: reward, now: due - 1), .locked)
        XCTAssertEqual(progress.status(of: reward, now: due), .available)
        XCTAssertTrue(progress.redeem(reward.id, now: due))
        XCTAssertFalse(progress.redeem(reward.id, now: due + 1))
        XCTAssertEqual(progress.points(at: due), 90)
        progress.deleteSituation(situation.id)
        XCTAssertEqual(progress.status(of: progress.rewards[0], now: due), .redeemed)
    }

    func testStorageRoundTripAndErasure() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalProgressStore(directory: directory)
        XCTAssertNil(try store.load())
        try store.erase()
        var progress = QuitProgress()
        let situation = Situation(name: "Kaffeepause", goal: 5)
        progress.situations.append(situation)
        XCTAssertNotNil(progress.complete(situation.id, aidID: nil))
        let entry = FormerConsumption(product: .vape, unitsPerDay: Decimal(5) / 10, unitsPerPurchase: 1, purchasePrice: 8)
        progress.startStreak(on: .now, consumption: entry)
        try store.save(progress)
        XCTAssertEqual(try LocalProgressStore(directory: directory).load(), progress)
        XCTAssertEqual(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
        try store.erase()
        XCTAssertNil(try store.load())
    }

    func testInvalidFileIsNotTreatedAsEmptyOrOverwritten() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalProgressStore(directory: directory)
        try store.save(QuitProgress())
        for contents in ["invalid", "{\"version\":2}"] {
            let original = Data(contents.utf8)
            try original.write(to: store.file)
            XCTAssertThrowsError(try store.load())
            XCTAssertEqual(try Data(contentsOf: store.file), original)
        }
    }
}