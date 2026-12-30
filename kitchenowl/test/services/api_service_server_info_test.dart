import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitchenowl/cubits/server_info_cubit.dart';
import 'package:kitchenowl/services/api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server answering the health check, or not reachable
class _Server {
  final HttpServer server;
  bool online = true;
  bool omni = true;

  _Server(this.server) {
    server.listen((request) async {
      await utf8.decodeStream(request);
      if (online) {
        request.response.write(jsonEncode({
          'msg': 'OK',
          'version': 9999,
          'min_frontend_version': 0,
          if (omni) 'shoppinglist_omni': true,
        }));
      } else {
        request.response.statusCode = 503;
      }
      await request.response.close();
    });
  }

  static Future<_Server> start() async =>
      _Server(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  String get url => 'http://127.0.0.1:${server.port}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // the test binding answers every request with 400 otherwise
  HttpOverrides.global = null;

  late _Server server;
  late ServerInfoCubit cubit;

  Future<void> waitFor(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) fail("condition not met in time");
      await Future.delayed(const Duration(milliseconds: 10));
    }
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // no timers for reconnecting
    ApiService.setInForeground(false);
    server = await _Server.start();
    cubit = ServerInfoCubit();
  });

  tearDown(() async {
    await cubit.close();
    ApiService.getInstance().dispose();
    await server.server.close(force: true);
  });

  test("Keeps the capability of the stored answer while offline", () async {
    await ApiService.connectTo(server.url);
    expect(cubit.state, isA<ConnectedServerInfoState>());

    server.online = false;
    await ApiService.getInstance().refresh();

    expect(cubit.state, isA<DisconnectedServerInfoState>());
    expect(cubit.state.shoppinglistOmni, isTrue);
  });

  test("Loads the stored answer when the app starts offline", () async {
    await ApiService.connectTo(server.url);
    ApiService.getInstance().dispose();
    expect(cubit.state.shoppinglistOmni, isFalse);

    server.online = false;
    await ApiService.connectTo(server.url);

    await waitFor(() => cubit.state.shoppinglistOmni);
    expect(cubit.state, isA<DisconnectedServerInfoState>());
  });

  test("A newer answer of an old server replaces the stored one", () async {
    await ApiService.connectTo(server.url);
    server.omni = false;
    await ApiService.getInstance().refresh();
    expect(cubit.state.shoppinglistOmni, isFalse);

    server.online = false;
    await ApiService.getInstance().refresh();

    expect(cubit.state, isA<DisconnectedServerInfoState>());
    expect(cubit.state.shoppinglistOmni, isFalse);
  });

  test("Does not carry the answer over to another server", () async {
    await ApiService.connectTo(server.url);
    final other = await _Server.start();
    addTearDown(() => other.server.close(force: true));
    other.online = false;

    await ApiService.connectTo(other.url);
    // give a wrongly stored answer the time to arrive
    await Future.delayed(const Duration(milliseconds: 100));

    expect(cubit.state, isA<DisconnectedServerInfoState>());
    expect(cubit.state.shoppinglistOmni, isFalse);
  });
}
