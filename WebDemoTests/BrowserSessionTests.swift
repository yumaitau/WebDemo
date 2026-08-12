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
}
