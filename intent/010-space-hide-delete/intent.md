# Intent: Hide, Delete and Name Points work on objects of space

Author: SLevantis, drafted with Claude · Status: accepted 2026-12-24, with planes and with Name Points; [spec](spec.md) and [plan](plan.md) drafted

## Problem

The Hide, Show/Hide and Delete tools act on whatever is tapped, but the app treats them as tools that build in the active plane. The plane then decides what they may see, and in a document of space it gets in the way. Each row was reproduced at the tool provider on 2026-12-24, with Hide and with Delete:

| Tap | What happens |
|---|---|
| A sphere (any solid, or a plane, is passed over by the same rule) | Nothing, and no message |
| A segment to a lifted point | Refused as not in the plane |
| A segment lying in the active plane but not built in it, such as a base edge while a face is active | Hide does nothing. Delete removes nothing but adds an empty undo step |
| Any object, a flat point included, while the active plane is seen edge-on, as the base plane is in the Front and Side views | Refused because the plane is edge-on |

Two more, reproduced the same day after the draft:

- **Delete can remove the wrong object.** Where a polygon over lifted points is in front of a flat one, the hit test gives the lifted one first, and the tool deletes the flat one. The canvas asks about the object it hit, so the warning is about the wrong one too.
- **Name Points has the same cause.** It refuses a lifted point, and every point while the active plane is edge-on. On a point that lies in the active plane but was not built in it, it throws ("Unknown object id") and names nothing.

Until this is fixed, the way round is to select the object, then use the panel's Visible box or the Delete key.

## Proposed outcome

1. **Hide, Show/Hide and Delete act on the object under the tap**, whatever its kind, whichever plane is active, and from any view. **Name Points does the same for any point.**
2. **What the tool acts on is what the tap hit.** Nothing in front is skipped in favour of something behind it, and the object the delete dialog asks about is the one deleted.
3. **A tap that changes nothing adds no undo step.**
4. **A plane can be hidden or deleted by a tap on its patch**, when nothing drawn is under the pointer.

**Not in this intent**

- Hiding or deleting several objects with one gesture.
- Which object a tap hits: the hit test's order stays as it is.
- The panel, the Delete key, and hiding or deleting the selection when a tool is switched on. These do not go through the active plane.
- What the active plane admits to the tools that build.

## Affected users and systems

- Everyone who draws in space, on a phone as well as a desktop.
- The three tools in `lib/domain/tools/`, their tests, and the "Hide and Delete" candidate in `intent/README.md`.
- The save format does not change.

## Constraints

- **Every tap that changes something is one command, and one undo restores it**, including everything a delete took with it.
- **The warning before a cascading delete stays**, and names everything that will go.
- **Show/Hide can bring back whatever it can hide**, planes and solids included.
- **2D documents behave as they do now.**
- **The tools that build are unchanged**: the active plane still refuses them what is not in it.

## Answered at acceptance (2026-12-24)

- **A tap on a plane's patch hides or deletes the plane.** The hit test already ranks planes and solids below everything else, so the plane is taken only where nothing drawn is under the pointer; between a plane and a solid, the nearer one is taken. Deleting a plane that something depends on asks first.
- **Name Points is fixed here too.**
