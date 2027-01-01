# Spec: every tool of space that makes a point makes it on a sphere

Written 2027-01-01 from [intent](intent.md) · Status: drafted (express), waiting for approval with the [plan](plan.md)

## The tools

Every caller of `ToolInput.freePoint` in `lib/`, and what this intent does with it:

| Caller | Tools | Here |
|---|---|---|
| `point_resolution.dart` | the shared ladder | is what the others move onto |
| `plane_tool.dart` | Plane | done in intent 022; moves onto the ladder with the rest (requirement 5) |
| `point_and_plane_tool.dart` | Perpendicular to a plane, Parallel plane | **changed** |
| `point_and_line_tool.dart`, `ToolScope.space` | Parallel line, Perpendicular plane (to a line) | **changed** |
| `point_and_line_tool.dart`, `ToolScope.plane` | Perpendicular line, Projection | a tool of the plane: untouched |
| `transform_object_tool.dart`, the point slots after the first, in space | Translate, Reflect in a point, Dilate | **changed**: these go through the ladder already, without the sphere's rung |
| `transform_object_tool.dart`, the first slot | every transform | untouched: a tap on a sphere there is the sphere to be transformed |
| `two_line_or_three_point_tool.dart`, `random_shape_stamp_tool.dart` | Angle bisector, the stamps | tools of the plane: untouched |

## Requirements

1. **A tap that is not the tool's other operand is a tap for its point, and goes to the shared ladder** (`tryResolvePoint` with `onSpheres`). For the four tools of `PointAndPlaneTool` and `PointAndLineTool` in space, and for the point slots of a transform of space.
2. **The operand comes first, as today.** An existing point under the tap is the point. A plane under the tap of a point-and-plane tool is its plane, a line under the tap of a point-and-line tool is its line, while that slot is empty.
3. **A sphere under the tap, nearer the viewer than the active plane's ground, takes the point as a `PointOnSphere`.** The rule is `pointOnSphereUnder` and nothing else; no tool has a depth test of its own.
4. **What else the ladder brings to these tools**, each new:
   - a tap on a curve that is not the tool's operand glues a point to it: a line or a circle for the plane tools; a circle, or a second line once a line is held, for the line tools;
   - a tap on a crossing of two such curves makes the intersection point;
   - a tap on bare ground snaps to the grid when the grid is on, as the Point tool's does;
   - a corner or a straight side of a section takes the point, as for Segment.
5. **The Plane tool's hand-made point goes the same way**, so that one function makes a point for every tool of space. A sphere in front of the ground takes the point as before. One behind the ground is seen through to the plane, where the tool ignored the tap: that is the one rule, and what Segment does (corrected in step 4). A line is still the tool's line or nothing, never a place for a point: after two points of it a third would name no plane.
6. **One undo step per use**: the new point and what is built on it in one `MacroCommand`, as today.
7. **A tap the tool cannot use says so.** With its point already held, a tap on a sphere, or on anything else that is not the missing operand, is ignored with `ScopeRefusal.notUsable` ("This tool cannot use that"); a tap for a point that finds only a solid, a plane's patch or a face to stand behind is `wantsPoint`, as the transforms say it today. No tap is silent.
8. **Nothing changes for a tool of the plane**, and a planar document's taps with these tools build what they built.
9. **No file change.** Every kind made exists already.

## Design

- One function in `point_resolution.dart`, `resolveSpacePoint(input, newId)`: the transform tool's `_pointTap` filter (an existing point wherever it is; a curve only if a point can be glued to it from this sheet; a sphere kept), then `tryResolvePoint(…, onSpheres: true)`. It answers a point, or the reason there is none. `TransformObjectTool`, `PointAndPlaneTool`, `PointAndLineTool` and `PlaneTool` call it; `_pointTap` moves there and is not copied.
- `PointAndLineTool` with `ToolScope.plane` keeps its own `freePoint` branch. The class is one, and the scope decides.
- The tools' `previewPositions` read `position`, which a point on a sphere does not have. The marker for a held new point of space is whatever Segment shows for one today; the plan checks and uses the same.

## Constraints of the intent

| Constraint | How it is met |
|---|---|
| One rule, no copy of the depth test | Requirement 3; `resolveSpacePoint` is the only caller added |
| Nothing a tool does today changes except on a sphere | Departed from, by the answer given at acceptance: requirement 4 is the list of what else changes |
| One command per use, a test per tool | Requirement 6; plan steps 2 to 4 |
| Tools of the plane see through a sphere | Requirement 8; `PlaneScope` is not touched |

## Open questions carried over

- **Tool by tool or all at once?** All at once in the domain, since it is one function; a commit per tool class.
- **The first slot of a transform** stays a free point of the plane with no ladder. It is the transforms' own documented choice and not this intent's.

## Areas of concern

- **A circle of another plane under a tool of space.** The ladder glues by the tap's place in the active plane, which means nothing in another plane's coordinates. The transform tool's filter drops such a circle; Segment and Line hand the ladder the tap unfiltered. Step 1 tests what Segment does there, and if it glues wrongly that is reported and fixed by the same filter, in its own commit.
- **A line tool with its line held now glues to a second line** where it ignored it. Someone who tapped a second line by mistake gets a point they did not ask for, in one undo step with the parallel.
- **A plane's patch under a tap for a point** is still ground to stand behind and not a place for a point: with the plane held, Perpendicular to a plane tapped inside another plane's patch says `wantsPoint`. A point in a plane takes making that plane active, as everywhere.
