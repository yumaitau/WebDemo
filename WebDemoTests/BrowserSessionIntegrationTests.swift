import WebKit
import XCTest
@testable import WebDemo

@MainActor
final class BrowserSessionIntegrationTests: XCTestCase {
    func testHidingScrollBarsMutatesTheLoadedDocumentWithoutReloadingIt() async throws {
        let session = BrowserSession()
        let webView = WKWebView(frame: .zero)
        session.attach(webView)
        webView.loadHTMLString(
            """
            <!doctype html>
            <html>
              <body style="min-height: 200vh">
                <script>window.documentIdentity = Math.random().toString(36)</script>
              </body>
            </html>
            """,
            baseURL: nil
        )

        try await waitUntil("the document identity was created") {
            try await webView.evaluateJavaScript(
                "typeof window.documentIdentity === 'string'"
            ) as? Bool == true
        }
        let identityBefore = try await webView.evaluateJavaScript("window.documentIdentity") as? String

        session.hideScrollBars = true

        try await waitUntil("the scrollbar rule was injected") {
            try await webView.evaluateJavaScript(
                "document.getElementById('webdemo-hide-scrollbars')?.textContent.includes('::-webkit-scrollbar') === true"
            ) as? Bool == true
        }
        let identityAfter = try await webView.evaluateJavaScript("window.documentIdentity") as? String

        XCTAssertNotNil(identityBefore)
        XCTAssertEqual(identityAfter, identityBefore)
    }

    private func waitUntil(
        _ description: String,
        condition: @escaping @MainActor () async throws -> Bool
    ) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(5))

        while clock.now < deadline {
            if try await condition() { return }
            try await Task.sleep(for: .milliseconds(10))
        }

        XCTFail("Timed out waiting for \(description)")
    }
}
