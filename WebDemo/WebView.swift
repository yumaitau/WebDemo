//
//  WebView.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI
import WebKit

/// Hosts the one `WKWebView`. Configuration is pushed from `BrowserSession`
/// rather than pulled here, so a menu toggle reaches the live view directly.
struct WebView: NSViewRepresentable {
    @Environment(BrowserSession.self) private var session

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.uiDelegate = context.coordinator
        session.attach(webView)
        context.coordinator.startInputMonitor(for: session)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        // Nothing to pull: the session pushes chrome and navigation settings
        // straight onto the view it was handed in `attach(_:)`.
    }

    final class Coordinator: NSObject, WKUIDelegate {
        private var inputMonitor: Any?

        /// Catches the two inputs the menu bar cannot express.
        ///
        /// Mouse buttons 4 and 5 arrive as `otherMouseUp` carrying button numbers
        /// 3 and 4, and WebKit renders the page out of process so it never
        /// forwards those buttons back. Cmd-= is the unshifted twin of Cmd-+;
        /// browsers bind both, but a SwiftUI `Button` carries only one shortcut,
        /// so the menu takes Cmd-+ and this takes Cmd-=.
        func startInputMonitor(for session: BrowserSession) {
            guard inputMonitor == nil else { return }

            inputMonitor = NSEvent.addLocalMonitorForEvents(matching: [.otherMouseUp, .keyDown]) { [weak session] event in
                guard let session else { return event }

                if event.type == .keyDown {
                    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
                    guard flags.contains(.command),
                          !flags.contains(.shift),
                          !flags.contains(.option),
                          !flags.contains(.control),
                          event.charactersIgnoringModifiers == "=" else { return event }
                    session.zoomIn()
                    return nil
                }

                guard session.mouseButtonNavigationEnabled else { return event }

                switch event.buttonNumber {
                case 3:
                    session.goBack()
                    return nil
                case 4:
                    session.goForward()
                    return nil
                default:
                    return event
                }
            }
        }

        deinit {
            if let inputMonitor {
                NSEvent.removeMonitor(inputMonitor)
            }
        }

        /// Keeps `target="_blank"` links in the same view. A demo should never
        /// dead-end on a link that silently opens nothing.
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}
