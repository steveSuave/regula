# Spec: the rough edges of working in 3D

Written 2026-12-26 from [intent](intent.md) · Status: approved 2026-12-26, with the plan

Outcomes 1 to 6 of the intent, in two stages. Each stage ships by itself.

## Requirements, stage 1

**Deleting**

1. **The delete dialog does not list what came with a solid**: the plane of a face, an adapter, a cylinder's far circle. Its count is of what it lists.
2. **With nothing left to list there is no dialog.** A fresh cylinder goes at once, and one undo brings all of it back.
3. **Anything built on such a part is still listed**: a point on the far circle, a segment drawn in a face.

**Selecting several in 3D**

4. **A Select button stands under the views** in the view controls, in 3D only, 48 px high like the rest, on a phone and on a desktop.
5. **Pressed, it is tinted, and the next one-pointer drag draws a box**, wherever it starts: over an object, a plane's patch or a handle too. On release the selection becomes what the box holds (Shift adds to it, as in 2D), the button goes off, and a drag turns the figure again.
6. **It goes off without a box** when pressed again, on `Esc` or `V`, when a tool is chosen, in 2D and in a new document. Pressing it puts an active tool away.
7. **A tap and a two-finger gesture do what they always do, and leave it on.** A box broken off by a second finger selects nothing and leaves it on.

**What a box takes**

8. **An object is taken when everything drawn of it is inside the box**: a solid by its outline, a plane by its patch, a segment by its ends, a circle by its curve as the screen shows it. Angles and values count by the vertex or place they hang from, as in 2D. Lines and rays, hidden objects and scaffolding are never taken.
9. **The rule is the same in every view**, 3D on or off. A document with nothing in space runs today's code, and so does a base-plane object while the camera looks straight down.

**Taps that do nothing**

10. **In the 3D view, a tap on an object that the tool cannot use says so**, where the refusals of the active plane are said today, until the next tap that does something or a change of tool.
11. **The reason is the tool's own where it has one:**

| Tap | Message |
|---|---|
| Intersection: two round solids, a circle and a round solid, a circle and a plane | Intersection cannot combine those two |
| Intersection: two lines that no plane holds | Those two are not in one plane by construction, so they have no intersection |
| Intersection, Section, Area, Volume, Distance, Angle: it exists | That is already in the figure |
| Area: anything else, such as a sphere or the side of a cone | Area takes a polygon, a circle or a flat face |
| Section, first tap | Section takes a plane and a solid |
| Section, second tap, with a solid or a plane held | Now tap a plane / Now tap a solid |
| Any other object that a tool ignores | This tool cannot use that |

12. **An object that is built but cannot be drawn yet is announced**: "Built, but there is nothing to show in this position". A Section by a plane that misses the solid does this today without a word.
13. **Empty taps stay silent**, except a second tap of Section. Hide, Delete, Name Points and Copy Style stay as intent 010 left them, and so does the 2D view.

## Requirements, stage 2

**Taking a hidden point**

14. **When a tool takes a point that a solid hides, a message says so**, by name when it has one: "Took A, which is hidden behind a solid".
15. **The point is ringed until the next tap**, also when that tap completed the construction, where nothing is ringed today.
16. **What a tap takes does not change.** Neither does anything when the point can be seen, no tool is active, the tool did not use the point, or the camera looks straight down, where nothing counts as hidden.

**The base of a cone or a cylinder**

17. **Its centre and its rim point can be any points that lie in the active plane by construction**, as for the planar Circle tool.
18. **The solid follows them**, and a file, a refresh, a link and undo keep it.
19. **A point that is not in the plane is refused as now**, a point that only happens to be in it included.

## Design

**Deletion is a filter on the list.** `confirmCascadeDelete` drops `isInternal` objects and `SolidEndCircle`. The latter is only ever in a cascade when its cylinder goes. The command does not change.

**Select is a session flag**, `boxSelectProvider`, beside `spaceViewProvider`. `GeometryCanvas._panStart` asks it after navigation and before handles, labels and objects, and opens the band that 2D uses. While it is on, the long-press recognizer is not registered, so a slow start still draws a box.

**What a box takes is asked of the ink.** `SpaceHitTester.objectsWithin` reads `screenInkOf`, the one place where a kind becomes screen geometry, so the box and the tap agree on where an object is. Two kinds need more than their ink: lines and rays, which are never inside, and a conic, whose ink is clipped to the canvas and which is therefore asked whole.

*Rejected: extending `CanvasHitTester.objectsContainedIn`.* It works in base-plane coordinates, which an object of space does not have.

**A reason rides on `ToolIgnored`**, as an optional field. The notifier shows it only in the 3D view, and supplies the last row of the table when there is none. The order is: the tool's own reason, then the edge-on plane, then the general one.

*Rejected: answering `ToolRefused` instead.* It would speak in 2D as well, where an ignored tap has always been silent.

**Hidden is the painter's own answer.** Its `_collectOccluders` moves to a function that the canvas can call too, so a point is called hidden exactly when ink there is dashed. The canvas passes the answer in `ToolInput`. The notifier says whether the tool took the point: it is among the tool's previews, or a parent of what was committed, directly or through an adapter.

**The round solid tools make adapters.** A centre or rim point on another sheet that `liesIn` the active plane becomes its `ChartPoint`, an existing one if there is one, added by the solid's own command. Checked 2026-12-26 with a throwaway test: a cone on two adapters is defined and follows its rim point and its plane. No kind and no kernel code changes.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| Phone first | A 48 px button; nothing needs Shift, a key or a hover |
| One finger on empty canvas still orbits | The flag is off until pressed and goes off after one box |
| Nothing the user made is deleted unannounced | Only two sorts of parts are left off the list, and what is built on them is on it |
| A hint never blocks a tap | It takes no pointer and changes no result |
| No double explanation | One message at a time, in one place |
| 2D costs nothing | Flat documents run today's code for the box; ignored taps say nothing in 2D |
| The save format | Does not change: adapters under a circle are saved today |

## Confirmed with the plan

These go beyond the intent's words:

- **The box may start on an object** (5). A plane's patch covers much of a 3D canvas, so there is often no empty place to start from.
- **A plane is taken when its patch is inside** (8), and "delete everything in the box" then deletes it, with the dialog for what hangs from it.
- **The messages of 10 to 12 are for the 3D view only.**
- **Requirement 12** is not in the intent. It is the most confusing silent tap of all: undo has an entry and the canvas shows nothing.

## Areas of concern

- **A curve's ink is a polygon of at most 48 sides**, so a box edge within about a pixel of a large circle can go either way. Accepted.
- **The base plane is no object**, so "lies in it by construction" cannot be asked of it. While it is active, requirement 17 adds nothing: a point must be on its sheet, as now.
- **The far circle is in the object tree**, and is still left off the list, renamed or restyled or not. It is part of the cylinder.
- **A message after an ignored tap can become noise.** The general one is the likeliest offender; the look decides whether it stays.
