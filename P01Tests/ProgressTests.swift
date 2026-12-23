import Foundation
import XCTest
@testable import ProgressCore

final class ProgressTests: XCTestCase {
    func testSituationRewardsUseStoredDifficultyAndAllRequirements() {
        var progress = QuitProgress(timeZone: .gmt)
        let hard = Situation(name: "Kneipe", goal: 2)
        let easy = Situation(name: "Pause", goal: 1)
        progress.situations = [hard, easy]
        let reward = Reward(name: "Kino", kind: .situation, requirements: [
            RewardRequirement(difficulty: 5, count: 2), RewardRequirement(difficulty: 4, count: 1)
        ])
        XCTAssertTrue(progress.saveReward(reward))
        _ = progress.complete(hard.id, aidID: nil)
        _ = progress.complete(hard.id, aidID: nil)
        XCTAssertEqual(progress.progress(for: reward).earned, 2)
        XCTAssertEqual(progress.status(of: reward), .locked)
        _ = progress.complete(hard.id, aidID: nil)
        XCTAssertEqual(progress.progress(for: reward).earned, 3)
        XCTAssertEqual(progress.status(of: reward), .available)
        XCTAssertTrue(progress.redeem(reward.id))
        XCTAssertEqual(progress.status(of: progress.rewards[0]), .redeemed)
    }

    func testSituationRewardsOnlyCountCompletionsAfterBeingSaved() {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2)
        let reward = Reward(name: "Kino", kind: .situation,
                            requirements: [RewardRequirement(difficulty: 5, count: 1)])
        progress.situations = [situation]
        _ = progress.complete(situation.id, aidID: nil, now: start)
        XCTAssertTrue(progress.saveReward(reward, now: start + 60))
        let saved = progress.rewards[0]
        XCTAssertEqual(progress.progress(for: saved).earned, 0)
        XCTAssertEqual(progress.status(of: saved), .locked)
        _ = progress.complete(situation.id, aidID: nil, now: start + 120)
        XCTAssertEqual(progress.progress(for: saved).earned, 1)
        XCTAssertEqual(progress.status(of: saved), .available)
    }

    func testOldSituationRewardsStartTrackingWhenMigrated() {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2)
        let reward = Reward(name: "Kino", kind: .situation,
                            requirements: [RewardRequirement(difficulty: 5, count: 1)])
        progress.situations = [situation]
        progress.rewards = [reward]
        _ = progress.complete(situation.id, aidID: nil, now: start)
        XCTAssertTrue(progress.ensureSituationRewardStarts(now: start + 60))
        XCTAssertEqual(progress.progress(for: progress.rewards[0]).earned, 0)
        XCTAssertFalse(progress.ensureSituationRewardStarts(now: start + 120))
        _ = progress.complete(situation.id, aidID: nil, now: start + 120)
        XCTAssertEqual(progress.progress(for: progress.rewards[0]).earned, 1)
    }

    func testMilestoneRewardsAreCreatedAndUnlockedFromBackdatedStart() throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-01T00:00:00Z"))
        let now = start + 8 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        progress.consumption = FormerConsumption(product: .cigarettes, unitsPerDay: 10,
                                                  unitsPerPurchase: nil, purchasePrice: nil)
        XCTAssertTrue(progress.ensureMilestoneRewards())
        XCTAssertEqual(progress.rewards.count, HealthMilestone.timeline(for: .cigarettes).count)
        XCTAssertTrue(progress.startStreak(on: start, now: start + 86_400))
        let week = try XCTUnwrap(progress.rewards.first { $0.milestone == .firstWeek })
        XCTAssertEqual(progress.status(of: week, now: now), .reached)
        XCTAssertFalse(progress.redeem(week.id, now: now))
        XCTAssertFalse(progress.uncelebratedRewards(now: now).contains(where: { $0.id == week.id }))
        var named = week
        named.name = "Kino"
        XCTAssertTrue(progress.saveReward(named, now: now))
        let saved = try XCTUnwrap(progress.rewards.first { $0.id == week.id })
        XCTAssertEqual(progress.status(of: saved, now: now), .available)
        XCTAssertTrue(progress.uncelebratedRewards(now: now).contains(where: { $0.id == week.id }))
        progress.markRewardsCelebrated([week.id])
        XCTAssertFalse(progress.uncelebratedRewards(now: now).contains(where: { $0.id == week.id }))
    }

    func testLegacyRewardsAreIgnoredWhenDecoded() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000010","name":"Alt","period":"week","minimumLevel":5}"#
        let reward = try JSONDecoder().decode(Reward.self, from: Data(json.utf8))
        XCTAssertEqual(reward.kind, .legacy)
        XCTAssertFalse(Reward(name: "Neu", kind: .situation).requirements.isEmpty == false)
    }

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

    func testExistingStreakMigrationDoesNotGrantPastAchievements() {
        let start = Date(timeIntervalSince1970: 0)
        let now = start + 30 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        progress.streakStartedAt = start
        XCTAssertTrue(progress.ensureAchievementTrackingStart(now: now))
        XCTAssertTrue(progress.newAchievements(at: now).isEmpty)
        XCTAssertFalse(progress.ensureAchievementTrackingStart(now: now + 86_400))
        XCTAssertEqual(progress.newAchievements(at: now + 31 * 86_400), [.month1, .month2])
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
        XCTAssertTrue(progress.newAchievements(at: secondDay).isEmpty)
        XCTAssertEqual(progress.newAchievements(at: secondDay + 86_400), [.day3])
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

    func testAchievementsAwardBonusesAtTheirDueDates() throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-30T00:00:00Z"))
        var progress = QuitProgress(timeZone: .gmt)
        let week = start + 7 * 86_400
        XCTAssertEqual(progress.points(at: week), 0)
        XCTAssertFalse(progress.startStreak(on: week + 1, now: week))
        XCTAssertTrue(progress.startStreak(on: start + 4_000, now: week))
        XCTAssertFalse(progress.startStreak(on: week, now: week))
        XCTAssertEqual(progress.streakStartedAt, start)
        XCTAssertFalse(progress.hasEarned(.day1, now: start + 86_399))
        XCTAssertEqual(progress.points(at: start + 86_400), 0)
        let year = Achievement.year1.dueDate(from: start, calendar: progress.calendar)
        let eligible = Achievement.allCases.filter { $0.dueDate(from: start, calendar: progress.calendar) > week }
        let eligibleBeforeYear = eligible.filter { $0 != .year1 }.reduce(0) { $0 + $1.details.points }
        let eligibleTotal = eligible.reduce(0) { $0 + $1.details.points }
        XCTAssertEqual(progress.points(at: year - 1) - progress.routineBonus(at: year - 1), eligibleBeforeYear)
        XCTAssertEqual(progress.points(at: year) - progress.routineBonus(at: year), eligibleTotal)
        XCTAssertEqual(progress.points(at: year + 1), progress.points(at: year))
    }

    func testWeekendRequiresBothFullDays() throws {
        let saturday = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-31T00:00:00Z"))
        let progress = QuitProgress(timeZone: .gmt)
        XCTAssertEqual(Achievement.weekend.dueDate(from: saturday, calendar: progress.calendar), saturday + 2 * 86_400)
        XCTAssertEqual(Achievement.weekend.dueDate(from: saturday + 1, calendar: progress.calendar), saturday + 9 * 86_400)
    }

    func testSmokingEventDoesNotChangeProgressOrStreak() {
        let start = Date(timeIntervalSince1970: 0)
        let eventDate = start + 7 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2)
        progress.situations = [situation]
        XCTAssertTrue(progress.startStreak(on: start, now: start))
        _ = progress.complete(situation.id, aidID: nil, now: start + 60)
        let before = progress
        progress.recordSmokingEvent(now: eventDate)
        XCTAssertEqual(progress.streakStartedAt, before.streakStartedAt)
        XCTAssertEqual(progress.completions, before.completions)
        XCTAssertEqual(progress.points(at: eventDate), before.points(at: eventDate))
        XCTAssertEqual(progress.smokingEvents.map(\.date), [eventDate])
    }

    func testRestartAfterSmokingKeepsEventAndResetsProgress() {
        let start = Date(timeIntervalSince1970: 0)
        let restart = start + 14 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2)
        progress.situations = [situation]
        XCTAssertTrue(progress.startStreak(on: start, now: start))
        _ = progress.complete(situation.id, aidID: nil, now: start + 60)
        progress.recordSmokingEvent(now: restart)
        XCTAssertTrue(progress.restartProgress(on: restart, now: restart))
        XCTAssertTrue(progress.completions.isEmpty)
        XCTAssertEqual(progress.streakStartedAt, restart)
        XCTAssertEqual(progress.smokingEvents.map(\.date), [restart])
    }

    func testRestartResetsRewardProgressAndRedemptions() {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2)
        let reward = Reward(name: "Kino", kind: .situation,
                            requirements: [RewardRequirement(difficulty: 5, count: 1)])
        progress.situations = [situation]
        XCTAssertTrue(progress.saveReward(reward, now: start))
        _ = progress.complete(situation.id, aidID: nil, now: start + 60)
        XCTAssertTrue(progress.redeem(reward.id, now: start + 120))
        XCTAssertTrue(progress.restartProgress(on: start + 120, now: start + 120))
        let reset = progress.rewards[0]
        XCTAssertNil(reset.redeemedAt)
        XCTAssertEqual(reset.createdAt, start + 120)
        XCTAssertEqual(progress.progress(for: reset, now: start + 120).earned, 0)
        XCTAssertEqual(progress.status(of: reset, now: start + 120), .locked)
    }

    func testProductChangeRemovesIrrelevantOpenBodyRewards() {
        let start = Date(timeIntervalSince1970: 0)
        var progress = QuitProgress(timeZone: .gmt)
        progress.consumption = FormerConsumption(product: .cigarettes, unitsPerDay: 10,
                                                  unitsPerPurchase: nil, purchasePrice: nil)
        XCTAssertTrue(progress.ensureMilestoneRewards())
        let breathing = Reward(name: "Sauna", kind: .milestone, milestone: .breathing)
        XCTAssertTrue(progress.saveReward(breathing, now: start))
        progress.consumption = FormerConsumption(product: .vape, unitsPerDay: 1,
                                                  unitsPerPurchase: nil, purchasePrice: nil)
        XCTAssertTrue(progress.ensureMilestoneRewards())
        XCTAssertEqual(Set(progress.rewards.compactMap(\.milestone)),
                       Set(HealthMilestone.timeline(for: .vape)))
        XCTAssertFalse(progress.rewards.contains(where: { $0.milestone == .breathing }))
    }

    func testRestartClearsProgressButKeepsPersonalEntries() throws {
        let start = Date(timeIntervalSince1970: 0)
        let restart = start + 14 * 86_400
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2, archived: false)
        let aid = Aid(name: "Wasser", icon: .drop)
        let reward = Reward(name: "Buch", kind: .situation,
                            requirements: [RewardRequirement(difficulty: 5, count: 1)])
        progress.situations = [situation]
        progress.aids = [aid]
        XCTAssertTrue(progress.saveReward(reward, now: start))
        progress.startStreak(on: start, now: start)
        XCTAssertEqual(progress.complete(situation.id, aidID: aid.id, now: start)?.points, 5)
        XCTAssertTrue(progress.redeem(reward.id, now: restart))
        let beforeRestart = progress
        XCTAssertFalse(progress.restartProgress(on: restart + 1, now: restart))
        XCTAssertEqual(progress, beforeRestart)
        XCTAssertTrue(progress.restartProgress(on: restart, now: restart))
        XCTAssertEqual(progress.situations, [situation])
        XCTAssertEqual(progress.aids, [aid])
        XCTAssertTrue(progress.rewards.contains(where: { $0.id == reward.id }))
        XCTAssertEqual(progress.rewards.filter { $0.kind == .situation }.count, 1)
        XCTAssertEqual(progress.streakStartedAt, restart)
        XCTAssertEqual(progress.points(at: restart), 0)
        XCTAssertEqual(progress.level(at: restart), 1)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil, now: restart)?.points, 5)
        XCTAssertTrue(progress.restartProgress(on: restart - 7 * 86_400, now: restart))
        XCTAssertFalse(progress.hasEarned(.week1, now: restart))
        XCTAssertTrue(progress.hasEarned(.week2, now: restart + 7 * 86_400))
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

    func testSituationCanStartAtCustomDifficultyAndThenDecline() throws {
        var progress = QuitProgress(timeZone: .gmt)
        let situation = Situation(name: "Pause", goal: 2, startDifficulty: 3)
        progress.saveSituation(situation)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil)?.points, 3)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil)?.points, 3)
        XCTAssertEqual(progress.complete(situation.id, aidID: nil)?.points, 2)
        XCTAssertEqual(situation.round(in: progress.completions).difficulty, 2)

        let stored = try JSONDecoder().decode(Situation.self, from: JSONEncoder().encode(situation))
        XCTAssertEqual(stored.startDifficulty, 3)
    }

    func testLegacySituationDefaultsToFiveStarDifficulty() throws {
        let json = #"{"id":"00000000-0000-0000-0000-000000000001","name":"Pause","goal":2,"archived":false}"#
        let situation = try JSONDecoder().decode(Situation.self, from: Data(json.utf8))
        XCTAssertEqual(situation.startDifficulty, 5)
        XCTAssertEqual(situation.difficulty(after: 0), 5)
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

    func testReorderingPreservesHiddenEntriesAndVisibleOrder() throws {
        var progress = QuitProgress()
        let activeOne = Situation(name: "Aktiv 1", goal: nil)
        let archived = Situation(name: "Archiv", goal: nil, archived: true)
        let activeTwo = Situation(name: "Aktiv 2", goal: nil)
        progress.situations = [activeOne, archived, activeTwo]
        progress.moveSituations(from: IndexSet(integer: 0), to: 2, archived: false)
        XCTAssertEqual(progress.situations.map(\.id), [activeTwo.id, archived.id, activeOne.id])

        let firstAid = Aid(name: "Erster", icon: .wind)
        let secondAid = Aid(name: "Zweiter", icon: .drop)
        progress.aids = [firstAid, secondAid]
        progress.moveAids(from: IndexSet(integer: 0), to: 2)
        XCTAssertEqual(progress.aids.map(\.id), [secondAid.id, firstAid.id])

        let custom = Reward(name: "Buch", kind: .situation)
        let milestone = Reward(name: "Woche", kind: .milestone, milestone: .firstWeek)
        let otherCustom = Reward(name: "Kino", kind: .situation)
        progress.rewards = [custom, milestone, otherCustom]
        progress.moveRewards(from: IndexSet(integer: 1), to: 0,
                             in: Set([custom.id, otherCustom.id]))
        XCTAssertEqual(progress.rewards.map(\.id), [otherCustom.id, milestone.id, custom.id])

        let restored = try JSONDecoder().decode(QuitProgress.self, from: JSONEncoder().encode(progress))
        XCTAssertEqual(restored, progress)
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