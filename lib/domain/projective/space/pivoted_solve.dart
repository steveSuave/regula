import 'dart:math' as math;

/// The solution of `rows[i] · x = values[i]` read off the best-conditioned
/// rows, as many as there are unknowns; null when no such rows span the
/// unknowns, that is when what the ones chosen leave of every other row is
/// at most [flat] long.
///
/// The other rows are not used and not averaged in: whether they hold is
/// the caller's question, asked of the answer (intent 019). A least-squares
/// fit would answer for a figure that has no sphere with a sphere through
/// none of its corners.
///
/// **Which rows are best is pivoting.** Each step takes the row that is
/// longest once the directions of the rows before it are taken out. So a
/// row left over is a combination of the chosen ones with coefficients of
/// about one, and an error in a chosen row reaches it unmagnified, however
/// nearly the rows are dependent.
///
/// **The second pass over each direction is needed.** On a very flat solid
/// what is left of a row is mostly rounding along the directions already
/// taken. Normalized as it is, it is not perpendicular to them, and a flat
/// pyramid's corners missed their own sphere by 4e-9 of its size (the
/// harness of intent 019).
List<double>? pivotedSolve(
  List<List<double>> rows,
  List<double> values, {
  required double flat,
}) {
  if (rows.isEmpty) {
    return null;
  }
  final unknowns = rows.first.length;
  final left = [for (final row in rows) List.of(row)];
  final taken = List.filled(rows.length, false);
  final directions = <List<double>>[];
  final along = <double>[];
  for (var step = 0; step < unknowns; step++) {
    var best = -1;
    var length = flat;
    for (var i = 0; i < rows.length; i++) {
      if (taken[i]) {
        continue;
      }
      final norm = math.sqrt(_dot(left[i], left[i]));
      if (norm > length) {
        best = i;
        length = norm;
      }
    }
    if (best < 0) {
      return null;
    }
    taken[best] = true;
    final direction = [for (final value in left[best]) value / length];
    for (final before in directions) {
      _removeAlong(direction, before);
    }
    final norm = math.sqrt(_dot(direction, direction));
    for (var j = 0; j < unknowns; j++) {
      direction[j] /= norm;
    }
    // This row's own equation gives the unknown's coordinate along its
    // direction, the ones before it being known.
    var value = values[best];
    for (var k = 0; k < directions.length; k++) {
      value -= _dot(rows[best], directions[k]) * along[k];
    }
    along.add(value / _dot(rows[best], direction));
    directions.add(direction);
    for (var i = 0; i < rows.length; i++) {
      if (!taken[i]) {
        _removeAlong(left[i], direction);
      }
    }
  }
  return [
    for (var j = 0; j < unknowns; j++)
      [for (var k = 0; k < unknowns; k++) directions[k][j] * along[k]]
          .reduce((sum, term) => sum + term),
  ];
}

double _dot(List<double> a, List<double> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// Takes out of [row] what it has along the unit [direction].
void _removeAlong(List<double> row, List<double> direction) {
  final along = _dot(row, direction);
  for (var i = 0; i < row.length; i++) {
    row[i] -= direction[i] * along;
  }
}
