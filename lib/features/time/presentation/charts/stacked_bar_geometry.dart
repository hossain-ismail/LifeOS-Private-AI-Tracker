/// Where the parts of a stacked bar chart go. Only numbers, so it can be
/// tested without drawing anything.
abstract class StackedBarGeometry {
  /// For each bar, its segments from the bottom up. [from] and [height] are
  /// fractions (0 to 1) of the chart's full height: the tallest bar fills it,
  /// the others are in proportion. A zero or negative segment is left out. A
  /// chart with nothing in it has no segments at all.
  static List<List<({int index, double from, double height})>> layout(
    List<List<int>> stacks,
  ) {
    final totals = [
      for (final s in stacks) s.fold<int>(0, (a, v) => a + (v > 0 ? v : 0)),
    ];
    final tallest = totals.fold<int>(0, (m, t) => t > m ? t : m);
    return [
      for (final stack in stacks)
        () {
          if (tallest <= 0)
            return <({int index, double from, double height})>[];
          final out = <({int index, double from, double height})>[];
          var below = 0;
          for (var i = 0; i < stack.length; i++) {
            if (stack[i] <= 0) continue;
            out.add((
              index: i,
              from: below / tallest,
              height: stack[i] / tallest,
            ));
            below += stack[i];
          }
          return out;
        }(),
    ];
  }
}
