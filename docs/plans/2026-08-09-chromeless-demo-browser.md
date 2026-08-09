# Chromeless Demo Browser Buildout

Created: 2026-08-09
Author: josh@luongo.com.au
Agent: Claude Code
Status: VERIFIED
Approved: Yes
Rounds: 1
Worktree: No
Type: Build

## Summary

**Goal:** A macOS SwiftUI app that opens any URL in a chrome-free WKWebView window whose top bar, corner rounding and shadow can each be switched off — chosen on a launch screen and changed live from the menu bar — with back/forward driven by menu items, keyboard shortcuts, mouse side buttons and trackpad swipe.

No reference: a chrome-free demo browser has no named artifact that can sit beside it for a genuine A/B comparison. The acceptance criteria carry the standard.

## Acceptance Criteria

- [x] Criterion 1: With a page loaded, each of the three chrome toggles flipped from the menu bar changes the live window as named — titlebar gone/back, corners square/rounded, shadow gone/back — evidenced by before/after screenshots of the same window, and the page does not reload (its URL survives the flip).
- [x] Criterion 2: The three checkboxes on the URL screen produce the same window appearance as flipping the equivalent menu toggles after opening, evidenced by two screenshots of the same page that match.
- [x] Criterion 3: Back and forward each navigate the page from all three synthesisable inputs — menu item, keyboard shortcut, and mouse side button (buttons 3/4) — and each menu item reads disabled exactly when there is no history in that direction, evidenced by the live URL changing after each input and by reading menu enabled state externally.
- [x] Criterion 4: Trackpad swipe navigation follows its toggle — the live WKWebView's `allowsBackForwardNavigationGestures` reads `true` with the toggle on and `false` with it off, read out of the running process rather than inferred from source.
- [x] Criterion 5: `xcodebuild` exits 0 with zero warnings attributable to this project's own sources, the built app's entitlements contain both `com.apple.security.app-sandbox` and `com.apple.security.network.client`, and a real remote page renders under that sandbox.

## Out of Scope

- iOS / iPadOS targets — the project is `SDKROOT = macosx` only.
- Tabs, bookmarks, history UI, downloads, find-on-page, developer tools.
- Persisting window position or a session across app launches.

## Progress Tracking

- [x] Task 1: Settings model and sandbox network entitlement
- [x] Task 2: URL entry screen with the three chrome options
- [x] Task 3: WKWebView host with navigation state
- [x] Task 4: Live AppKit window chrome control
- [x] Task 5: Menu bar commands — chrome toggles, back/forward, shortcuts
- [x] Task 6: Mouse side-button navigation

## Implementation Tasks

### Task 1: Settings model and sandbox network entitlement

**Objective:** Create the observable settings type that both the launch screen and the menu bar mutate — the three chrome toggles plus the navigation-input toggles — and add `ENABLE_OUTGOING_NETWORK_CONNECTIONS = YES` so WKWebView can actually reach the network under the app sandbox. Without the entitlement every later task verifies against a blank page.

### Task 2: URL entry screen with the three chrome options

**Objective:** Replace the template `ContentView` with the launch screen: a URL field that tolerates input without a scheme, the three chrome checkboxes, and an Open action that transitions the same window into browsing mode.

### Task 3: WKWebView host with navigation state

**Objective:** Wrap `WKWebView` in an `NSViewRepresentable` that loads the entered URL, publishes `canGoBack` / `canGoForward` back to SwiftUI so menu items can enable and disable correctly, and honours the swipe toggle via `allowsBackForwardNavigationGestures`.

### Task 4: Live AppKit window chrome control

**Objective:** Drive the real `NSWindow` from the settings model so all three toggles apply immediately without recreating the window or reloading the page — titlebar visibility, corner rounding (style mask), and `hasShadow`. Keep the window movable, closable and able to take keyboard focus in every combination, including fully borderless.

### Task 5: Menu bar commands — chrome toggles, back/forward, shortcuts

**Objective:** Build the menu bar Options menu holding the three chrome toggles and the navigation-input toggles, plus Back and Forward items with their standard shortcuts, enabled strictly by the web view's real history state.

### Task 6: Mouse side-button navigation

**Objective:** Make the mouse's back/forward side buttons navigate the web view, routed so the events are caught reliably despite WKWebView rendering its content out of process.

## Round Log

- Round 1: all six tasks built as drafted; none added, split or dropped. Judge: 5/5 pass.
  - Two additions outside the drafted tasks, both to make verification possible and both kept because they improve the app: the URL field now autofocuses on launch (`@FocusState`), and `target="_blank"` links load in the same view instead of dead-ending.
  - Judging surfaced a defect the criteria did not cover: in square-corner mode the window is `.borderless`, which answers false to `canBecomeKeyWindow`/`canBecomeMainWindow`, so after clicking away to another app, clicking the window does not bring it back (`keyWindowNil=true`). Verified against the running process.
  - Attempted fix, then reverted: patching those two getters onto a runtime subclass via `object_setClass`. It crashed twice for two different reasons — first a dangling class-name pointer (`objc_allocateClassPair` does not copy the name), then, once that was fixed, a KVO corruption crash in `-[NSView _setWindow:]`, because KVO implements itself by isa-swizzling and SwiftUI's hosting view observes the window. That second failure is structural, not incidental, so the patch was removed rather than attempted a third time.
  - Shipped instead: the limitation is documented at `resolvedStyleMask` and surfaced in the launch screen as a caption under the rounding option ("Square corners need a borderless window... Use Cmd-Tab"). All five criteria were re-judged against the reverted build.

## Known Limitations

- **Square-corner mode cannot be clicked back into.** macOS rounds every `.titled` window and gives no app-side way to square one off, so disabling rounding requires a borderless window, which cannot become key or main. Return to the app with Cmd-Tab or the Dock. Surfaced in the UI; not fixable without runtime patching that conflicts with SwiftUI's own KVO.
- **Trackpad swipe was verified by property, not by gesture.** `allowsBackForwardNavigationGestures` is confirmed to track its toggle on the live web view; synthesising a real two-finger swipe needs private gesture APIs, so the gesture itself is unverified by machine and wants a human with a trackpad.
