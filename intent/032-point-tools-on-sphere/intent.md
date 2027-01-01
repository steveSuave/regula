# Intent: every tool of space that makes a point makes it on a sphere

Author: SLevantis, drafted with Claude · Status: accepted 2027-01-01 (express), the three open questions answered as proposed

## Problem

Intent 022 taught the Point tool, and the tools of space that collect points the shared way, to make a point on a sphere when a sphere is tapped: Segment, Line, Ray, Midpoint, Distance, Plane, the Sphere tools.

The tools that take "a point and a plane" or "a point and a line" make their own point by hand and were left as they were. Tapped on a sphere they do nothing: Perpendicular to a plane, Parallel plane, a parallel or a perpendicular line of space. So the plane parallel to a given one through a place on a sphere takes the Point tool first, and the tool gives no reason for its silence.

## Proposed outcome

1. **Each of these tools, tapped on a sphere for its point, makes a point of the sphere there**, by the rule the others use: the sphere has the tap when its surface is nearer the viewer than the active plane.
2. **The whole use is one undo step**, the point with what is built on it.
3. **A tool that cannot use a tap on a sphere says so**, and is not silent.

**Not in this intent**

- The tools of the plane. Their points are made in the plane, and they see through a sphere.
- Cones and cylinders as hosts (intent 030).
- Any change to what these tools build.

## Affected users and systems

- Anyone building on a sphere.
- `PointAndPlaneTool`, `PointAndLineTool` and whatever else calls `ToolInput.freePoint` for a point of space; `pointOnSphereUnder`; the refusals.

## Constraints

- **One rule.** The tools go through the shared ladder, or call the one function it calls. No tool gets a copy of the depth test.
- **Nothing a tool does today changes** except what a tap on a sphere does.
- **The standing project rules hold**: one command per use, a test per tool.

## Open questions, to answer at acceptance

- **Should these tools move onto the shared ladder altogether?** They would then also glue to a curve and snap to a crossing, which they do not today. Proposed: yes, since that is what the ladder is for, with the list of what changes written in the spec.
- **Which tools are these, exactly?** The spec begins by listing every caller of `ToolInput.freePoint` in a tool of space.
- **Is this an express intent?** Proposed: yes. It is small and has one rule.
