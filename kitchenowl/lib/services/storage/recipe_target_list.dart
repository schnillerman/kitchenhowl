import 'package:kitchenowl/services/storage/storage.dart';

/// The shopping list the recipe view adds ingredients to, remembered per
/// household on the device. Falls back to the default list of the household
/// when nothing is remembered or the remembered list no longer exists.
class RecipeTargetList {
  static String _key(int householdId) =>
      'recipeTargetShoppingList_$householdId';

  static Future<int?> load(int householdId) =>
      PreferenceStorage.getInstance().readInt(key: _key(householdId));

  static Future<void> save(int householdId, int shoppingListId) =>
      PreferenceStorage.getInstance()
          .writeInt(key: _key(householdId), value: shoppingListId);
}
