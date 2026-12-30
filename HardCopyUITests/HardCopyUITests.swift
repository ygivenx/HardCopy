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
    }

    func testDeniedCameraOffersSettings() {
        launch("-uiTestCameraDenied")

        XCTAssertTrue(app.staticTexts["Camera access is off"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Open Settings"].isHittable)
        XCTAssertFalse(app.buttons["Scan page"].isEnabled)
        capture("Camera denied, light")

        launch("-uiTestCameraDenied", "-uiTestDark")
        XCTAssertTrue(app.staticTexts["Camera access is off"].waitForExistence(timeout: 10))
        assertDark()
        capture("Camera denied, dark")
    }

    func testBlankPageStaysOnCamera() {
        launch("-uiTestBlankPage")
        app.buttons["Scan page"].tap()

        XCTAssertTrue(app.staticTexts["No text found. Move closer or turn on the light."].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Retake"].exists)
        XCTAssertTrue(app.buttons["Scan page"].isEnabled)
        capture("No text found")
    }

    func testRetakeReturnsToCamera() {
        scanSamplePage()
        app.buttons["Retake"].tap()

        XCTAssertTrue(app.buttons["Retake"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Scan page"].isHittable)
    }

    func testTappedSentenceIsSavedAndCanBeUndone() {
        scanSamplePage()
        tapPageText()
        capture("One sentence picked")

        app.buttons["Save and copy 1 sentence"].tap()
        XCTAssertTrue(app.staticTexts["Copied and saved"].waitForExistence(timeout: 5))
        capture("Saved")

        app.buttons["Undo"].tap()
        XCTAssertTrue(app.buttons["Save and copy 1 sentence"].waitForExistence(timeout: 5))
        app.buttons["Save and copy 1 sentence"].tap()
        XCTAssertTrue(app.buttons["Library"].waitForExistence(timeout: 5))

        app.buttons["Library"].tap()
        XCTAssertTrue(app.staticTexts["No book"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "Edit passage").count, 1)
    }

    func testBookStaysSetAndLibraryCanBeEdited() {
        launch("-uiTestSamplePage")
        app.buttons["book"].tap()
        let field = app.textFields["New book title"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("The Hobbit")
        capture("Book picker")
        app.buttons["Add"].tap()
        XCTAssertTrue(app.buttons["Book: The Hobbit"].waitForExistence(timeout: 5))
        capture("Camera")

        for _ in 1...2 {
            scan()
            app.buttons["Save and copy the whole page"].tap()
            XCTAssertTrue(app.staticTexts["Copied and saved to The Hobbit"].waitForExistence(timeout: 5))
        }

        app.buttons["Library"].tap()
        let editButtons = app.buttons.matching(identifier: "Edit passage")
        XCTAssertTrue(editButtons.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["The Hobbit"].exists)

        editButtons.firstMatch.tap()
        let text = app.textViews["Passage text"]
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        XCTAssertTrue((text.value as? String ?? "").contains("adventure"))
        capture("Edit passage")
        text.tap()
        text.typeText("zebra ")
        app.buttons["Done"].tap()
        XCTAssertTrue(text.waitForNonExistence(timeout: 5))

        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("zebra")
        XCTAssertTrue(waitForCount(1, of: editButtons))
        capture("Library search")

        editButtons.firstMatch.tap()
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["Delete passage"].tap()
        XCTAssertTrue(app.staticTexts["Passage deleted"].waitForExistence(timeout: 5))
        app.buttons["Undo"].tap()
        XCTAssertTrue(waitForCount(1, of: editButtons))
    }

    func testDarkMode() {
        launch("-uiTestSamplePage", "-uiTestDark")
        scan()
        tapPageText()
        assertDark()
        capture("Pick, dark")

        app.buttons["Save and copy 1 sentence"].tap()
        XCTAssertTrue(app.buttons["Library"].waitForExistence(timeout: 5))
        app.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["Edit passage"].waitForExistence(timeout: 5))
        assertDark()
        capture("Library, dark")
    }

    private func launch(_ arguments: String...) {
        app.launchArguments = arguments
        app.launch()
    }

    private func scanSamplePage() {
        launch("-uiTestSamplePage")
        scan()
    }

    private func scan() {
        app.buttons["Scan page"].tap()
        XCTAssertTrue(app.buttons["Save and copy the whole page"].waitForExistence(timeout: 20))
    }

    /// Taps the middle of the screen, which the sample page's text fills.
    private func tapPageText() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Save and copy 1 sentence"].waitForExistence(timeout: 5))
    }

    private func waitForCount(_ count: Int, of query: XCUIElementQuery) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == %d", count), object: query)
        return XCTWaiter.wait(for: [expectation], timeout: 5) == .completed
    }

    /// Checks the screen's left edge, halfway down, where only the background shows.
    private func assertDark() {
        guard let image = app.screenshot().image.cgImage,
              let context = CGContext(
                data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return XCTFail("No screenshot") }
        context.draw(image, in: CGRect(x: -4, y: -image.height / 2, width: image.width, height: image.height))
        guard let red = context.data?.load(as: UInt8.self) else { return XCTFail("No pixel") }
        XCTAssertLessThan(red, 80)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
