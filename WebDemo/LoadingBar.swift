//
//  LoadingBar.swift
//  WebDemo
//
//  Created by Josh Luongo on 9/8/2026.
//

import SwiftUI

/// A single hairline across the top of the window tracking page load progress.
/// It is the only status indicator the stripped-down window has room for, so it
/// fades out once loading finishes rather than sitting there full.
struct LoadingBar: View {
    var progress: Double
    var isLoading: Bool

    var body: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(.tint)
                .frame(width: proxy.size.width * progress)
        }
        .frame(height: 3)
        .opacity(isLoading ? 1 : 0)
        .animation(.easeOut(duration: 0.2), value: progress)
        .animation(.easeOut(duration: 0.35), value: isLoading)
        .allowsHitTesting(false)
    }
}

#Preview {
    VStack(spacing: 0) {
        LoadingBar(progress: 0.45, isLoading: true)
        Color.gray.opacity(0.2)
    }
    .frame(width: 400, height: 120)
}
