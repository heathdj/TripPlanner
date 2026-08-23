//
//  Trip_PlannerUITests.swift
//  Trip PlannerUITests
//
//  Created by David Heath on 7/31/26.
//

import XCTest

final class Trip_PlannerUITests: XCTestCase {
    private let uiTestScenarioEnvironmentKey = "TRIP_PLANNER_UI_TEST_SCENARIO"

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testDashboardRemovesFlexibleTravelWindowCard() throws {
        let app = launchApp(seedScenario: "empty")

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Flexible Travel Windows"].exists)
        XCTAssertFalse(app.staticTexts["Plan the trip length separately from when it can happen."].exists)
        XCTAssertTrue(app.staticTexts["No Trips Yet"].exists)
        XCTAssertTrue(app.staticTexts["Create your first trip to start planning dates, places, and itinerary items."].exists)
    }

    @MainActor
    func testLaunchRoutingWithZeroActiveTripsShowsDashboard() throws {
        let app = launchApp(seedScenario: "zeroActive")

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["No active trips"].exists)
        XCTAssertFalse(app.staticTexts["1 Active Trips"].exists)

        // Planned trip card is in a LazyVGrid and may be below the fold on smaller devices
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(app.staticTexts["UI Test Planned"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testLaunchRoutingWithOneActiveTripOpensTripDetail() throws {
        let app = launchApp(seedScenario: "oneActive")

        XCTAssertTrue(app.navigationBars["Launch Active Solo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Go to Dashboard"].exists)

        app.buttons["Go to Dashboard"].firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Launch Active Solo"].exists)
    }

    @MainActor
    func testLaunchRoutingWithMultipleActiveTripsShowsChooserOnce() throws {
        let app = launchApp(seedScenario: "multipleActive")

        XCTAssertTrue(app.navigationBars["Active Trips"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 Active Trips"].exists)
        XCTAssertTrue(app.staticTexts["Launch Active Alpha"].exists)
        XCTAssertTrue(app.staticTexts["Launch Active Beta"].exists)

        app.buttons["Go to Dashboard"].firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Launch Active Alpha"].exists)
        XCTAssertFalse(app.staticTexts["2 Active Trips"].exists)
    }

    @MainActor
    func testTripCardWithNoThemeDoesNotShowInternalDeveloperText() throws {
        let app = launchApp(seedScenario: "openTripNoTheme")

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))

        // Open trip card is in a LazyVGrid below empty Active/Planned sections — scroll to render it
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(app.staticTexts["UI Test No Theme Trip"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Ready for an on-device generated draft."].exists)
    }

    @MainActor
    func testNewTripSheetShowsTripNotesNotDeveloperSectionName() throws {
        let app = launchApp(seedScenario: "empty")

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        app.buttons["Add Trip"].firstMatch.tap()

        XCTAssertTrue(app.navigationBars["New Trip"].waitForExistence(timeout: 5))

        // Trip Notes is the 4th section — scroll to bring it into view
        app.scrollViews.firstMatch.swipeUp()

        // Section header labels in SwiftUI Form are not reliably in the staticTexts tree,
        // so assert on the helper Text inside the section and the absence of the old developer label.
        let helperText = "Optional notes or a theme that can be used to help generate a trip plan draft."
        XCTAssertTrue(app.staticTexts[helperText].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Generated Draft Context"].exists)
    }

    @MainActor
    func testSettingsSupportEmailIsATappableLink() throws {
        let app = launchApp(seedScenario: "empty")

        XCTAssertTrue(app.navigationBars["Trip Planner"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Settings"].tap()

        // Scroll to the Support section at the bottom of Settings
        app.scrollViews.firstMatch.swipeUp()
        app.scrollViews.firstMatch.swipeUp()

        let emailLink = app.buttons["dave@bald-traveler.com"]
        XCTAssertTrue(emailLink.waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["support@baldtraveler.com"].exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

    @MainActor
    private func launchApp(seedScenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment[uiTestScenarioEnvironmentKey] = seedScenario
        app.launch()
        return app
    }
}
