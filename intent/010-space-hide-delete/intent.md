# Intent: Hide and Delete work on objects of space

Author: SLevantis, drafted with Claude · Status: draft 2026-12-24, awaiting acceptance

## Problem

The Hide, Show/Hide and Delete tools act on whatever is tapped, but the app treats them as tools that build in the active plane. The plane then decides what they may see, and in a document of space it gets in the way. Each row was reproduced at the tool provider on 2026-12-24, with Hide and with Delete:

| Tap | What happens |
|---|---|
| A sphere (any solid, or a plane, is passed over by the same rule) | Nothing, and no message |
| A segment to a lifted point | Refused as not in the plane |
| A segment lying in the active plane but not built in it, such as a base edge while a face is active | Hide does nothing. Delete removes nothing but adds an empty undo step |
| Any object, a flat point included, while the active plane is seen edge-on, as the base plane is in the Front and Side views | Refused because the plane is edge-on |

A fifth case follows from the code and was not reproduced on the canvas: where a polygon over lifted points is in front of a flat one, the tool is handed the flat one. Delete would then ask about the first polygon and delete the second.

Until this is fixed, the way round is to select the object, then use the panel's Visible box or the Delete key.

## Proposed outcome

1. **Hide, Show/Hide and Delete act on the object under the tap**, whatever its kind, whichever plane is active, and from any view.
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
- The two tools in `lib/domain/tools/`, their tests, and the "Hide and Delete" candidate in `intent/README.md`.
- The save format does not change.

## Constraints

- **Every tap that changes something is one command, and one undo restores it**, including everything a delete took with it.
- **The warning before a cascading delete stays**, and names everything that will go.
- **Show/Hide can bring back whatever it can hide**, planes and solids included.
- **2D documents behave as they do now.**
- **The tools that build are unchanged**: the active plane still refuses them what is not in it.

## Questions for acceptance

- **Should a tap on a plane's patch hide or delete the plane?** Drafted as yes. The patch is a large target, but the hit test already ranks planes and solids below everything else, so the plane is taken only where nothing drawn is under the pointer. Between a plane and a solid, the nearer one is taken. Deleting a plane that something depends on asks first; hiding one, or deleting one with nothing depending on it, does not ask, and is one undo away. The alternative is that a patch ignores these tools, and a plane is hidden or deleted only through the panel or the Delete key.
- **Should the Name Points tool be fixed here too?** Drafted as no, because the candidate was Hide and Delete, but recommended. It also changes objects rather than building any, and it has the same cause, so by reading the code it refuses a lifted point, such as a pyramid's apex. This was not reproduced. With it in, the intent covers every tool that acts on existing objects and is still held to the active plane.
