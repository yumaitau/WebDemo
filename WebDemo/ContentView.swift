//
//  ContentView.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI

/// The window's only two states: asking for a URL, then presenting it.
struct ContentView: View {
    @Environment(BrowserSession.self) private var session

    var body: some View {
        if session.isPresenting {
            // The bar has to sit in the same stack as the web view, not in an
            // overlay on top of it: `ignoresSafeArea` applies to the view it is
            // attached to, so an overlay would still be pushed down by the
            // titlebar inset and float ~28pt below the window's top edge.
            ZStack {
                presentationBackground

                ZStack(alignment: .top) {
                    WebView()

                    if !session.hideLoadingBar {
                        LoadingBar(progress: session.loadingProgress, isLoading: session.isLoading)
                    }
                }
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: presentationCornerRadius,
                        style: .continuous
                    )
                )
                .shadow(
                    color: presentationShadowColour,
                    radius: 24,
                    y: 12
                )
                .padding(
                    session.displayMode == .presentation
                        ? session.presentationPadding
                        : EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
                )
                .accessibilityIdentifier("browser-surface")
            }
            .ignoresSafeArea(
                edges: session.displayMode == .presentation || session.hideTitleBar ? .all : []
            )
            .preferredColorScheme(session.appearance.colorScheme)
            .background(
                WindowChrome(
                    displayMode: session.displayMode,
                    hideTitleBar: session.hideTitleBar,
                    disableRounding: session.disableWindowRounding,
                    disableShadow: session.disableWindowShadow,
                    aspectRatio: session.aspectRatio
                )
            )
        } else {
            LaunchView()
        }
    }

    @ViewBuilder
    private var presentationBackground: some View {
        if session.displayMode == .presentation {
            if session.presentationBackgroundKind == .image,
               let image = session.presentationBackgroundImage {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .accessibilityLabel("Presentation background image")
                    .accessibilityIdentifier("presentation-background-image")
            } else {
                session.presentationBackgroundColour
                    .accessibilityLabel("Presentation background colour")
                    .accessibilityIdentifier("presentation-background-colour")
            }
        } else {
            Color.clear
        }
    }

    private var presentationCornerRadius: CGFloat {
        guard session.displayMode == .presentation,
              !session.disableWindowRounding else { return 0 }
        return 20
    }

    private var presentationShadowColour: Color {
        guard session.displayMode == .presentation,
              !session.disableWindowShadow else { return .clear }
        return .black.opacity(0.35)
    }
}

#Preview {
    ContentView()
        .environment(BrowserSession())
}
