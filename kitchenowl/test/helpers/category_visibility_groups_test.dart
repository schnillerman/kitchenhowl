import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/category_visibility_groups.dart';
import 'package:kitchenowl/models/category.dart';

void main() {
  const a = Category(id: 1, name: 'A');
  const b = Category(id: 2, name: 'B');
  const c = Category(id: 3, name: 'C');
  const d = Category(id: 4, name: 'D');
  const e = Category(id: 5, name: 'E');
  // the stored order mixes both groups
  const ordered = [a, b, c, d, e];
  bool hidden(Category category) => category == b || category == d;

  List<String> names(List<Category> categories) =>
      categories.map((e) => e.name).toList();

  test('shown categories come first, each group keeps its order', () {
    expect(names(shownCategoriesFirst(ordered, hidden)), [
      'A',
      'C',
      'E',
      'B',
      'D',
    ]);
    expect(names(shownCategoriesFirst(ordered, (_) => false)), names(ordered));
  });

  // indexes of the shown order A C E | B D; the new index is counted without
  // the dragged category, as the reorderable list reports it
  test('moving a shown category keeps the hidden ones in place', () {
    final moved = moveCategoryInGroup(ordered, hidden, 2, 0);

    expect(names(moved), ['E', 'A', 'B', 'C', 'D']);
    expect(names(shownCategoriesFirst(moved, hidden)), [
      'E',
      'A',
      'C',
      'B',
      'D',
    ]);
  });

  test('a shown category moved to the end of its group stays shown first', () {
    for (final newIndex in [2, 3, 4]) {
      final moved = moveCategoryInGroup(ordered, hidden, 0, newIndex);

      expect(names(shownCategoriesFirst(moved, hidden)), [
        'C',
        'E',
        'A',
        'B',
        'D',
      ]);
      // the hidden ones keep their order and their neighbors
      expect(names(moved), ['B', 'C', 'D', 'E', 'A']);
    }
  });

  test('moving a hidden category keeps the shown ones in place', () {
    final moved = moveCategoryInGroup(ordered, hidden, 4, 3);

    expect(names(moved), ['A', 'D', 'B', 'C', 'E']);
    expect(names(shownCategoriesFirst(moved, hidden)), [
      'A',
      'C',
      'E',
      'D',
      'B',
    ]);
  });

  test('a hidden category dropped among the shown ones stays below them', () {
    final moved = moveCategoryInGroup(ordered, hidden, 3, 0);

    expect(names(shownCategoriesFirst(moved, hidden)), [
      'A',
      'C',
      'E',
      'B',
      'D',
    ]);
  });

  test('a category alone in its group keeps the order', () {
    bool onlyB(Category category) => category == b;

    expect(moveCategoryInGroup(ordered, onlyB, 4, 0), ordered);
  });
}
