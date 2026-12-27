import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';

void main() {
  const health = <String, dynamic>{
    "version": 1,
    "min_frontend_version": 1,
  };

  test('older servers do not report the category order per list', () {
    final state = ConnectedServerInfoState.fromJson(health);
    expect(state.shoppinglistCategoryOrdering, isFalse);
  });

  test('servers report the category order per list', () {
    final state = ConnectedServerInfoState.fromJson({
      ...health,
      "shoppinglist_category_ordering": true,
    });
    expect(state.shoppinglistCategoryOrdering, isTrue);
  });
}
