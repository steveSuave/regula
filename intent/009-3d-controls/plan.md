# Plan: the 3D controls are where you look for them

Written 2026-12-23 from [spec](spec.md) · Status: done 2026-12-23, all three stages · Branch: `intent-009-3d-controls`

Three stages. Each ends green on the full gate with a look in the browser at desktop and phone size, and merges to `main`, which deploys it.

- **Stage A**: the Space group, the switch, the views, the compass and the chip.
- **Stage B**: the hint.
- **Stage C**: the glide.

## Files that change

| File | Change | Stage |
|---|---|---|
| `lib/presentation/canvas/view_controls.dart` | new: the top-edge overlay | A, B |
| `lib/presentation/canvas/active_plane_chip.dart` | the chip shrinks with an ellipsis; its placement moves to the overlay | A |
| `lib/main.dart` | the app bar loses two buttons; mounts the overlay; the compass moves out; the glide is requested | A, C |
| `lib/presentation/panels/toolbar.dart` | the Space group always there, disabled or calling `onSpaceTool` | A |
| `lib/application/providers/orbit_hint_provider.dart` | new | B |
| `lib/application/providers/camera_glide_provider.dart` | new | C |
| `lib/presentation/canvas/space_view.dart` | the in-between camera, a pure function | C |
| `lib/presentation/canvas/geometry_canvas.dart` | records the first orbit; runs the glide | B, C |
| `docs/DECISIONS.md` | §"The space view is a camera over one document": where the controls are (A), the glide is a picture (C) | A, C |
| `README.md`, `intent/README.md` | the 3D view's description; status | A–C |

## Order of work

**Stage A**

1. **Baseline**: analyze, VM suite with goldens, browser suite. Counts recorded here.
2. **The Space group.** Tests: present in 2D and 3D; a choice in 2D turns 3D on and activates the tool; a dismissed menu or a cancelled dialog changes nothing; disabled with its reason in a hyperbolic document. The existing test that it is absent in 2D is rewritten. Its own commit.
3. **The overlay.** Tests, at 1280, 400 and 360 px wide: the switch has the same rectangle before and after each press; no two parts overlap with 3D on, the view rotated and a long plane name; every target is at least 48 px; a press on a part does not reach the canvas, and a press between parts does; a view is marked exactly at its angles.
4. **The app bar loses its buttons.** `space_view_flow_test` and the plane chip's test go through the switch, and keep every claim about where the camera ends. The compass test keeps its behaviour and gets its new position. DECISIONS, README; gate, look, merge.

**Stage B**

5. **The hint.** Tests: shows on entering 3D and on opening a document of space; a touch orbit ends it for good, over a restart; a cancelled orbit does not; not shown in 2D; a drag that starts on it orbits. Gate, look, merge.

**Stage C**

6. **The in-between camera.** Tests: the centre is fixed at every fraction, through edge-on; the short way round; both ends exact.
7. **The glide.** Tests: the provider holds the destination from the first frame; the painter's camera is in between, then the destination; a pointer down, a scroll, Fit and Undo each behave as with no glide; 2D pressed in mid-glide ends at tilt 0; New during a glide shows the new document's camera; no ticks with animations disabled. DECISIONS; gate, look, merge; the intent closed.

## Risks

| Risk | Answer |
|---|---|
| Existing canvas tests tap where the switch or the views now are | Found by step 3's full run. Such a test moves its figure, never its claim |
| `SegmentedButton` may not give a 48 px target or a fixed width | Step 3 tests it first; two plain ink wells otherwise |
| A glide over a heavy figure drops frames | It costs what an orbit costs per frame, and it runs on time, not frames, so it still ends at 250 ms |

## Progress

**Baseline** (2026-12-23, at `1ed0ca2f`): analyze clean, 4535 VM tests, 20 browser tests.

**Stage A** done 2026-12-23: 4547 VM tests, 20 browser tests, a headless Chrome look at 1280 × 800 with a mouse and 400 × 800 with touch.

- The switch is two ink wells and not a `SegmentedButton`, for a fixed 48 px target; large system text shrinks to fit it.
- The Space group and the overlay went in as one commit, not two: both change the same lines of `main.dart`.
- The canvas gives up the chip below 86 px of room for it, the compass when the row is under 160 px, and the switch under 96 px.

**Stage B** done 2026-12-23: 4549 VM tests, 20 browser tests, the same look with the hint.

- The one stored value is `orbitLearned`. Only a finished orbit that moved the camera sets it.

**Stage C** done 2026-12-23: 4559 VM tests, 20 browser tests. The look caught in-between frames at both sizes, a drag begun in mid-glide, and no in-between frame with `prefers-reduced-motion`.

- The request holds the destination too, and `CameraGlideNotifier.glideTo` sets both at once, so a caller cannot ask for a glide and forget to move the camera.
- Reduced motion is read twice: Android and the web report `disableAnimations`, iOS reports `reduceMotion`.
- Not looked at on a real phone.
