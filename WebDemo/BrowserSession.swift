//
//  BrowserSession.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import AppKit
import Foundation
import Observation
import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// Whether the page owns the window or sits inside a full-screen presentation.
enum DisplayMode: String, CaseIterable, Identifiable {
    case standard
    case presentation

    var id: Self { self }

    var title: String {
        switch self {
        case .standard: "Standard"
        case .presentation: "Presentation"
        }
    }
}

/// The surface shown around the browser card in Presentation mode.
enum PresentationBackgroundKind: String, CaseIterable, Identifiable {
    case colour
    case image

    var id: Self { self }

    var title: String {
        switch self {
        case .colour: "Colour"
        case .image: "Image"
        }
    }
}

/// How the page should resolve `prefers-color-scheme`.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: Self { self }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// `nil` hands the choice back to the system setting.
    ///
    /// This drives SwiftUI's colour scheme rather than the window's `NSAppearance`
    /// directly, because SwiftUI pins an explicit appearance on the host view that
    /// wraps an `NSViewRepresentable`. That pin beats anything inherited from the
    /// window, so setting the window alone leaves the page on the old scheme.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Fixed proportions for the page area, so a recording comes out at an exact
/// ratio instead of whatever the window happened to be dragged to.
enum AspectRatio: String, CaseIterable, Identifiable {
    case free
    case sixteenByNine
    case sixteenByTen
    case threeByTwo
    case fourByThree
    case oneByOne
    case nineBySixteen

    var id: Self { self }

    var title: String {
        switch self {
        case .free: "Free"
        case .sixteenByNine: "16:9"
        case .sixteenByTen: "16:10"
        case .threeByTwo: "3:2"
        case .fourByThree: "4:3"
        case .oneByOne: "1:1"
        case .nineBySixteen: "9:16"
        }
    }

    /// `nil` leaves the window free to be dragged to any size.
    var size: CGSize? {
        switch self {
        case .free: nil
        case .sixteenByNine: CGSize(width: 16, height: 9)
        case .sixteenByTen: CGSize(width: 16, height: 10)
        case .threeByTwo: CGSize(width: 3, height: 2)
        case .fourByThree: CGSize(width: 4, height: 3)
        case .oneByOne: CGSize(width: 1, height: 1)
        case .nineBySixteen: CGSize(width: 9, height: 16)
        }
    }
}

/// Everything the demo window needs: which chrome the user wants stripped, which
/// navigation inputs are live, and the page being presented.
///
/// One window, one session - the launch screen, the menu bar and the window
/// configurator all read and write this single object.
@Observable
final class BrowserSession {

    // MARK: - Display

    /// Standard keeps the existing edge-to-edge window; Presentation frames it.
    var displayMode: DisplayMode = .standard

    var presentationBackgroundKind: PresentationBackgroundKind = .colour
    var presentationBackgroundColour = Color(red: 0.08, green: 0.10, blue: 0.15)
    private(set) var presentationBackgroundImage: NSImage?
    private(set) var presentationBackgroundImageName: String?

    /// Practical point values for the four Presentation frame controls.
    static let presentationPaddingStops: [CGFloat] = [
        0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 120, 160, 200, 240, 320,
    ]

    var presentationPaddingTop: CGFloat = 40
    var presentationPaddingRight: CGFloat = 40
    var presentationPaddingBottom: CGFloat = 40
    var presentationPaddingLeft: CGFloat = 40

    var presentationPadding: EdgeInsets {
        EdgeInsets(
            top: presentationPaddingTop,
            leading: presentationPaddingLeft,
            bottom: presentationPaddingBottom,
            trailing: presentationPaddingRight
        )
    }

    func usePresentationBackgroundImage(_ image: NSImage, named name: String) {
        presentationBackgroundImage = image
        presentationBackgroundImageName = name
        presentationBackgroundKind = .image
    }

    /// Presents the system picker, which grants the sandbox temporary read access.
    /// The image is retained in memory, so no broader or persistent file access is needed.
    func choosePresentationBackgroundImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            guard let image = NSImage(contentsOf: url) else {
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = "The background image could not be opened."
                alert.informativeText = "Choose a valid image file and try again."
                alert.runModal()
                return
            }

            self?.usePresentationBackgroundImage(image, named: url.lastPathComponent)
        }
    }

    // MARK: - Window chrome

    /// Strip the titlebar so the page fills the window edge to edge.
    var hideTitleBar = true

    /// Square off the window corners. macOS only rounds *titled* windows, so
    /// this is implemented by dropping to a borderless style mask.
    var disableWindowRounding = false

    /// Drop the drop shadow, so nothing bleeds outside the window in a capture.
    var disableWindowShadow = false

    /// Hide the thin progress bar that tracks page loading.
    var hideLoadingBar = false

    /// Suppress the page's own scrollbars, which otherwise flash in a recording.
    var hideScrollBars = false {
        didSet { applyScrollBarVisibility() }
    }

    /// What the page sees as `prefers-color-scheme`.
    var appearance: AppearanceMode = .system

    /// Locks the page area to fixed proportions.
    var aspectRatio: AspectRatio = .free

    // MARK: - Navigation inputs

    /// Two-finger trackpad swipe to go back and forward.
    var swipeNavigationEnabled = true {
        didSet { webView?.allowsBackForwardNavigationGestures = swipeNavigationEnabled }
    }

    /// The mouse's fourth and fifth buttons, where a mouse has them.
    var mouseButtonNavigationEnabled = true

    // MARK: - Page

    /// `nil` while the launch screen is showing.
    private(set) var loadedURL: URL?

    private(set) var canGoBack = false
    private(set) var canGoForward = false

    private(set) var isLoading = false
    private(set) var loadingProgress: Double = 0

    /// `true` once a URL has been opened, i.e. the window is presenting.
    var isPresenting: Bool { loadedURL != nil }

    @ObservationIgnored private var webView: WKWebView?
    @ObservationIgnored private var observations: [NSKeyValueObservation] = []

    // MARK: - Presenting

    /// Leave the launch screen and present `url`.
    func open(_ url: URL) {
        loadedURL = url
        // The web view usually does not exist yet - it is built in response to
        // this change, and picks the URL up in `attach(_:)`.
        webView?.load(URLRequest(url: url))
    }

    /// Hand the live web view to the session so the menu bar can drive it.
    /// Called once, when AppKit has built the view.
    func attach(_ webView: WKWebView) {
        self.webView = webView
        webView.allowsBackForwardNavigationGestures = swipeNavigationEnabled
        webView.pageZoom = zoom
        applyScrollBarVisibility()

        // WebKit mutates these on the main thread, so the notifications arrive here.
        // No `.initial`: a fresh web view has nothing to report yet, and firing
        // during the SwiftUI update that created it would be a write inside a read.
        observations = [
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.canGoBack = view.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.canGoForward = view.canGoForward }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.isLoading = view.isLoading }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                MainActor.assumeIsolated { self?.loadingProgress = view.estimatedProgress }
            },
        ]

        if let loadedURL {
            webView.load(URLRequest(url: loadedURL))
        }
    }

    // MARK: - Navigating

    func goBack() {
        guard canGoBack else { return }
        webView?.goBack()
    }

    func goForward() {
        guard canGoForward else { return }
        webView?.goForward()
    }

    func reload() {
        webView?.reload()
    }

    // MARK: - Zoom

    /// The stops browsers conventionally step through, so a demo lands on round
    /// numbers rather than wherever repeated multiplication left it. Stepping and
    /// picking a level both come from this list, so a chosen level always matches
    /// a stop and the two controls stay in agreement.
    static let zoomStops: [CGFloat] = [0.5, 0.67, 0.75, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]

    /// Set directly to jump to a level, or moved a stop at a time by the buttons.
    var zoom: CGFloat = 1.0 {
        didSet { webView?.pageZoom = zoom }
    }

    var canZoomIn: Bool { zoom < Self.zoomStops[Self.zoomStops.count - 1] }
    var canZoomOut: Bool { zoom > Self.zoomStops[0] }

    func zoomIn() {
        zoom = Self.zoomStops.first { $0 > zoom } ?? zoom
    }

    func zoomOut() {
        zoom = Self.zoomStops.last { $0 < zoom } ?? zoom
    }

    func resetZoom() {
        zoom = 1.0
    }

    /// "125%" for 1.25. Rounded rather than truncated, so 0.67 does not read 66%.
    static func zoomTitle(for value: CGFloat) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    // MARK: - Scrollbars

    private static let scrollBarStyleID = "webdemo-hide-scrollbars"

    /// Applies to the page on screen now, and - via a user script - to every page
    /// loaded afterwards. Only ever one script, so clearing them all is safe.
    private func applyScrollBarVisibility() {
        guard let webView else { return }

        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()

        if hideScrollBars {
            controller.addUserScript(
                WKUserScript(
                    source: Self.scrollBarScript(hidden: true),
                    injectionTime: .atDocumentStart,
                    forMainFrameOnly: false
                )
            )
        }

        webView.evaluateJavaScript(Self.scrollBarScript(hidden: hideScrollBars), completionHandler: nil)
    }

    private static func scrollBarScript(hidden: Bool) -> String {
        guard hidden else {
            return """
            (function () {
              var existing = document.getElementById('\(scrollBarStyleID)');
              if (existing) { existing.remove(); }
            })();
            """
        }

        // At document start there is no <head> yet, hence the documentElement fallback.
        return """
        (function () {
          if (document.getElementById('\(scrollBarStyleID)')) { return; }
          var style = document.createElement('style');
          style.id = '\(scrollBarStyleID)';
          style.textContent =
            '::-webkit-scrollbar { display: none !important; width: 0 !important; height: 0 !important; }' +
            'html, body { scrollbar-width: none !important; }';
          (document.head || document.documentElement).appendChild(style);
        })();
        """
    }
}

extension BrowserSession {

    /// Turn what someone typed into something `WKWebView` can load.
    ///
    /// Anything already carrying `://` is taken as-is. A bare host gets a scheme
    /// added: `http` for loopback, since a demo pointed at a local dev server is
    /// the common case and those rarely have a certificate, `https` for the rest.
    /// Returns `nil` for input that cannot make a URL at all.
    static func normalisedURL(from input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.contains("://") {
            return URL(string: trimmed)
        }

        let isLoopback = trimmed.hasPrefix("localhost")
            || trimmed.hasPrefix("127.0.0.1")
            || trimmed.hasPrefix("[::1]")
        return URL(string: (isLoopback ? "http://" : "https://") + trimmed)
    }
}
