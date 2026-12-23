# Intent: the 3D controls are where you look for them

Author: SLevantis, drafted with Claude · Status: draft 2026-12-23, awaiting acceptance

## Problem

Turning the 3D view on adds two buttons to the app bar, in two places. The user finds the first "from nowhere" and the second "somewhat unexpected".

- **Space** (planes, solids; the layers icon) appears at the end of the geometry tools, away from the 3D button that was pressed. Until then, nothing in the app bar says that these tools exist.
- **Views** (Top, Front, Side, Oblique) appears beside the 3D button under a camera icon, which does not suggest a choice of views.
- The row is right-aligned, so where it fits the window the new Views button also pushes the 3D button left, out from under the pointer. On a phone the row scrolls, so the 3D button and either new one can be off screen.
- The 3D controls do not mention that dragging empty canvas turns the figure.

The app bar already has a rule against this, written beside the style button in `lib/main.dart`: "a toolbar whose buttons come and go is a toolbar you cannot aim at".

## Proposed outcome

1. **The Space tools button is always in the toolbar.** Choosing one of its tools in 2D turns the 3D view on, as those tools' keyboard shortcuts already do. In a non-Euclidean geometry the button is greyed out, and its tooltip says why.
2. **The 3D switch moves to the canvas, and the camera button goes.** A 2D | 3D switch sits in the canvas's top-right corner, with the compass. In 3D, the four views open directly under it. The switch itself does not move when pressed. On a phone the views may collapse to one button.
3. **A hint says how to turn the figure.** Entering 3D shows "Drag empty space to turn the figure", which goes away after the first orbit.
4. **The change of view is animated**, about 250 ms, between 2D and 3D and between the four views, so that it reads as the same drawing being tipped over.

**Not in this intent**

- A draggable view cube. It could replace the list of views later.
- A separate toolbar for 3D, which would split the tools between two places.
- New space tools, or changes to what the existing ones do.
- The gestures: orbit, pan, zoom and twist stay as they are.
- The chip that names the active plane, at the canvas's top left.

## Affected users and systems

- Everyone who uses the 3D view, on a phone as well as a desktop. Those who stay in 2D see one more toolbar button, and the 3D button in a new place.
- The app bar, the geometry toolbar, the canvas overlays (compass, plane chip, hints) and the camera transitions. The README's description of the 3D view.
- `lib/domain/` and the save format do not change.

## Constraints

- **Controls do not come and go in the app bar.** Pressing a 3D control moves no other control.
- **Phone first.** Every control is a touch target of at least 48 px, and is reachable without scrolling the app bar, except the Space tools, which stay with the other tools.
- **The overlays do not cover each other** at phone width: switch, views, compass, plane chip and hints. A press on one never reaches the canvas beneath it.
- **The camera ends exactly where it does today** for the switch and for each view. A gesture during the animation takes over at once, and a device set to reduce motion gets no animation.
- **Camera moves stay outside undo**, and are not saved.
- **2D drawing is unchanged**, and the existing goldens stay identical.

## Questions for acceptance

1. **How often does the hint show?** Proposed: each time 3D is entered, until the user has orbited once; that is then remembered on the device.
2. **Is the switch always on the canvas, also for someone who only works in 2D?** Proposed: yes, since a control that hides is the problem being fixed.
3. **Is the animation (item 4) in?** It is the one part that is polish rather than a fix. Proposed: yes, built last.
