import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/services/api/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // the test binding answers every request with 400 otherwise
  HttpOverrides.global = null;

  late HttpServer server;
  late bool online;
  late List<DateTime> healthChecks;

  Future<void> waitFor(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) fail("condition not met in time");
      await Future.delayed(const Duration(milliseconds: 10));
    }
  }

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await utf8.decodeStream(request);
      if (request.uri.path.contains('/health/')) {
        healthChecks.add(DateTime.now());
      }
      if (online) {
        request.response.write(
          jsonEncode({'msg': 'OK', 'version': 9999, 'min_frontend_version': 0}),
        );
      } else {
        request.response.statusCode = 503;
      }
      await request.response.close();
    });
  });

  tearDownAll(() => server.close(force: true));

  setUp(() async {
    online = false;
    healthChecks = [];
    ApiService.reconnectDelayMin = const Duration(milliseconds: 100);
    ApiService.reconnectDelayMax = const Duration(seconds: 1);
    ApiService.setInForeground(true);
    await ApiService.connectTo('http://127.0.0.1:${server.port}');
    expect(ApiService.getInstance().isConnected(), false);
  });

  tearDown(() => ApiService.setInForeground(false));

  test("Goes online by itself when the server can be reached again", () async {
    expect(ApiService.getInstance().isReconnectScheduled, true);
    online = true;
    await waitFor(() => ApiService.getInstance().isConnected());
    expect(ApiService.getInstance().isReconnectScheduled, false);
  });

  test("Waits longer after every failed try", () async {
    await waitFor(() => healthChecks.length >= 4);
    final first = healthChecks[2].difference(healthChecks[1]);
    final second = healthChecks[3].difference(healthChecks[2]);
    expect(second > first, true, reason: "$first, then $second");
    expect(ApiService.getInstance().isConnected(), false);
  });

  test("Does not try in the background", () async {
    ApiService.setInForeground(false);
    expect(ApiService.getInstance().isReconnectScheduled, false);
    online = true;
    final checks = healthChecks.length;
    await Future.delayed(const Duration(milliseconds: 400));
    expect(healthChecks.length, checks);
    expect(ApiService.getInstance().isConnected(), false);

    // back in the foreground it tries again at once
    ApiService.setInForeground(true);
    expect(ApiService.getInstance().isReconnectScheduled, true);
    await waitFor(() => ApiService.getInstance().isConnected());
  });
}
