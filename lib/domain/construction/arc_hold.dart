/// One gesture's hold on a construction's great-circle arcs (intent 031):
/// while any is out, an arc stays on the side it is on instead of being
/// the shorter one, so an end carried through the place opposite the
/// other does not throw the arc across the sphere.
///
/// Taken with `Construction.holdArcs` and given up with [release], once:
/// a second call does nothing, so a session may release in both `end`
/// and `cancel`.
class ArcHold {
  ArcHold(this._onRelease);

  final void Function() _onRelease;
  bool _released = false;

  /// Whether [release] has been called.
  bool get isReleased => _released;

  void release() {
    if (_released) {
      return;
    }
    _released = true;
    _onRelease();
  }
}
