import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/helpers/category_move.dart';
import 'package:kitchenowl/models/category.dart';
import 'package:kitchenowl/models/item.dart';

void main() {
  const baking = Category(id: 1, name: 'Baking');
  const frozen = Category(id: 2, name: 'Frozen');
  const flour = Item(id: 1, name: 'Flour', category: baking);
  const peas = Item(id: 2, name: 'Peas', category: frozen);
  const salt = Item(id: 3, name: 'Salt');

  test('a failed item does not stop the others', () async {
    final requested = <int?>[];
    final result = await moveItemsToCategory(
      const [flour, peas, salt],
      frozen,
      update: (item, category) async {
        requested.add(item.id);

        return item.id != flour.id;
      },
    );

    // Peas are frozen already
    expect(requested, [1, 3]);
    expect(result.moved, [salt]);
    expect(result.failed, [flour]);
  });

  test('items can be moved to uncategorized', () async {
    final result = await moveItemsToCategory(
      const [flour, salt],
      null,
      update: (item, category) async => category == null,
    );

    expect(result.moved, [flour]);
    expect(result.failed, isEmpty);
  });

  test('items of unknown categories are grouped as uncategorized', () {
    final groups = groupItemsByCategory(const [flour, peas, salt], [baking]);

    expect(groups.map((e) => e.$1), [baking, null]);
    expect(groups.last.$2, [peas, salt]);
  });
}
