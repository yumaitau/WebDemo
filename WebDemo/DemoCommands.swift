//
//  DemoCommands.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI

/// The Options menu: everything the launch screen offered, still live, plus the
/// navigation and zoom the stripped-down window has nowhere else to put.
struct DemoCommands: Commands {
    @Bindable var session: BrowserSession

    var body: some Commands {
        CommandMenu("Options") {
            Button("Back") { session.goBack() }
                .keyboardShortcut("[", modifiers: .command)
                .disabled(!session.canGoBack)

            Button("Forward") { session.goForward() }
                .keyboardShortcut("]", modifiers: .command)
                .disabled(!session.canGoForward)

            Button("Reload") { session.reload() }
                .keyboardShortcut("r", modifiers: .command)

            Divider()

            Button("Zoom In") { session.zoomIn() }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(!session.canZoomIn)

            Button("Zoom Out") { session.zoomOut() }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(!session.canZoomOut)

            Button("Actual Size") { session.resetZoom() }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(session.zoom == 1.0)

            Picker("Zoom Level", selection: $session.zoom) {
                ForEach(BrowserSession.zoomStops, id: \.self) { stop in
                    Text(BrowserSession.zoomTitle(for: stop)).tag(stop)
                }
            }

            Divider()

            Picker("Display Mode", selection: $session.displayMode) {
                ForEach(DisplayMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }

            Picker("Appearance", selection: $session.appearance) {
                ForEach(AppearanceMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }

            Picker("Aspect Ratio", selection: $session.aspectRatio) {
                ForEach(AspectRatio.allCases) { ratio in
                    Text(ratio.title).tag(ratio)
                }
            }
            .disabled(session.displayMode == .presentation)

            if session.displayMode == .presentation {
                Picker("Presentation Background", selection: $session.presentationBackgroundKind) {
                    ForEach(PresentationBackgroundKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }

                if session.presentationBackgroundKind == .colour {
                    ColorPicker(
                        "Background Colour",
                        selection: $session.presentationBackgroundColour,
                        supportsOpacity: false
                    )
                } else {
                    Button("Choose Background Image...") {
                        session.choosePresentationBackgroundImage()
                    }
                }

                Picker("Top Padding", selection: $session.presentationPaddingTop) {
                    presentationPaddingValues
                }

                Picker("Right Padding", selection: $session.presentationPaddingRight) {
                    presentationPaddingValues
                }

                Picker("Bottom Padding", selection: $session.presentationPaddingBottom) {
                    presentationPaddingValues
                }

                Picker("Left Padding", selection: $session.presentationPaddingLeft) {
                    presentationPaddingValues
                }
            }

            Divider()

            Toggle("Disable Top Bar", isOn: $session.hideTitleBar)
                .disabled(session.displayMode == .presentation)
            Toggle("Disable Window Rounding", isOn: $session.disableWindowRounding)
                .disabled(session.displayMode == .standard && !session.hideTitleBar)
            Toggle("Disable Window Shadow", isOn: $session.disableWindowShadow)
            Toggle("Disable Loading Bar", isOn: $session.hideLoadingBar)
            Toggle("Hide Scroll Bars", isOn: $session.hideScrollBars)

            Divider()

            Toggle("Swipe to Navigate", isOn: $session.swipeNavigationEnabled)
            Toggle("Mouse Buttons Navigate", isOn: $session.mouseButtonNavigationEnabled)
        }
    }

    @ViewBuilder
    private var presentationPaddingValues: some View {
        ForEach(BrowserSession.presentationPaddingStops, id: \.self) { value in
            Text("\(Int(value)) pt").tag(value)
        }
    }
}
