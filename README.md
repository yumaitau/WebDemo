# WebDemo

A macOS browser with nothing in the way — for screen recordings, demos and presentations where the usual browser furniture would only get in the shot.

You give it a URL and it opens the page in a `WKWebView` with as much window chrome stripped as you want: no title bar, square corners, no drop shadow. Everything stays adjustable from the menu bar while you present, so you can fix the framing without stopping and starting again.

## Requirements

- macOS 26.5 or later
- Xcode 26.6 or later (to build)

## Build and run

Open the project and hit Run:

```sh
open WebDemo.xcodeproj
```

Or from the command line:

```sh
xcodebuild -project WebDemo.xcodeproj -scheme WebDemo -configuration Release build
```

The app is sandboxed, with `com.apple.security.network.client` for outgoing connections. Nothing else is granted — no file access beyond user-selected reads, no incoming connections.

## Using it

The first screen asks for a URL and lets you set up the window before anything opens. Type a bare host and it gets a scheme: `https://` normally, `http://` for `localhost`, `127.0.0.1` and `[::1]`, since a demo pointed at a local dev server usually has no certificate.

Every option on that screen stays live in the **Options** menu once the page is up.

### Window chrome

| Option | What it does |
| --- | --- |
| Disable top bar | Removes the title bar so the page fills the window edge to edge |
| Disable window rounding | Squares off the corners for clean compositing |
| Disable window shadow | Drops the shadow so nothing bleeds outside the window in a capture |
| Disable loading bar | Hides the progress hairline across the top of the window |
| Hide scroll bars | Suppresses the page's own scrollbars, which otherwise flash mid-scroll |

### Presentation

| Option | Values |
| --- | --- |
| Appearance | System, Light, Dark — drives what the page sees as `prefers-color-scheme` |
| Aspect ratio | Free, 16:9, 16:10, 3:2, 4:3, 1:1, 9:16 |
| Zoom level | 50% to 300% across 12 stops |

Picking an aspect ratio locks the *page area* to those proportions and resizes the window straight away, anchored on its top-left corner. macOS then holds the ratio while you drag the window. If the resulting height would not fit the screen, the width is reduced instead so the window stays fully visible. **Free** releases the lock without resizing.

### Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘[` | Back |
| `⌘]` | Forward |
| `⌘R` | Reload |
| `⌘+` or `⌘=` | Zoom in |
| `⌘-` | Zoom out |
| `⌘0` | Actual size |

The menu shows `⌘+`. A SwiftUI button carries only one shortcut, so `⌘=` — the unshifted key most people actually press — is handled alongside it, the way browsers bind both.

### Navigating

Back and forward work from the Options menu, the shortcuts above, the mouse's fourth and fifth buttons, and a two-finger trackpad swipe. The last two can each be switched off from **Swipe to Navigate** and **Mouse Buttons Navigate**, which is worth doing if a stray thumb button keeps derailing a take.

Links that would open a new window load in the same view instead, so a demo never dead-ends on a link that silently opens nothing.

## Known limitations

**Square corners cost you click-to-focus.** macOS rounds every window that has a title bar, and no public API squares a titled window off — a transparent background and a zeroed content-layer radius both leave the window server's corner mask in place. Square corners therefore require a borderless window, which answers `false` to `canBecomeKeyWindow`. Once you click away to another app, clicking the window will not bring it back; use `⌘Tab` or the Dock. Because of the same coupling, the rounding option is only available once the top bar is hidden, and the launch screen says so.

Patching those getters onto a runtime subclass was tried and abandoned: KVO implements itself by isa-swizzling, SwiftUI's hosting view observes the window, and swizzling on top corrupts KVO's bookkeeping — it crashed in `-[NSView _setWindow:]` on every launch.

**Settings do not persist.** Every option resets to its default when the app relaunches.

## How it works

Eight files, no dependencies.

| File | Role |
| --- | --- |
| `WebDemoApp.swift` | The scene, and the one `BrowserSession` everything shares |
| `BrowserSession.swift` | All session state, plus the `AppearanceMode` and `AspectRatio` types and URL normalisation |
| `ContentView.swift` | Switches between the launch screen and the page |
| `LaunchView.swift` | URL entry and the up-front options |
| `WebView.swift` | Hosts the `WKWebView`, and monitors the inputs the menu bar cannot express |
| `WindowChrome.swift` | Applies chrome and the aspect ratio to the real `NSWindow` |
| `LoadingBar.swift` | The progress hairline |
| `DemoCommands.swift` | The Options menu |

Settings are pushed from `BrowserSession` onto the live web view rather than pulled, so a menu toggle reaches the page without recreating anything — flipping window chrome mid-demo never reloads the page.

Colour scheme is the exception, and deliberately so: it goes through SwiftUI's `preferredColorScheme` rather than `NSWindow.appearance`. SwiftUI pins an explicit `NSAppearance` on the host view wrapping an `NSViewRepresentable`, and that pin beats anything inherited from the window, so setting the window alone leaves the page on the old scheme.
