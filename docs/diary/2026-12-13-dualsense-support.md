# Diary: DualSense (PS5) support

Extend the gamepad tester so it also tests a PS5 DualSense controller, picking the right layout automatically from the connected controller. Builds on the DualShock 4 tester described in `/docs/diary/2026-12-13-ds4-tester-ipad.md`.

## Step 1: Agree requirements and start the build

**Author:** main

### Prompt Context

**Verbatim prompt:** Make it work for the PS5 controller as well. Maybe auto-detect based on connected controller?
**Interpretation:** Support `GCDualSenseGamepad` alongside `GCDualShockGamepad`, choosing the diagram, labels, and outputs from the controller that is connected.
**Inferred intent:** One app that can check either generation of PlayStation controller without any manual switching.

### What I did
Asked Markus one question: whether to exercise the DualSense adaptive triggers. He chose a few presets per trigger (Off, Resistance, Weapon, Vibration), with no tuning sliders. Everything else follows from the DS4 requirements: read every input iOS exposes, rumble, auto-detect, no light bar (declined in the DS4 round, and the same applies to the DualSense light bar and player LEDs). The DualSense diagram reuses the DS4 layout, since the physical layout matches, with DualSense labels (Create instead of Share).

Created the worktree `/.claude/worktrees/dualsense` on branch `worktree-dualsense` from `origin/main`, which now lives at github.com/maragubot/gamepadtester.

### Why
Adaptive triggers are the one DualSense output iOS exposes that the DS4 lacks, so leaving them out would leave a function untested.

### What worked
One question settled scope.

### What didn't work
Nothing yet; no code has been written.

### What I learned
Nothing new yet.

### What was tricky
Nothing so far.

### What warrants review
That the requirements above match what Markus agreed.

### Future work
Builder implements; Markus verifies both controllers on his iPad.
