# Diary: DualShock 4 tester iPad app

A minimal iPad app for testing every function of a PS4 DualShock 4 controller that iOS exposes. SwiftUI plus Apple's GameController framework, shipped as an Xcode project Markus opens, signs with his own team, and runs on his iPad.

## Step 1: Agree requirements and start the build

**Author:** main

### Prompt Context

**Verbatim prompt:** Build a minimal ipad app for testing all functions of a PS4 gamepad.
**Interpretation:** A native iPad app that shows live state for every DualShock 4 input and lets the user exercise the outputs iOS supports.
**Inferred intent:** A quick, trustworthy way to check whether a given PS4 controller works fully (stick drift, dead buttons, touchpad, motion, rumble) using an iPad.

### What I did
Asked Markus four questions and recorded the answers as requirements:

- Inputs: all of them -- face buttons, L1/R1, analog L2/R2, L3/R3, Options, Share, PS, touchpad click, D-pad, both sticks, touchpad two-finger positions, gyro and accelerometer, battery level and state.
- Outputs: rumble only, via Core Haptics on the controller. Light bar color was offered and declined. Speaker, mic, and headphone jack are out because iOS doesn't expose them.
- UI: a schematic controller diagram where pressed buttons light up and sticks, triggers, and touchpad move live, plus a compact numeric readout.
- PS and Share buttons: opt out of iOS system gestures so the app can see those presses.
- Delivery: an Xcode project Markus runs on his own device with his signing team; the builder verifies with simulator builds.

Initialized the git repo (empty initial commit on `main`, since the directory was empty) and created the worktree `/.claude/worktrees/ds4-tester` on branch `worktree-ds4-tester`. Xcode 27.0 is installed on mini3 with iPad simulators available; xcodegen isn't installed.

### Why
"All functions" is vague; pinning down which outputs matter and how the app gets onto the iPad keeps the scope to what is testable and wanted.

### What worked
The four questions settled scope in one round.

### What didn't work
Nothing yet; no code has been written.

### What I learned
iOS reserves the PS (home) and Share buttons for system gestures by default; `preferredSystemGestureState` on the controller element is the opt-out.

### What was tricky
Nothing so far.

### What warrants review
That the requirement list above matches what Markus agreed.

### Future work
Builder implements the app; Markus verifies on real hardware.

## Step 2: Build the app, verify in the simulator, and address review

**Author:** builder

### Prompt Context

**Verbatim prompt:** You're building a minimal native iPad app for testing every function of a PS4 DualShock 4 controller. (The full brief from main lists the stack, inputs, rumble, UI, connect/disconnect handling, out-of-scope items, and the verification steps: a warning-free simulator build, a snapshot struct with unit tests, a DEBUG `-demoState` launch argument with screenshots, and a self-review.)
**Interpretation:** Deliver a committed, ready-to-open `.xcodeproj` with a SwiftUI app that maps GameController state into a plain value type and renders a schematic DS4, a numeric readout, and rumble controls. Verify it in a simulator, since real hardware isn't available here.
**Inferred intent:** Markus opens the project, picks his signing team, runs it on his iPad, and can tell at a glance whether every input and both rumble motors on his DS4 work.

### What I did
I confirmed the button mapping before writing any code. The SDK headers (`GCExtendedGamepad.h`, `GCDualShockGamepad.h`) don't name DS4 buttons. WWDC19 session 616 does: "the DualShock 4's options button maps to the button menu property ... the DualShock 4's share button maps to the button options property". iOS 14 added `buttonHome` for the PS button. SDL's `SDL_mfijoystick.m` agrees: Menu is start, Options is back, and "Button Home" is guide. SDL also settled the touchpad question. `touchpadPrimary` and `touchpadSecondary` are plain `GCControllerDirectionPad`s with no touch state, and SDL treats exactly (0, 0) as a lifted finger.

I wrote the project file by hand: `/GamepadTester.xcodeproj/project.pbxproj` with objectVersion 77 and two file-system-synchronized root groups (`/GamepadTester`, `/GamepadTesterTests`), plus a shared scheme. The build sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and Swift 6. The Info.plist is generated, with landscape-only iPad orientations and `UIRequiresFullScreen`.

The code falls into three layers:
- `/GamepadTester/Model/ControllerSnapshot.swift`: plain `nonisolated` value types (`ConnectionState`, `ControllerSnapshot`, `StickValue`, `TriggerValue`, `TouchpadFinger`, `MotionSnapshot`, `BatterySnapshot`, `RumbleSupport`, `ReadoutFormat`) with no GameController import.
- `/GamepadTester/Controller/`: `SnapshotReader` maps a `GCDualShockGamepad` into a snapshot. `ControllerMonitor` handles connect and disconnect notifications and polls with a `CADisplayLink`. `RumblePlayer` keeps one `CHHapticEngine` per `GCHapticsLocality` and plays a 0.4 s continuous event.
- `/GamepadTester/Views/`: `ContentView`, `ControllerDiagram` (SwiftUI shapes on a fixed 640 x 440 canvas, scaled to fit), and `ReadoutPanel`. They see only `ConnectionState`, an optional failure string, and an `onRumble` closure.

`/GamepadTester/Model/DemoState.swift` holds the DEBUG-only launch arguments `-demoState`, `-demoNotDualShock`, and `-demoNoController`.

The tests in `/GamepadTesterTests/SnapshotLogicTests.swift` use Swift Testing and cover touchpad presence, clamping, number formatting, battery text, the locality mapping, and demo argument parsing (19 tests). I wrote the tests before the model code, but they passed on the first run, so I checked that they can fail. I changed `rawX == 0 && rawY == 0` to `||`, and `fingerOnOneAxisIsPresent()` failed with "Expectation failed: TouchpadFinger(rawX: 0, rawY: 0.25) != nil". Then I put the rule back.

Screenshots came from the "iPad Air 11-inch (M4)" simulator, which I booted and shut down. The first demo screenshot showed the gyro and accel rows wrapping in the 360 pt panel. I moved each unit under its row label, widened the panel to 380 pt, and centred it vertically.

Self-review used the code-review panel: Claude (fable), OpenAI gpt-6.2-astra at high effort (codex), and Gemini 4 Neon High (agy), with no substitutions. I fixed the consensus findings:
- Keep the current DS4 while it stays connected, since `controllers()` order is not guaranteed.
- Exclude the disconnecting controller explicitly.
- Check engine identity before a late Core Haptics stop or reset callback evicts an engine.
- Views no longer touch `RumblePlayer`.
- Pause the display link when no DS4 is shown or the app isn't active.
- Switch motion sensors off when the scene leaves `.active`.
- Remove `GCSupportsControllerUserInteraction`, which might let the D-pad and Cross drive focus onto the rumble buttons. The hand-written Info.plist went with it.
- Draw the drift ring at the 10% its comment claims; it was at 20%.
- Add a footnote about the system dead zone.
- Show a `ViewThatFits` scroll fallback for the panel and cap Dynamic Type at `.xLarge`.
- Inline the single-use `Palette` colours.
- Remove comments that described callers.
- Remove dead state (`DS4Button.l2`/`.r2`, `StickValue.magnitude`, unused `CaseIterable`).
- Wrap `DemoStateTests` in `#if DEBUG`.

I also took codex's remapping point. A note now appears when `physicalInputProfile.hasRemappedElements` is true, and I confirmed that property exists in `GCPhysicalInputProfile.h`. Engines now call `start()` before every pulse, retry once with a fresh engine, and stop after each pulse via `notifyWhenPlayersFinished`.

### Why
The snapshot boundary keeps every GameController and Core Haptics call in one layer, so the views can be checked with fixed demo data and the pure logic tested without a real controller. Display-link polling, instead of value-changed handlers, picks up battery and motion along with buttons and keeps the read path in one function.

### What worked
- The hand-written synchronized-group project built on the first try once the Swift errors were fixed.
- `-demoState` made layout iteration fast: install, launch, screenshot, rotate with `sips -r 270`. Screenshots come out in device portrait orientation.
- The three-model review was worth it. All three independently flagged the controller-order assumption, the stale haptic callback, and the views reaching into `RumblePlayer`.

### What didn't work
- The first build failed on Swift 6 strictness: "static property 'leftHandle' is not available due to missing import of defining module 'GameController' [#MemberImportVisibility]" in `DemoState.swift`, and "conformance of 'ControllerBody' to protocol 'Shape' crosses into main actor-isolated code and can cause data races [#ConformanceIsolation]" for the three `Shape` types. Marking the shapes `nonisolated struct` and making `ControllerDiagram.size` `nonisolated static` fixed it.
- After the review fixes: "sending 'departing' risks causing data races [#RegionIsolation::SendingRisksDataRace]". It came from capturing `notification.object as? GCController` in `MainActor.assumeIsolated`. I now pass an `ObjectIdentifier` instead.
- The first `xcodebuild ... test` hung for 20 minutes. It used a parallel-testing clone ("Clone 1 of iPad Air 11-inch (M4)") and stopped after "Requesting crash report collection". I killed it, set `parallelizable = "NO"` in the scheme, booted the simulator myself, and passed `-parallel-testing-enabled NO`.
- On a failing test run, xcodebuild spends up to 10 minutes in `simctl diagnose --timeout=600`. `-collect-test-diagnostics never` avoids that.
- My own wait loops used `pgrep -f "xcodebuild -project GamepadTester"`, which matched the waiting shells' own command lines, so they never exited. Waiting on a PID with `kill -0` works.
- Launching without a demo argument in the simulator showed "Gamepad / Not a DualShock 4". The simulator always reports its own MFi extended "Gamepad" with no motion, haptics, or battery. I took the empty-state screenshot with `-demoNoController` rather than special-casing the simulator in app code.

### What I learned
- GameController's DS4 mapping is not documented in the headers. The authoritative source is the WWDC19 session 616 transcript. `buttonHome` is the PS button on iOS 14 and later.
- `GCControllerAxisInput.value` is dead-zoned by the system, so an app can't reveal drift smaller than that dead zone.
- With MainActor default isolation, closures handed to Core Haptics handlers must be explicitly `@Sendable`. Otherwise they would be inferred as MainActor-isolated and trap when called on Core Haptics' queue.

### What was tricky
- Deciding what a lifted touchpad finger looks like with no hardware to try it on. The (0, 0) rule rests on SDL's long-standing behaviour, not on Apple documentation.
- Keeping "first connected DS4 wins" true without relying on the order of `GCController.controllers()`.

### What warrants review
- `/GamepadTester/Controller/ControllerMonitor.swift`: selection, sensor activation, and system-gesture opt-out. Real-device behaviour is unverified.
- `/GamepadTester/Controller/RumblePlayer.swift`: engine lifecycle (start per pulse, stop when players finish, identity-checked eviction).
- On hardware: Options and Share lighting the right shapes, PS reaching the app, a lifted finger clearing its dot, the gyro and accelerometer moving, rumble on each motor, and the D-pad and Cross not moving focus onto the rumble buttons.

### Future work
- If PS presses still go to the system on device, check whether `buttonHome` is nil or bound to a gesture despite `.disabled`. The header warns the preference "is not guaranteed to be respected".
- `UIRequiresFullScreen` is deprecated on recent iPadOS. If a future release ignores it, the layout needs a narrower-window pass.
