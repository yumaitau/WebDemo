# Presentation Mode Buildout

Created: 2026-08-12
Author: josh@luongo.com.au
Agent: Codex
Status: VERIFIED
Approved: Yes
Rounds: 2
Worktree: No
Type: Build

## Summary

**Goal:** Add a Presentation mode that opens the website in native macOS full screen, uses most of the display for the browser, and places it over either a chosen solid colour or a user-selected image while retaining the existing rounding, shadow and scrollbar controls.

**Oracle:** A live walkthrough can select Presentation mode, choose a background, open a page, and show that the resulting app window is full screen with that background visibly framing a dominant browser surface.

**Misfire:** The feature could technically enter full screen but still behave like the existing edge-to-edge browser or lose its familiar controls; Criteria 1, 3 and 4 catch that by requiring visible framing, both background kinds and live option behaviour.

**Constraints:** Standard mode must retain its current behaviour, Presentation mode must use the existing `WKWebView` without reloading for visual-option changes, and background image access must work within the app sandbox.

**Assumed:** Presentation mode uses a balanced fixed inset around the browser rather than adding another sizing control; the browser remains the clear focus and the background acts as framing.

## Acceptance Criteria

- [x] Criterion 1 (Oracle): In a live walkthrough, selecting Presentation mode and opening a page produces a native full-screen app window with the selected background visible around a browser surface occupying at least 80% of the display area, evidenced by Accessibility window state and a screenshot with measured bounds.
- [x] Criterion 2: The installed app exposes Standard and Presentation as distinct launch choices, evidenced by accessibility-driven selection of each mode.
- [x] Criterion 3: In the installed app, selecting a known local image in Presentation mode visibly renders that exact image behind the browser card, while selecting a known solid colour visibly renders that colour, evidenced by one screenshot per identified source.
- [x] Criterion 4: In Presentation mode, each rounding and shadow toggle independently changes the browser card's visible geometry or shadow, evidenced by separate before-and-after screenshots of the same live URL.
- [x] Criterion 5: In Presentation mode, hiding scrollbars changes the already-loaded document without navigation or recreation, evidenced by before-and-after screenshots whose page-generated document identity marker is unchanged.
- [x] Criterion 6: After a Presentation-mode session, reopening Standard mode restores the existing edge-to-edge browser layout, evidenced by a live walkthrough and a screenshot with no presentation inset or background framing.
- [x] Criterion 7: A fresh full test run and Release build exit 0, evidenced by their command output.
- [x] Criterion 8: The signed Release app contains App Sandbox, outgoing network and user-selected read-only file access with no broader file grants, evidenced by signed-entitlement inspection.
- [x] Criterion 9: The installed Release app renders both a real remote page and a known user-selected local image, evidenced by live screenshots.

## Out of Scope

- Persisting backgrounds or mode choices across app launches.
- Multiple background layers, gradients, blur controls or image editing.
- Presentation-specific browser sizing or positioning controls beyond the built-in dominant framing.

## Progress Tracking

- [x] Task 1: Add the presentation state model and behavioural test harness
- [x] Task 2: Add launch and menu controls for mode and backgrounds
- [x] Task 3: Render the full-screen presentation surface and live browser styling
- [x] Task 4: Synchronise documentation and accessibility surfaces
- [x] Task 5: Prove live scrollbar mutation without document recreation

## Implementation Tasks

### Task 1: Add the presentation state model and behavioural test harness

**Objective:** Introduce the smallest model needed for Standard and Presentation modes, colour and image backgrounds, and deterministic browser framing. Establish behavioural tests before production changes so mode defaults, background selection and layout invariants can be exercised without relying on implementation details.

### Task 2: Add launch and menu controls for mode and backgrounds

**Objective:** Let presenters choose the mode and configure either background kind before opening a URL, then keep the applicable controls available while presenting. Make the image choice sandbox-safe and make every new control accessible to native UI automation.

### Task 3: Render the full-screen presentation surface and live browser styling

**Objective:** Enter native macOS full screen for Presentation mode, render the selected colour or image behind a dominant inset browser card, and apply the existing rounding and shadow settings to that card while retaining live scrollbar changes and the existing Standard layout.

### Task 4: Synchronise documentation and accessibility surfaces

**Objective:** Update the README to describe the two modes, background choices and full-screen behaviour, and ensure the launch and menu terminology is consistent with what the installed app exposes.

### Task 5: Prove live scrollbar mutation without document recreation

**Objective:** Add one WebKit integration test that loads a document with a unique identity, toggles scrollbar visibility through `BrowserSession`, and proves both that the injected rule changed and that the original document identity survived. Pair it with captures of the same live identity before and after the installed-app menu toggle.

## Round Log

- Round 1: the four drafted tasks were completed without additions or splits. Judge: 8/9 pass.
  - Criterion 1 passed: the Release window reported `AXFullScreen=true`; its browser bounds were 1720 x 1050 inside an 1800 x 1130 window, or 88.8% of the full-screen area, with the selected navy background visible in `presentation-colour.png`.
  - Criteria 2-4 passed: Accessibility selected both launch modes; `presentation-colour.png` and `presentation-image.jpg` show the identified solid colour and `/System/Library/Desktop Pictures/.thumbnails/Chroma Blue.heic`; rounded, square and no-shadow captures show independent styling changes on document identity `73aaeab6-7f73-4e37-be60-bcc0fa7eeeea`.
  - Criterion 5 failed: the menu toggle preserved document identity `73aaeab6-7f73-4e37-be60-bcc0fa7eeeea`, but the system's transient overlay scrollbar did not leave a screenshot-visible difference, so the document mutation lacks direct evidence. Added Task 5.
  - Criteria 6-9 passed: `standard-mode.png` is edge to edge with the same identity; the full test and Release build exited 0; signed entitlements contain sandbox, network client and user-selected read-only file access with no broader file grant; `remote-page.png` rendered Example Domain and the known Chroma Blue image rendered behind the browser.
- Round 2: Task 5 added a real `WKWebView` integration test. Judge: 9/9 pass.
  - Criterion 5 passed: `scrollbars-before.jpg` and `scrollbars-after.jpg` show the menu changing from unchecked to checked while the installed page retained identity `d1209277-ef8c-47aa-b3a9-fc9e708cf8b0`; `BrowserSessionIntegrationTests` independently confirmed the `webdemo-hide-scrollbars` rule was injected into that already-loaded document without its JavaScript identity changing.

## Verification Record

- Profile: Full.
- Tests: `xcodebuild test -project WebDemo.xcodeproj -scheme WebDemo -destination 'platform=macOS' -derivedDataPath /tmp/webdemo-presentation.BB676c/VerifyTests -resultBundlePath /tmp/webdemo-presentation.BB676c/VerificationFinal.xcresult` exited 0; `xcresulttool` reported 3 passed, 0 failed and 0 skipped.
- Build and type checking: `xcodebuild -project WebDemo.xcodeproj -scheme WebDemo -configuration Release -derivedDataPath /tmp/webdemo-presentation.BB676c/VerifyRelease build` exited 0. Swift type checking is part of this build.
- Installed artefact: the exact rebuilt Release app at `/tmp/webdemo-presentation.BB676c/VerifyRelease/Build/Products/Release/WebDemo.app` was launched and driven through macOS Accessibility. Its Presentation window reported `AXFullScreen=true`, measured 1800 x 1130, and contained a 1720 x 1050 browser surface at a 40-point inset, occupying 88.8% of the window. `verification-final-live.png` records the rendered page and visible colour framing.
- Backgrounds and regressions: live captures `presentation-image.jpg`, `presentation-colour.png`, `presentation-square.png`, `presentation-no-shadow.png`, `standard-mode.png` and `remote-page.png` cover the chosen image, colour, independent appearance controls, Standard mode and remote browsing paths.
- Scrollbars: the installed-app captures retain the same page-generated identity across the menu toggle, and `BrowserSessionIntegrationTests` verifies the injected WebKit rule changed without recreating the document. A final verification run initially exposed an `about:blank` race in the test's readiness check; polling for the page identity fixed the test, then the targeted test and full suite both passed.
- Entitlements: signed Release inspection found App Sandbox, outgoing network access, user-selected read-only file access and `get-task-allow`, with no broader file grant.
- Static checks: `git diff --check` exited 0, `impeccable detect` returned no findings, all changed source files remain below the project's 800-line target, and the changed files contain no unresolved `SHORTCUT:` markers.
- Review: changes review returned no `must_fix`, `should_fix` or suggestion findings and judged the goal achieved.
- Documentation: `README.md` documents both modes, both Presentation background kinds, sandbox-safe image selection and the existing shared appearance controls.

## Not Verified

- Separate linting: the repository defines no lint command or lint configuration. Compiler diagnostics, tests, the Release build and `impeccable detect` were used instead.

## Changed Files

- `README.md`
- `WebDemo.xcodeproj/project.pbxproj`
- `WebDemo/BrowserSession.swift`
- `WebDemo/ContentView.swift`
- `WebDemo/DemoCommands.swift`
- `WebDemo/LaunchView.swift`
- `WebDemo/WindowChrome.swift`
- `WebDemoTests/BrowserSessionTests.swift`
- `WebDemoTests/BrowserSessionIntegrationTests.swift`
- `docs/builds/2026-08-12-presentation-mode.md`
