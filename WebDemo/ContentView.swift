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
            ZStack(alignment: .top) {
                WebView()

                if !session.hideLoadingBar {
                    LoadingBar(progress: session.loadingProgress, isLoading: session.isLoading)
                }
            }
            .ignoresSafeArea(edges: session.hideTitleBar ? .all : [])
            .preferredColorScheme(session.appearance.colorScheme)
            .background(
                WindowChrome(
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
}

#Preview {
    ContentView()
        .environment(BrowserSession())
}
