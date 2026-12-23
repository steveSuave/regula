# Spec: the 3D controls are where you look for them

Written 2026-12-23 from [intent](intent.md) · Status: draft, to be approved with the [plan](plan.md)

## Requirements

**The Space tools**

1. **The Space group is always in the toolbar**, in the place it has today, in 2D and 3D.
2. **Choosing one of its tools in 2D turns the 3D view on**, then activates the tool, as the shortcuts do. Opening the menu and choosing nothing, or cancelling a tool's dialog, changes nothing.
3. **In a non-Euclidean geometry the button is disabled**, with the tooltip "Space tools need Euclidean geometry".

**The switch and the views**

4. **A 2D | 3D switch floats at the canvas's top right**, 12 px from the edges, always shown. Pressing the half that is already on does nothing. The app bar loses both its 3D button and the Views button.
5. **In 3D the views are directly under the switch**: Oblique, Top, Front, Side. With docked panels they are a list; with drawer panels (shortest side under 600 px, the app's one layout gate) they are a single "Views" button that opens the same four.
6. **A view is marked when the camera is exactly there.** Turning the figure by hand clears the mark. Entering 3D keeps the 2D rotation, as today, so it marks nothing.
7. **The compass sits to the left of the switch.** It still shows only while the view is rotated, and still straightens it.
8. **No 3D control moves another.** The switch keeps its place whatever is pressed and whatever appears.
9. **The plane chip stays at the top left** and gives way when space is short: its name is cut with an ellipsis before it meets the compass or the switch. Screen readers get the whole name.

**The hint**

10. **"Drag empty space to turn the figure"** shows whenever 3D is on, beside the views, until the user completes one orbit. After that it never shows again on that device. A press on it goes through to the canvas.

**The animation**

11. **The camera glides for 250 ms** when the switch or a view is pressed, and when a Space tool turns 3D on. The figure's centre stays where it is on screen throughout, and the rotation goes the short way round.
12. **Any press on the canvas, and any other change of the camera, ends the glide at once** at its destination.
13. **No glide when the device asks for reduced motion.** File > New and Open, Fit, Reset and the compass do not glide.

**Unchanged**

14. Where the camera ends for the switch and each view; every gesture; undo; the save format; `lib/domain/`; every golden.

## Design

### The overlay (`lib/presentation/canvas/view_controls.dart`, new)

One widget lays out the top edge, so its parts cannot cover each other:

```
[plane chip ……]                    [compass] [2D|3D]
                            [hint]           [views]
```

- The top row is a `Row`: the chip is flexible and left-aligned, the compass and the switch have fixed sizes and are right-aligned. The views and the hint hang below.
- Every target is at least 48 px. The compass becomes 48 px square so that it fits the row.
- Empty parts of the overlay take no pointer, so the canvas under them still draws and drags.
- The switch calls back to `EditorScreen`, which keeps the camera code it has (`_toggleSpaceView`, `_applySpaceViewPreset`).

`GeometryToolbar` gains an `onSpaceTool` callback, called once a Space tool has been chosen. `GeometryMenu(onFrameAbsolute:)` is the precedent.

### The hint (`orbit_hint_provider.dart`, new)

A `bool` kept in shared preferences, like the theme. `GeometryCanvas` sets it when an orbit ends having moved the camera; a cancelled orbit does not count.

### The glide is a picture, not a state

`viewportProvider` takes the destination immediately, as now. `GeometryCanvas` alone holds the glide, and gives the painter an in-between viewport while it runs. Everything else (hit tests, gestures, Fit, export, the compass) reads the destination.

- A small `cameraGlideProvider` carries the request: from which camera, to which, about which point. An in-between camera is `orbitedAbout(centre)` with rotation and tilt interpolated, so the centre is fixed by construction. The last frame is the destination itself, not a computed equal.
- A second press during a glide starts from the camera on screen.
- A pointer down, or a `viewportProvider` value that is not the glide's destination, ends it.

*Rejected: writing each frame into `viewportProvider`.* A gesture would take its baseline from a camera still moving. Interrupting a return to 2D would leave the planar view tilted, which `spaceViewProvider` promises never happens. Fit in mid-flight would keep the half-way tilt.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Controls do not come and go in the app bar | Requirements 1 and 4 leave its contents fixed |
| Pressing a 3D control moves no other | The switch is anchored to the corner; the compass is beside it and not under the views. Tested by position |
| Phone first, 48 px | Sizes above; flow tests with touch at 360 and 400 px wide |
| Overlays do not cover each other | One layout for the top edge. Tested by rectangles at 360 px with a long plane name |
| The camera ends exactly where it does today | The destination is computed by the same functions and stored at once |
| A gesture takes over at once; reduced motion | Requirements 12 and 13 |
| Outside undo, not saved | No command, no codec change |
| 2D drawing unchanged | With no glide the painter gets the viewport it gets now. The goldens paint the scene without the overlay |

## Departures from the intent's sketch

- **The compass is beside the switch, not under the views.** In 2D with a turned view it would sit directly below the switch, and pressing 3D would push it down.
- **The phone's button always says "Views"**, not the current view, so that it does not change width as the figure turns.

## Areas of concern

- **The switch covers a corner of the canvas**, about 96 × 48 px, in 2D too. Accepted with the intent.
- **A very narrow canvas** (a small window with both panels docked) leaves the chip only its icon and close mark. Below about 270 px the row no longer fits, and the chip is dropped first.
- **A press during a glide jumps to the destination** instead of catching the figure in flight. At 250 ms this should pass unnoticed; the browser look checks it.
- **A Space tool stays active on going back to 2D**, as today.
