# Spec: Hide, Delete and Name Points work on objects of space

Written 2026-12-24 from [intent](intent.md) · Status: drafted, awaiting approval with the plan

## Requirements

1. **Hide, Show/Hide and Delete act on the first object the hit test gives**, of any kind: points, lines and polygons of space, solids, planes, and everything flat.
2. **Name Points names the first object hit if it is a point**, lifted or on any plane, and ignores anything else, as now.
3. **The active plane has no say over these tools.** The result is the same with the base plane, another plane or a face active, and with that plane seen edge-on.
4. **The object the delete dialog asks about is the object deleted.**
5. **A tap that changes nothing adds no undo step**, and nothing throws.
6. **An empty tap says nothing.** In particular it no longer says that the plane is edge-on, since these tools place nothing in it. The same goes for Copy Style, which shows that message today.
7. **Show/Hide brings back a hidden plane or solid** by a tap on its dimmed picture.
8. **Hiding or deleting the active plane leaves the app usable.** Deleted, the base plane becomes active, as after an undo that removes a plane. Hidden, it stays active and the chip still names it, as when it is hidden from the panel.

Unchanged: the hit test's order; every tool that builds; the cascade dialog; the save format; 2D documents; every golden.

## Design

**A fourth `ToolScope`, `tapped`**: the tool acts on an existing object and builds nothing, so no plane is involved. Hide, Show/Hide, Delete, Name Points and Copy Style declare it.

- `PlaneScope.adapt` returns the input untouched for it, and holds nothing for its commit.
- `ToolNotifier.handleInput` gives such a tool an unplaced tap, and does not turn an ignored one into the edge-on message.

The canvas does not change. `_tapDelete` already asks about the first hit, and the tool now gets that same hit.

*Rejected: `ToolScope.space`*, which is what Copy Style declares today. It fixes every row of the intent's table except the message: a tool of space may need a point of the plane (Distance does), so an ignored, unplaced tap has to say why. These tools never need one.

*Rejected: skipping `PlaneScope` for tools named in the notifier.* What a tool wants of the plane is said by the tool.

## Intent constraints → how each is met

| Constraint | How |
|---|---|
| One command per tap, one undo restores it | The commands do not change. Tested on a solid and on a plane with dependents |
| The cascade warning stays, and names what will go | Same dialog, now about the object that is deleted |
| Show/Hide brings back what it hides | The painter dims, and the hit test includes, hidden planes and solids already. Tested by a tap |
| 2D documents behave as now | There every hit is on the base sheet and already passes untouched. Existing tests stay as they are |
| Building tools unchanged | Their scopes and their branch of `PlaneScope` are not edited |

## Decision to confirm with the plan

- **Copy Style moves to the new scope.** It is not in the intent. The change is one line, and it removes the same wrong message.

## Areas of concern

- **The delete dialog can list scaffolding.** A face's plane and the adapters are real dependents, so deleting a solid that was worked in can ask about an object the user never made. The Delete key does this today, and the intent leaves that path alone. Left as a candidate.
- **A solid is a large target.** A tap inside one that misses its edges now hides or deletes it, where it did nothing before. That is the request. Its corners and edges are objects of their own and stay.
