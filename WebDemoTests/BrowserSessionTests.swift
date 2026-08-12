import AppKit
import XCTest
@testable import WebDemo

@MainActor
final class BrowserSessionTests: XCTestCase {
    func testPresentationConfigurationStartsInStandardColourMode() {
        let session = BrowserSession()

        XCTAssertEqual(session.displayMode, .standard)
        XCTAssertEqual(session.presentationBackgroundKind, .colour)
        XCTAssertNil(session.presentationBackgroundImage)
        XCTAssertNil(session.presentationBackgroundImageName)
    }

    func testUsingAnImageMakesItTheActivePresentationBackground() {
        let session = BrowserSession()
        let image = NSImage(size: NSSize(width: 2, height: 2))

        session.usePresentationBackgroundImage(image, named: "Known background.png")

        XCTAssertEqual(session.presentationBackgroundKind, .image)
        XCTAssertTrue(session.presentationBackgroundImage === image)
        XCTAssertEqual(session.presentationBackgroundImageName, "Known background.png")
    }

    func testPresentationPaddingDefaultsToFortyPointsAndEachEdgeChangesIndependently() {
        let session = BrowserSession()

        XCTAssertEqual(session.presentationPadding.top, 40)
        XCTAssertEqual(session.presentationPadding.trailing, 40)
        XCTAssertEqual(session.presentationPadding.bottom, 40)
        XCTAssertEqual(session.presentationPadding.leading, 40)

        session.presentationPaddingTop = 24
        session.presentationPaddingRight = 48
        session.presentationPaddingBottom = 72
        session.presentationPaddingLeft = 96

        XCTAssertEqual(session.presentationPadding.top, 24)
        XCTAssertEqual(session.presentationPadding.trailing, 48)
        XCTAssertEqual(session.presentationPadding.bottom, 72)
        XCTAssertEqual(session.presentationPadding.leading, 96)
    }
}
