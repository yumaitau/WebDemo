//
//  WebDemoApp.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI

@main
struct WebDemoApp: App {
    @State private var session = BrowserSession()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(session)
        }
        .defaultSize(width: 1100, height: 720)
        .commands {
            DemoCommands(session: session)
        }
    }
}
