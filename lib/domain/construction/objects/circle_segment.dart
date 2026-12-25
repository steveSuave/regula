import 'arc.dart';

/// The region a chord cuts from a circle: the [Arc] from [start] to [end]
/// through [via], closed by the straight chord between its ends. [via]
/// picks the side, so the smaller piece and the larger are both one of
/// these.
///
/// Not a `Segment`, which is a piece of a line.
///
/// It *is* an [Arc] (intent 013): the carrier, the extent, incidence,
/// area, glued points and intersections are the arc's. The chord is an
/// edge of the region and not a second carrier, as a `Sector`'s radii
/// are, so nothing glues to it or intersects it.
///
/// A switch over kinds must therefore ask for a `CircleSegment` **before**
/// `Arc` wherever the outline is drawn, hit, measured, named, copied or
/// saved. One that does not still compiles, and leaves the outline open.
class CircleSegment extends Arc {
  CircleSegment({
    required super.id,
    required super.start,
    required super.via,
    required super.end,
    super.attributes,
  });
}
