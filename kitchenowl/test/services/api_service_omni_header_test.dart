import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // the test binding answers every request with 400 otherwise
  HttpOverrides.global = null;

  test("Asks for the shopping lists as an app that knows the Omni list",
      () async {
    SharedPreferences.setMockInitialValues({});
    // no timers for reconnecting
    ApiService.setInForeground(false);
    String? accept;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await utf8.decodeStream(request);
      if (request.uri.path.endsWith('/shoppinglist')) {
        accept = request.headers.value(HttpHeaders.acceptHeader);
        request.response.write('[]');
      } else {
        request.response.write(
          jsonEncode({'msg': 'OK', 'version': 9999, 'min_frontend_version': 0}),
        );
      }
      await request.response.close();
    });
    addTearDown(() async {
      ApiService.getInstance().dispose();
      await server.close(force: true);
    });

    await ApiService.connectTo('http://127.0.0.1:${server.port}');
    await ApiService.getInstance().getShoppingLists(const Household(id: 1));

    expect(accept, contains(ApiService.omniMediaType));
  });
}
