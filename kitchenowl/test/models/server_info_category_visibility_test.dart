import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';

void main() {
  const health = <String, dynamic>{
    "version": 1,
    "min_frontend_version": 1,
  };

  test('older servers do not report hidden categories per list', () {
    final state = ConnectedServerInfoState.fromJson(health);
    expect(state.shoppinglistCategoryVisibility, isFalse);
  });

  test('servers report hidden categories per list', () {
    final state = ConnectedServerInfoState.fromJson({
      ...health,
      "shoppinglist_category_visibility": true,
    });
    expect(state.shoppinglistCategoryVisibility, isTrue);
  });
}
