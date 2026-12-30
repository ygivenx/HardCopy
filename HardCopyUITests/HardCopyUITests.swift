//
//  HardCopyUITests.swift
//  HardCopyUITests
//
//  Created by rsingh on 3/26/25.
//

import XCTest

/// These tests scan a bundled image, because the simulator has no camera.
@MainActor
final class HardCopyUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
    }

    func testDeniedCameraOffersSettings() {
        launch("-uiTestCameraDenied")

        XCTAssertTrue(app.staticTexts["Camera access is off"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Open Settings"].isHittable)
        XCTAssertFalse(app.buttons["Scan"].exists)
        capture("Camera denied, light")

        XCUIDevice.shared.appearance = .dark
        capture("Camera denied, dark")
    }

    func testBlankPageStaysOnCamera() {
        launch("-uiTestBlankPage")
        app.buttons["Scan"].tap()

        XCTAssertTrue(app.staticTexts["No text found. Move closer or add light."].waitForExistence(timeout: 20))
        XCTAssertFalse(app.textViews["scannedText"].exists)
        XCTAssertTrue(app.buttons["Scan"].isEnabled)
        capture("No text found")
    }

    func testRetakeReturnsToCamera() {
        scanSamplePage()
        XCTAssertFalse(app.buttons["Scan"].exists)

        app.buttons["Retake"].tap()

        XCTAssertTrue(app.buttons["Scan"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.textViews["scannedText"].exists)
    }

    func testSourceCanBeEditedAndRemoved() {
        scanSamplePage()
        app.buttons["Add Source"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("The Hobbit")
        app.buttons["Done"].tap()

        XCTAssertTrue(app.staticTexts["The Hobbit"].waitForExistence(timeout: 5))
        app.buttons["Edit source"].tap()
        XCTAssertTrue(app.navigationBars["Edit Source"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields.firstMatch.value as? String, "The Hobbit")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Edit Source"].waitForNonExistence(timeout: 5))

        app.buttons["Remove source"].tap()
        XCTAssertTrue(app.buttons["Add Source"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Add Source"].waitForExistence(timeout: 2))
    }

    func testSelectionSurvivesChoosingATag() {
        scanSamplePage()
        let text = app.textViews["scannedText"]
        let fullText = text.value as? String ?? ""
        XCTAssertTrue(app.buttons["Save all text"].exists)

        text.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 60, dy: 40))
            .doubleTap()
        XCTAssertTrue(app.buttons["Save selected text"].waitForExistence(timeout: 5))

        app.buttons["quote"].tap()
        XCTAssertTrue(app.buttons["Save selected text"].exists)
        capture("Selected text with a tag")

        app.buttons["Save selected text"].tap()
        XCTAssertTrue(app.buttons["Scan"].waitForExistence(timeout: 10))
        app.buttons["View saved snippets"].tap()
        XCTAssertTrue(app.navigationBars["Saved Snippets"].waitForExistence(timeout: 5))

        let saved = app.cells.firstMatch.staticTexts.firstMatch.label
        XCTAssertFalse(saved.isEmpty)
        XCTAssertLessThan(saved.count, fullText.count)
        XCTAssertTrue(fullText.contains(saved))
    }

    func testResultsInDarkMode() {
        XCUIDevice.shared.appearance = .dark
        scanSamplePage()
        capture("Results, dark")

        app.buttons["Retake"].tap()
        XCTAssertTrue(app.buttons["Scan"].waitForExistence(timeout: 5))
        capture("Camera, dark")
    }

    private func launch(_ argument: String) {
        app.launchArguments = [argument]
        app.launch()
    }

    private func scanSamplePage() {
        launch("-uiTestSamplePage")
        app.buttons["Scan"].tap()
        XCTAssertTrue(app.textViews["scannedText"].waitForExistence(timeout: 20))
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
