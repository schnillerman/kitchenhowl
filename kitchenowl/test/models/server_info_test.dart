import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';

void main() {
  const health = <String, dynamic>{
    "version": 1,
    "min_frontend_version": 1,
  };

  group('ConnectedServerInfoState', () {
    test('disables features the server does not report', () {
      final state = ConnectedServerInfoState.fromJson(health);
      expect(state.shoppinglistOrdering, isFalse);
      expect(state.shoppinglistDefault, isFalse);
      expect(state.shoppinglistCategoryOrdering, isFalse);
      expect(state.shoppinglistCategoryVisibility, isFalse);
      expect(state.shoppinglistShowInAll, isFalse);
      expect(state.shoppinglistOmni, isFalse);
    });

    test('enables features the server reports', () {
      final state = ConnectedServerInfoState.fromJson(const {
        ...health,
        "shoppinglist_ordering": true,
        "shoppinglist_default": true,
        "shoppinglist_category_ordering": true,
        "shoppinglist_category_visibility": true,
        "shoppinglist_show_in_all": true,
        "shoppinglist_omni": true,
      });
      expect(state.shoppinglistOrdering, isTrue);
      expect(state.shoppinglistDefault, isTrue);
      expect(state.shoppinglistCategoryOrdering, isTrue);
      expect(state.shoppinglistCategoryVisibility, isTrue);
      expect(state.shoppinglistShowInAll, isTrue);
      expect(state.shoppinglistOmni, isTrue);
    });

    test('reads the release of the server build', () {
      expect(ConnectedServerInfoState.fromJson(health).release, isNull);
      final state = ConnectedServerInfoState.fromJson(const {
        ...health,
        "release": "v0.9.1+howl.1.2",
      });
      expect(state.release, 'v0.9.1+howl.1.2');
    });
  });
}
