//
//  LaunchView.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI

/// Asks for the URL and the window chrome to strip, then hands off to the web view.
/// Every option here is also live in the Options menu once presenting.
struct LaunchView: View {
    @Environment(BrowserSession.self) private var session
    @State private var input = ""
    @FocusState private var urlFieldFocused: Bool

    private var destination: URL? {
        BrowserSession.normalisedURL(from: input)
    }

    private var canOpen: Bool {
        guard destination != nil else { return false }
        return session.displayMode != .presentation
            || session.presentationBackgroundKind != .image
            || session.presentationBackgroundImage != nil
    }

    var body: some View {
        @Bindable var session = session

        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("WebDemo")
                    .font(.largeTitle.weight(.semibold))
                Text("A browser with nothing in the way.")
                    .foregroundStyle(.secondary)
            }

            TextField("example.com", text: $input)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .focused($urlFieldFocused)
                .onSubmit(open)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text("Mode")
                    Picker("Mode", selection: $session.displayMode) {
                        ForEach(DisplayMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityIdentifier("display-mode")
                }

                if session.displayMode == .presentation {
                    HStack(spacing: 10) {
                        Text("Background")
                        Picker("Background", selection: $session.presentationBackgroundKind) {
                            ForEach(PresentationBackgroundKind.allCases) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                        .accessibilityIdentifier("presentation-background-kind")
                    }

                    if session.presentationBackgroundKind == .colour {
                        ColorPicker(
                            "Background colour",
                            selection: $session.presentationBackgroundColour,
                            supportsOpacity: false
                        )
                        .accessibilityIdentifier("presentation-background-colour")
                    } else {
                        HStack(spacing: 10) {
                            Button("Choose Image...") {
                                session.choosePresentationBackgroundImage()
                            }
                            .accessibilityIdentifier("choose-presentation-background-image")

                            Text(session.presentationBackgroundImageName ?? "No image selected")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .accessibilityIdentifier("presentation-background-image-name")
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Web view padding")

                        Grid(horizontalSpacing: 16, verticalSpacing: 8) {
                            GridRow {
                                presentationPaddingPicker(
                                    "Top",
                                    selection: $session.presentationPaddingTop,
                                    identifier: "presentation-padding-top"
                                )
                                presentationPaddingPicker(
                                    "Right",
                                    selection: $session.presentationPaddingRight,
                                    identifier: "presentation-padding-right"
                                )
                            }

                            GridRow {
                                presentationPaddingPicker(
                                    "Bottom",
                                    selection: $session.presentationPaddingBottom,
                                    identifier: "presentation-padding-bottom"
                                )
                                presentationPaddingPicker(
                                    "Left",
                                    selection: $session.presentationPaddingLeft,
                                    identifier: "presentation-padding-left"
                                )
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Toggle("Disable top bar", isOn: $session.hideTitleBar)
                    .disabled(session.displayMode == .presentation)

                Toggle("Disable window rounding", isOn: $session.disableWindowRounding)
                    .disabled(session.displayMode == .standard && !session.hideTitleBar)
                Group {
                    if session.displayMode == .presentation {
                        Text("Presentation mode enters full screen and applies rounding to the browser frame.")
                    } else if !session.hideTitleBar {
                        Text("macOS rounds every window that has a top bar.")
                    } else if session.disableWindowRounding {
                        Text("Square corners need a borderless window, so clicking it from another app will not bring it back. Use Cmd-Tab.")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 20)
                .fixedSize(horizontal: false, vertical: true)

                Toggle("Disable window shadow", isOn: $session.disableWindowShadow)
                Toggle("Disable loading bar", isOn: $session.hideLoadingBar)
                Toggle("Hide scroll bars", isOn: $session.hideScrollBars)

                HStack(spacing: 10) {
                    Text("Appearance")
                    Picker("Appearance", selection: $session.appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
                .padding(.top, 6)

                HStack(spacing: 10) {
                    Text("Aspect ratio")
                    Picker("Aspect ratio", selection: $session.aspectRatio) {
                        ForEach(AspectRatio.allCases) { ratio in
                            Text(ratio.title).tag(ratio)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                    .disabled(session.displayMode == .presentation)

                    Text("Zoom")
                        .padding(.leading, 8)
                    Picker("Zoom", selection: $session.zoom) {
                        ForEach(BrowserSession.zoomStops, id: \.self) { stop in
                            Text(BrowserSession.zoomTitle(for: stop)).tag(stop)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
            }

            HStack {
                Text("Adjust any of these later from the Options menu.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Open", action: open)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canOpen)
            }
        }
        .padding(32)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { urlFieldFocused = true }
    }

    private func open() {
        guard canOpen, let destination else { return }
        session.open(destination)
    }

    private func presentationPaddingPicker(
        _ title: String,
        selection: Binding<CGFloat>,
        identifier: String
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .frame(width: 52, alignment: .leading)

            Picker(title, selection: selection) {
                ForEach(BrowserSession.presentationPaddingStops, id: \.self) { value in
                    Text("\(Int(value)) pt").tag(value)
                }
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier(identifier)
        }
    }
}

#Preview {
    LaunchView()
        .environment(BrowserSession())
}
