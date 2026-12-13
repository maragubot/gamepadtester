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
