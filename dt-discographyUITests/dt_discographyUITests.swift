//
//  dt_discographyUITests.swift
//  dt-discographyUITests
//
//  Created by Jose A. Mena on 3/27/24.
//

import XCTest

final class dt_discographyUITests: XCTestCase {
    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor func testWelcomeJam() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Practice Jam"].exists)
        let key = app.buttons["jamKey60"]
        XCTAssertTrue(key.isEnabled)
        key.tap()

        app.buttons["demoJam"].tap()
        XCTAssertTrue(app.staticTexts["jamStatus"].label.contains("Playing the demo"))
        app.buttons["stopJam"].tap()

        app.buttons["startJam"].tap()
        let firstTurn = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Your turn")).firstMatch
        XCTAssertTrue(firstTurn.waitForExistence(timeout: 6))
        key.tap()

        let replay = app.buttons["replayJam"]
        XCTAssertTrue(replay.waitForExistence(timeout: 35))
        replay.tap()
        XCTAssertTrue(app.staticTexts["jamStatus"].label.contains("Playing your jam"))
        app.buttons["stopJam"].tap()
        XCTAssertTrue(app.buttons["startJam"].isEnabled)
    }

    @MainActor func testLaunchPerformance() throws {
        if #available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 7.0, *) {
            // This measures how long it takes to launch your application.
            measure(metrics: [XCTApplicationLaunchMetric()]) {
                XCUIApplication().launch()
            }
        }
    }
}
