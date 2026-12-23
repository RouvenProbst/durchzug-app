import XCTest

final class ReviewFlowTests: XCTestCase {
    @MainActor
    func testSmokingEventCanKeepOrResetProgress() {
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        app.buttons["journeyAction"].tap()
        app.navigationBars["Konfiguration"].buttons["Fertig"].tap()
        app.buttons["Konfiguration"].tap()
        app.buttons["Rauchfrei-Serie starten"].tap()
        app.textFields["dailyConsumption"].tap()
        app.textFields["dailyConsumption"].typeText("10")
        app.buttons["Speichern"].tap()
        app.navigationBars["Konfiguration"].buttons["Fertig"].tap()
        app.buttons["Konfiguration"].tap()
        app.buttons["Ich habe geraucht"].tap()
        XCTAssertTrue(app.alerts["Ein Ausrutscher ist kein Ende"].waitForExistence(timeout: 4))
        app.buttons["Fortschritt und Streak behalten"].tap()
        app.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any)["smokingEventCount"].waitForExistence(timeout: 4))
        app.swipeDown()
        app.buttons["Ich habe geraucht"].tap()
        app.buttons["Komplett neu starten"].tap()
        XCTAssertTrue(app.navigationBars["Neuer Start"].waitForExistence(timeout: 4))
    }

    @MainActor
    func testSituationCanUseCustomStartingDifficulty() {
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        app.tabBars.firstMatch.buttons["Situationen"].tap()
        app.buttons["Situation anlegen"].tap()
        let name = app.textFields["Name der Situation"]
        name.tap()
        name.typeText("Einkaufen")
        app.buttons["3 von 5 Sternen"].tap()
        app.buttons["Speichern"].tap()

        XCTAssertTrue(app.staticTexts["Einkaufen"].waitForExistence(timeout: 4))
        app.buttons["Erfolg erfassen: Einkaufen"].tap()
        XCTAssertTrue(app.staticTexts["+3 Punkte"].waitForExistence(timeout: 4))
    }

    @MainActor
    func testCoreFlowRemainsUsableAcrossDeviceSizes() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["P01_SCREENSHOT_MODE"] = "1"
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        XCTAssertTrue(app.buttons["journeyAction"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["journeyAction"].isHittable)
        XCTAssertLessThanOrEqual(app.windows.firstMatch.frame.width, 1500)

        func navigationButton(_ title: String) -> XCUIElement {
            let tabBarButton = app.tabBars.buttons[title]
            if tabBarButton.exists { return tabBarButton }
            return app.descendants(matching: .any)[title].firstMatch
        }

        for tab in ["Situationen", "Hilfsmittel", "Belohnungen", "Mein Körper"] {
            let button = navigationButton(tab)
            XCTAssertTrue(button.waitForExistence(timeout: 5), "Navigation \(tab) fehlt")
            button.tap()
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 5),
                          "Navigation für \(tab) fehlt")
            XCTAssertFalse(app.alerts.firstMatch.exists, "Unerwarteter Dialog auf \(tab)")
        }

        navigationButton("Situationen").tap()
        XCTAssertTrue(app.buttons["Erfolg erfassen: Kaffeepause"].waitForExistence(timeout: 5))
        app.buttons["Erfolg erfassen: Kaffeepause"].tap()
        XCTAssertTrue(app.buttons["Bestätigen"].waitForExistence(timeout: 5))
        app.buttons["Abbrechen"].tap()
    }

    @MainActor
    func testCaptureCompactOverview() throws {
        let app = XCUIApplication()
        app.launchEnvironment["P01_SCREENSHOT_MODE"] = "1"
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        XCTAssertTrue(app.buttons["journeyAction"].waitForExistence(timeout: 5))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "SE-Compact-Overview"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testCaptureAppStoreScreenshots() throws {
        let app = XCUIApplication()
        app.launchEnvironment["P01_SCREENSHOT_MODE"] = "1"
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        func capture(_ name: String) {
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }

        XCTAssertTrue(app.buttons["journeyAction"].waitForExistence(timeout: 5))
        capture("01-Uebersicht")
        let tabs = app.tabBars.firstMatch
        tabs.buttons["Situationen"].tap()
        XCTAssertTrue(app.navigationBars["Situationen"].waitForExistence(timeout: 5))
        capture("02-Situationen")
        tabs.buttons["Belohnungen"].tap()
        XCTAssertTrue(app.staticTexts["Belohnungen"].waitForExistence(timeout: 5))
        capture("03-Belohnungen")
        tabs.buttons["Mein Körper"].tap()
        XCTAssertTrue(app.navigationBars["Mein Körper"].waitForExistence(timeout: 5))
        capture("04-Koerper")
    }

    @MainActor
    func testRewardRedemptionRequiresConfirmationAndMovesToAchieved() {
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        let tabs = app.tabBars.firstMatch
        tabs.buttons["Situationen"].tap()
        app.buttons["Situation anlegen"].tap()
        let situationName = app.textFields["Name der Situation"]
        situationName.tap()
        situationName.typeText("Pause")
        app.buttons["Speichern"].tap()

        tabs.buttons["Belohnungen"].tap()
        app.buttons["Erste Belohnung anlegen"].tap()
        let rewardName = app.textFields["Name der Belohnung"]
        rewardName.tap()
        rewardName.typeText("Kino")
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["0 von 5 Erfolgen"].waitForExistence(timeout: 4))

        tabs.buttons["Situationen"].tap()
        for index in 1...5 {
            app.buttons["Erfolg erfassen: Pause"].tap()
            app.buttons["Bestätigen"].tap()
            if index == 5 {
                XCTAssertTrue(app.descendants(matching: .any)["rewardCelebration"].waitForExistence(timeout: 4))
                app.buttons["Weiter"].tap()
            }
        }

        tabs.buttons["Belohnungen"].tap()
        XCTAssertTrue(app.staticTexts["5 von 5 Erfolgen"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Aktionen für Kino"].exists)
        app.buttons["Einlösen"].tap()
        XCTAssertTrue(app.alerts["Belohnung eingelöst?"].waitForExistence(timeout: 4))
        app.buttons["Noch nicht"].tap()
        XCTAssertTrue(app.buttons["Einlösen"].exists)
        app.buttons["Einlösen"].tap()
        app.buttons["Ja, eingelöst"].tap()
        XCTAssertTrue(app.staticTexts["Kino"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Einlösen"].exists)
    }

    @MainActor
    func testAidsHeaderUsesCompactInlineTitle() {
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        app.tabBars.firstMatch.buttons["Hilfsmittel"].tap()
        let bar = app.navigationBars["Hilfsmittel"]
        XCTAssertTrue(bar.waitForExistence(timeout: 4))
        let title = bar.staticTexts["Hilfsmittel"]
        XCTAssertTrue(title.exists)
        XCTAssertLessThan(title.frame.height, 24)
    }

    @MainActor
    func testListsOfferSortMode() {
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        for page in ["Situationen", "Hilfsmittel", "Belohnungen"] {
            app.tabBars.firstMatch.buttons[page].tap()
            let sort = app.buttons["Sortieren"].firstMatch
            XCTAssertTrue(sort.waitForExistence(timeout: 4), page)
            sort.tap()
            XCTAssertTrue(app.buttons["Fertig"].firstMatch.waitForExistence(timeout: 4), page)
            app.buttons["Fertig"].firstMatch.tap()
        }
    }

    @MainActor
    func testSituationSurvivesRestartAndCanBeArchivedBySwipe() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["P01_TEST_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        XCTAssertTrue(app.buttons["journeyAction"].exists)
        XCTAssertFalse(app.navigationBars["Übersicht"].exists)
        let tabs = app.tabBars.firstMatch
        for tile in ["Situationen", "Hilfsmittel", "Belohnungen", "Mein Körper"] {
            XCTAssertTrue(app.staticTexts[tile].exists)
        }
        let overviewPrivacy = app.descendants(matching: .any)["overviewPrivacy"].firstMatch
        if !overviewPrivacy.isHittable { app.swipeUp() }
        overviewPrivacy.tap()
        XCTAssertTrue(app.navigationBars["Datenschutz"].waitForExistence(timeout: 4))
        tabs.buttons["Hilfsmittel"].tap()
        tabs.buttons["Übersicht"].tap()
        XCTAssertTrue(app.buttons["journeyAction"].waitForExistence(timeout: 4))
        app.buttons["journeyAction"].tap()
        XCTAssertTrue(app.navigationBars["Persönlicher Start"].waitForExistence(timeout: 4))
        app.buttons["Abbrechen"].tap()
        app.navigationBars["Konfiguration"].buttons["Fertig"].tap()
        tabs.buttons["Hilfsmittel"].tap()
        XCTAssertTrue(tabs.buttons["Hilfsmittel"].isSelected)
        app.buttons["Hilfsmittel anlegen"].tap()
        let aidName = app.textFields["Name des Hilfsmittels"]
        aidName.tap()
        aidName.typeText("Wasser trinken")
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["Wasser trinken"].exists)

        tabs.buttons["Situationen"].tap()
        app.buttons["Situation anlegen"].tap()
        let situationName = app.textFields["Name der Situation"]
        situationName.tap()
        situationName.typeText("Kaffeepause")
        app.switches["Wiederholungsziel"].switches.firstMatch.tap()
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["0/5"].exists)

        let situation = app.staticTexts["Kaffeepause"]
        situation.swipeRight(velocity: .fast)
        let record = app.buttons["Bestätigen"]
        if !record.waitForExistence(timeout: 2) { app.buttons["Geschafft"].tap() }
        XCTAssertTrue(record.waitForExistence(timeout: 4))
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.staticTexts["0/5"].exists)

        tabs.buttons["Übersicht"].tap()
        let overviewCompletion = app.buttons["Erfolg erfassen: Kaffeepause"]
        if !overviewCompletion.isHittable { app.swipeUp() }
        overviewCompletion.tap()
        XCTAssertTrue(record.waitForExistence(timeout: 4))
        app.staticTexts["Wasser trinken"].tap()
        record.tap()
        XCTAssertTrue(app.staticTexts["1/5"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["5 / 10 Punkte"].waitForExistence(timeout: 4))
        let feedback = app.staticTexts["Erfolg erfasst · +5 Punkte"]
        XCTAssertTrue(feedback.exists)
        XCTAssertTrue(feedback.waitForNonExistence(timeout: 8))

        app.terminate()
        app.launch()
        tabs.buttons["Situationen"].tap()
        XCTAssertFalse(app.buttons["journeyAction"].exists)
        XCTAssertTrue(app.staticTexts["1/5"].waitForExistence(timeout: 4))
        situation.swipeLeft()
        app.buttons["Archivieren"].tap()
        XCTAssertTrue(app.staticTexts["Noch keine Situationen"].exists)
        app.buttons["Archiv"].tap()
        XCTAssertTrue(situation.exists)
        tabs.buttons["Hilfsmittel"].tap()
        XCTAssertTrue(app.staticTexts["1× eingesetzt"].exists)
        tabs.buttons["Situationen"].tap()
        XCTAssertTrue(app.navigationBars["Situationen"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Noch keine Situationen"].exists)
        XCTAssertFalse(situation.exists)
        XCTAssertFalse(app.navigationBars["Situationen"].buttons["Datenschutz"].exists)
        tabs.buttons["Belohnungen"].tap()
        XCTAssertTrue(tabs.buttons["Belohnungen"].isSelected)
        XCTAssertTrue(app.staticTexts["Noch keine Erfolgsbelohnung"].exists)
        XCTAssertFalse(app.buttons["Rauchfrei-Serie starten"].exists)
        app.buttons["Erste Belohnung anlegen"].tap()
        let rewardName = app.textFields["Name der Belohnung"]
        rewardName.tap()
        rewardName.typeText("Ein Buch")
        XCTAssertTrue(app.staticTexts["Freischaltung"].exists)
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["Ein Buch"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["0 von 5 Erfolgen"].waitForExistence(timeout: 4))
        tabs.buttons["Übersicht"].tap()
        app.buttons["Konfiguration"].tap()
        XCTAssertTrue(app.navigationBars["Konfiguration"].waitForExistence(timeout: 4))
        app.descendants(matching: .any)["configurationPrivacy"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Datenschutz"].waitForExistence(timeout: 4))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Rauchfrei-Serie starten"].tap()
        XCTAssertTrue(app.navigationBars["Persönlicher Start"].waitForExistence(timeout: 4))
        let consumption = app.textFields["dailyConsumption"]
        XCTAssertFalse(app.buttons["Speichern"].isEnabled)
        consumption.tap()
        consumption.typeText("10")
        app.buttons["Speichern"].tap()
        XCTAssertTrue(app.staticTexts["Rauchfrei seit"].exists)
        XCTAssertFalse(app.buttons["Rauchfrei-Serie starten"].exists)
        app.navigationBars["Konfiguration"].buttons["Fertig"].tap()
        app.descendants(matching: .any)["overviewBody"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Mein Körper"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Tag 1"].exists)
        XCTAssertTrue(tabs.buttons["Mein Körper"].isSelected)
        tabs.buttons["Übersicht"].tap()
        app.buttons["journeyAction"].tap()
        XCTAssertTrue(app.staticTexts["5 von 10 Punkten zum nächsten Level"].waitForExistence(timeout: 4))
        app.buttons["Fertig"].tap()
        app.buttons["Konfiguration"].tap()
        if !app.buttons["Neu starten"].isHittable { app.swipeUp() }
        app.buttons["Neu starten"].tap()
        XCTAssertTrue(app.navigationBars["Neuer Start"].waitForExistence(timeout: 4))
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.staticTexts["Rauchfrei seit"].waitForExistence(timeout: 4))
        app.buttons["Neu starten"].tap()
        XCTAssertTrue(app.navigationBars["Neuer Start"].waitForExistence(timeout: 4))
        app.buttons["Neu beginnen"].tap()
        app.navigationBars["Konfiguration"].buttons["Fertig"].tap()
        app.buttons["journeyAction"].tap()
        XCTAssertTrue(app.staticTexts["0 von 10 Punkten zum nächsten Level"].waitForExistence(timeout: 4))
        app.buttons["Fertig"].tap()
        tabs.buttons["Situationen"].tap()
        app.buttons["Archiv"].tap()
        XCTAssertTrue(situation.exists)
        XCTAssertTrue(app.staticTexts["0/5"].exists)
    }
}