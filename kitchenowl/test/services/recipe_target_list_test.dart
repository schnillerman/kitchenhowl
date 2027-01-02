import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/services/storage/recipe_target_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('remembers the target list per household on the device', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await RecipeTargetList.load(1), isNull);

    await RecipeTargetList.save(1, 5);
    await RecipeTargetList.save(2, 7);
    expect(await RecipeTargetList.load(1), 5);
    expect(await RecipeTargetList.load(2), 7);

    await RecipeTargetList.save(1, 6);
    expect(await RecipeTargetList.load(1), 6);
    expect(await RecipeTargetList.load(2), 7);
  });
}
