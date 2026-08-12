//
//  WindowChrome.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import AppKit
import SwiftUI

/// Applies the demo chrome settings to the real `NSWindow` behind the SwiftUI scene.
///
/// The settings arrive as plain properties rather than being read out of the
/// session, so SwiftUI sees a changed representable and calls `updateNSView`.
struct WindowChrome: NSViewRepresentable {
    var displayMode: DisplayMode
    var hideTitleBar: Bool
    var disableRounding: Bool
    var disableShadow: Bool
    var aspectRatio: AspectRatio

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        applyWhenAttached(to: view, coordinator: context.coordinator)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        applyWhenAttached(to: view, coordinator: context.coordinator)
    }

    /// A view has no window during `makeNSView`, and reshaping one mid-update
    /// fights SwiftUI's own layout pass, so both paths land on the next turn.
    private func applyWhenAttached(to view: NSView, coordinator: Coordinator) {
        let settings = self
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            settings.configure(window)
            coordinator.applyFullScreen(settings.displayMode == .presentation, to: window)
        }
    }

    private func configure(_ window: NSWindow) {
        let isFullScreen = window.styleMask.contains(.fullScreen)
        let mask = resolvedStyleMask
        if !isFullScreen, window.styleMask != mask {
            window.styleMask = mask
        }

        let effectiveHideTitleBar = displayMode == .presentation || hideTitleBar
        if window.styleMask.contains(.titled) {
            window.titlebarAppearsTransparent = effectiveHideTitleBar
            window.titleVisibility = effectiveHideTitleBar ? .hidden : .visible
            for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
                window.standardWindowButton(button)?.isHidden = effectiveHideTitleBar
            }
        }

        // Borderless leaves no titlebar to drag by, so let dead space in the page
        // stand in for one. WebKit consumes its own mouse events either way.
        window.isMovableByWindowBackground = displayMode == .standard && hideTitleBar

        // Presentation mode draws the browser card's shadow in SwiftUI instead.
        window.hasShadow = displayMode == .standard && !disableShadow
        window.invalidateShadow()

        // Last, so the content rect is measured against the style mask just set -
        // showing or hiding the titlebar changes the content height by ~28pt.
        applyAspectRatio(to: window, ratio: displayMode == .presentation ? .free : aspectRatio)
    }

    /// Constrains the *content* area, which is the page, and resizes once so the
    /// choice takes effect immediately rather than at the next drag.
    private func applyAspectRatio(to window: NSWindow, ratio: AspectRatio) {
        guard let ratio = ratio.size else {
            // Mutually exclusive in AppKit: setting the increments clears any
            // aspect constraint currently in force.
            window.contentResizeIncrements = NSSize(width: 1, height: 1)
            return
        }

        window.contentAspectRatio = ratio

        var content = window.contentRect(forFrameRect: window.frame)
        guard content.width > 0, content.height > 0 else { return }

        let wanted = ratio.width / ratio.height
        guard abs(content.width / content.height - wanted) > 0.001 else { return }

        content.size.height = (content.width / wanted).rounded()
        var frame = window.frameRect(forContentRect: content)

        // Keep it on screen: if the height no longer fits, drive from the height
        // and let the width follow instead.
        if let visible = (window.screen ?? NSScreen.main)?.visibleFrame, frame.height > visible.height {
            let chrome = frame.height - content.height
            content.size.height = (visible.height - chrome).rounded()
            content.size.width = (content.height * wanted).rounded()
            frame = window.frameRect(forContentRect: content)
        }

        // Anchor the top-left, since that is the corner a window is positioned by.
        frame.origin.x = window.frame.origin.x
        frame.origin.y = window.frame.maxY - frame.height
        window.setFrame(frame, display: true, animate: false)
    }

    /// macOS rounds a window's corners because it is `.titled`, and nothing an app
    /// can do squares a titled window off - a transparent background and a zeroed
    /// content-layer radius both leave the window server's corner mask in place.
    /// Borderless is therefore the only route to square corners, and it takes the
    /// titlebar with it, which is why squaring the corners is only offered once the
    /// top bar is already hidden.
    ///
    /// `.resizable` keeps the borderless window resizable by its edges.
    ///
    /// Known limitation of the square-corner mode: a borderless window answers
    /// false to `canBecomeKeyWindow`, so once you click away to another app,
    /// clicking this window does not bring it back - use Cmd-Tab or the Dock.
    /// Those two getters are read-only and the window belongs to SwiftUI, so the
    /// only override point is an `object_setClass` onto a runtime subclass. That
    /// was tried and abandoned: KVO implements itself by isa-swizzling, SwiftUI's
    /// hosting view observes the window, and swizzling on top corrupts KVO's
    /// bookkeeping - it crashed in `-[NSView _setWindow:]` on every launch.
    private var resolvedStyleMask: NSWindow.StyleMask {
        if displayMode == .presentation {
            return [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        }

        if hideTitleBar && disableRounding {
            return [.borderless, .resizable]
        }

        var mask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]
        if hideTitleBar {
            mask.insert(.fullSizeContentView)
        }
        return mask
    }

    final class Coordinator {
        private var requestedFullScreen: Bool?

        /// Native full-screen transitions are asynchronous. Remember the requested
        /// state so unrelated SwiftUI updates cannot immediately toggle it back.
        func applyFullScreen(_ shouldBeFullScreen: Bool, to window: NSWindow) {
            guard requestedFullScreen != shouldBeFullScreen else { return }
            requestedFullScreen = shouldBeFullScreen

            let isFullScreen = window.styleMask.contains(.fullScreen)
            guard isFullScreen != shouldBeFullScreen else { return }
            window.toggleFullScreen(nil)
        }
    }
}
