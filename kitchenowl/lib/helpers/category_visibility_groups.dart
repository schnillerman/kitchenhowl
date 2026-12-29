import 'package:kitchenowl/models/category.dart';

/// [categories] with the shown ones first and the [hidden] ones below them,
/// each group in the order of [categories]
List<Category> shownCategoriesFirst(
  List<Category> categories,
  bool Function(Category category) hidden,
) =>
    [
      ...categories.where((e) => !hidden(e)),
      ...categories.where(hidden),
    ];

/// The new order of [ordered] (the stored order of a list) after the category
/// at [oldIndex] of [shownCategoriesFirst] was dragged to [newIndex] (counted
/// without the dragged category).
///
/// The category stays in its group: a drop beyond the group puts it at its
/// edge. It moves next to its new neighbor of the same group, so every other
/// category keeps its place in [ordered], those of the other group included.
List<Category> moveCategoryInGroup(
  List<Category> ordered,
  bool Function(Category category) hidden,
  int oldIndex,
  int newIndex,
) {
  final shown = shownCategoriesFirst(ordered, hidden);
  final category = shown[oldIndex];
  final group = shown.where((e) => hidden(e) == hidden(category)).toList();
  final start = hidden(category) ? shown.length - group.length : 0;
  final groupIndex = (newIndex - start).clamp(0, group.length - 1);

  group.remove(category);
  final result = List.of(ordered)..remove(category);
  if (group.isEmpty) return ordered;
  if (groupIndex < group.length) {
    // before its new successor of the same group
    result.insert(result.indexOf(group[groupIndex]), category);
  } else {
    // after its new predecessor, the last one of the group
    result.insert(result.indexOf(group.last) + 1, category);
  }

  return result;
}
