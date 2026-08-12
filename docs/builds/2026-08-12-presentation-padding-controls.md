# Presentation Padding Controls Buildout

Created: 2026-08-12
Author: josh@luongo.com.au
Agent: Codex
Status: PENDING
Approved: Yes
Rounds: 0
Worktree: No
Type: Build

## Summary

**Goal:** Let presenters set independent top, right, bottom and left padding around the web view in Presentation mode.

**Oracle:** A live installed-app walkthrough can assign four distinct padding values in Presentation mode and the browser surface moves to matching, independently measured offsets on all four sides.

**Misfire:** Four controls could exist while still driving one symmetric inset or changing the wrong edge; Criteria 1, 2 and 3 catch this by measuring distinct per-edge values at launch and while presenting.

**Constraints:** The existing 40-point Presentation framing remains the default, padding changes apply live without recreating the loaded `WKWebView`, and Standard mode remains edge to edge.

**Assumed:** Padding is expressed in points, constrained to a practical non-negative range, and adjustable both before opening a page and from the Options menu while presenting.

## Acceptance Criteria

- [ ] Criterion 1 (Oracle): In the installed Release app, setting four distinct non-negative Presentation padding values produces top, right, bottom and left browser-surface offsets each within 1 point of its selected value, evidenced by Accessibility bounds measured against the full-screen window.
- [ ] Criterion 2: Values set independently on the Presentation launch form are retained when the first page opens, evidenced by setting four distinct values before Open and measuring the resulting browser-surface offsets against the full-screen window.
- [ ] Criterion 3: Changing each Presentation padding direction in turn moves only its corresponding browser edge, evidenced by before-and-after Accessibility bounds.
- [ ] Criterion 4: Changing each Presentation padding direction in turn preserves a unique page-generated identity marker displayed by the loaded test document and recorded before and after every change.
- [ ] Criterion 5: Standard mode retains an edge-to-edge browser surface regardless of the stored Presentation padding values, evidenced by a live installed-app walkthrough and measured bounds.
- [ ] Criterion 6: A fresh full test run and Release build exit 0, evidenced by their command output.

## Out of Scope

- Persisting padding choices across app launches.
- Adding presets, linked-edge controls or unit choices beyond points.
- Changing existing background, rounding, shadow or scrollbar behaviour.

## Progress Tracking

- [x] Task 1: Add independent Presentation padding state and behavioural coverage
- [x] Task 2: Add launch and live menu controls and render the four edge values
- [x] Task 3: Synchronise documentation
- [ ] Task 4: Verify the installed app with native UI automation

## Implementation Tasks

### Task 1: Add independent Presentation padding state and behavioural coverage

**Objective:** Model top, right, bottom and left padding as independent non-negative Presentation settings with the current 40-point framing as the default, and establish behavioural coverage before production changes.

### Task 2: Add launch and live menu controls and render the four edge values

**Objective:** Expose clearly labelled controls on the Presentation launch form and Options menu, then apply each value to only its corresponding edge of the live browser surface without affecting Standard mode.

### Task 3: Synchronise documentation

**Objective:** Document the four-direction padding controls and keep terminology aligned across the app.

### Task 4: Verify the installed app with native UI automation

**Objective:** Prove the feature through the built Release app using macOS Accessibility and screenshots, including distinct launch values, live per-edge changes, page identity preservation and the Standard-mode regression.

## Round Log

- Pre-round: split Task 3 after the documentation landed because installed-app verification is blocked by this session's macOS privacy state. `AXIsProcessTrusted()` returned `false`, System Events UI scripting did not return, and `screencapture` reported `could not create image from display`. The full suite passed 4/4 and the unsigned Release build exited 0; Task 4 requires Accessibility and Screen Recording access for the Codex/terminal host before the native walkthrough can run.
- Pre-round follow-up: a second native mechanism compiled an ad-hoc-signed XCUITest runner for the full padding walkthrough, but Xcode failed before the test body with `The test runner failed to initialize for UI testing` because automation mode timed out. The temporary test target was removed after proving the runner could not execute. Task 4 remains blocked until this macOS session can enable UI automation; direct Accessibility, System Events, Screen Recording and XCUITest have all failed at that external boundary rather than in the app.

## Changed Files

- `WebDemo/BrowserSession.swift`
- `WebDemo/ContentView.swift`
- `WebDemo/DemoCommands.swift`
- `WebDemo/LaunchView.swift`
- `WebDemoTests/BrowserSessionTests.swift`
- `README.md`
- `docs/builds/2026-08-12-presentation-padding-controls.md`
