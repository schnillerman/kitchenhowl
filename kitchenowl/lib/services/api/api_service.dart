import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:kitchenowl/config.dart';
import 'package:kitchenowl/helpers/named_bytearray.dart';
import 'package:kitchenowl/models/household.dart';
import 'package:kitchenowl/models/token.dart';
import 'package:kitchenowl/services/storage/storage.dart';
import 'package:socket_io_client/socket_io_client.dart';

// Export extensions
export 'user.dart';
export 'item.dart';
export 'shoppinglist.dart';
export 'recipe.dart';
export 'planner.dart';
export 'import_export.dart';
export 'expense.dart';
export 'tag.dart';
export 'upload.dart';
export 'category.dart';
export 'household.dart';

enum Connection {
  disconnected,
  unsupportedBackend,
  unsupportedFrontend,
  connected,
  authenticated,
  undefined,
}

class ApiService {
  // ignore: constant_identifier_names
  static const Duration _TIMEOUT = Duration(seconds: 5);

  // ignore: constant_identifier_names
  static const Duration _TIMEOUT_HEALTH = Duration(seconds: 4);

  // The server can take longer to issue new tokens than to answer ordinary
  // requests; a timeout here signs the app out until the next refresh.
  // ignore: constant_identifier_names
  static const Duration _TIMEOUT_REFRESH = Duration(seconds: 30);

  // ignore: constant_identifier_names
  static const Duration _TIMEOUT_FILE_UPLOAD = Duration(seconds: 10);

  // ignore: constant_identifier_names
  static const Duration _TIMEOUT_ONBOARDING = Duration(minutes: 10);

  // ignore: constant_identifier_names
  static const String _API_PATH = "/api";

  /// Tells the server that this app knows the Omni list, so that it also
  /// sends a hidden one (needed for its switch). A media type in `Accept` is
  /// ignored by other servers and needs no CORS permission of its own.
  static const String omniMediaType = 'application/vnd.kitchenowl.omni';

  String householdPath(Household household) => "/household/${household.id}";

  static ApiService? _instance;
  late final http.Client _client;
  late final Socket socket;
  final String baseUrl;
  String? _refreshToken;
  Map<String, String> headers = {'Accept': '*/*, $omniMediaType'};
  Future<void>? _refreshThread;

  static Future<void> Function(String)? _handleTokenRotation;
  static Future<String?> Function(String?)? _handleTokenBeforeReauth;

  static final ValueNotifier<Connection> _connectionNotifier =
      ValueNotifier<Connection>(Connection.undefined);

  static final ValueNotifier<Map<String, dynamic>?> _serverInfoNotifier =
      ValueNotifier<Map<String, dynamic>?>(null);

  // The last health answer of the current server, kept on this device
  static final ValueNotifier<Map<String, dynamic>?> _storedServerInfoNotifier =
      ValueNotifier<Map<String, dynamic>?>(null);

  /// First wait before the app tries again to reach the server after it
  /// went offline; the wait doubles with every failed try.
  @visibleForTesting
  static Duration reconnectDelayMin = const Duration(seconds: 2);

  /// Longest wait between two tries to reach the server again.
  @visibleForTesting
  static Duration reconnectDelayMax = const Duration(minutes: 1);

  // Only the visible app tries to reconnect on its own: no timers in the
  // background or in headless background tasks, to save battery.
  static bool _inForeground = false;

  Timer? _reconnectTimer;
  Duration? _reconnectDelay;

  ApiService._internal(String baseUrl)
      : baseUrl = baseUrl.isNotEmpty ? baseUrl + _API_PATH : "" {
    _connectionNotifier.value = Connection.undefined;
    if (!kIsWeb) {
      Config.packageInfo?.then((info) => headers["User-Agent"] =
          "KitchenOwl-${Platform.operatingSystem}/${Config.packageInfoSync?.version}");
      _client = IOClient(HttpClient()
        ..userAgent =
            "KitchenOwl-${Platform.operatingSystem}/${Config.packageInfoSync?.version}");
    } else {
      _client = http.Client();
    }
    socket = io(
      baseUrl,
      OptionBuilder()
          .setTransports([
            kIsWeb ? 'polling' : 'websocket',
          ]) // for Flutter or Dart VM
          .disableAutoConnect() // disable auto-connection
          .setExtraHeaders(headers)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(6000)
          .build(),
    );
    socket.onConnectError((data) {
      if (connectionStatus != Connection.disconnected) {
        socket.disconnect();
      }
    });
    socket.onReconnect((data) {
      if (connectionStatus == Connection.disconnected) refresh();
    });
    socket.onDisconnect((data) {
      if (connectionStatus != Connection.disconnected) refresh();
    });
    _loadStoredServerInfo();
  }

  String get _serverInfoKey => "serverInfo:$baseUrl";

  Future<void> _loadStoredServerInfo() async {
    if (baseUrl.isEmpty) return;
    try {
      final stored =
          await PreferenceStorage.getInstance().read(key: _serverInfoKey);
      // not if the server was switched meanwhile or has answered already
      if (stored == null ||
          _instance != this ||
          _storedServerInfoNotifier.value != null) {
        return;
      }
      _storedServerInfoNotifier.value =
          jsonDecode(stored) as Map<String, dynamic>;
    } catch (ex) {
      debugPrint("Stored server info: ${ex.toString()}");
    }
  }

  Future<void> _storeServerInfo(Map<String, dynamic> info) async {
    _storedServerInfoNotifier.value = info;
    try {
      await PreferenceStorage.getInstance()
          .write(key: _serverInfoKey, value: jsonEncode(info));
    } catch (ex) {
      debugPrint("Store server info: ${ex.toString()}");
    }
  }

  static ApiService getInstance() {
    _instance ??= ApiService._internal('');

    return _instance!;
  }

  Connection get connectionStatus => _connectionNotifier.value;

  Map<String, dynamic>? get serverInfoMap => _serverInfoNotifier.value;

  /// The last health answer of the current server, also while it cannot be
  /// reached
  Map<String, dynamic>? get storedServerInfoMap =>
      _storedServerInfoNotifier.value;

  /// Pretends to be connected to a server that answered [info] as its health
  @visibleForTesting
  static void setServerInfoForTesting(Map<String, dynamic>? info) =>
      _serverInfoNotifier.value = info;

  /// Pretends that [info] is stored as the last health answer of the server
  @visibleForTesting
  static void setStoredServerInfoForTesting(Map<String, dynamic>? info) =>
      _storedServerInfoNotifier.value = info;

  set refreshToken(String newRefreshToken) => _refreshToken = newRefreshToken;

  bool isConnected() => _connectionNotifier.value != Connection.disconnected;

  bool isAuthenticated() =>
      _connectionNotifier.value == Connection.authenticated;

  void dispose() {
    _cancelReconnect();
    _instance = null;
    _connectionNotifier.value = Connection.undefined;
    // nothing of this server is carried over to the next one
    _storedServerInfoNotifier.value = null;
    _serverInfoNotifier.value = null;
    _client.close();
    socket.clearListeners();
    socket.dispose();
  }

  void addListener(void Function() f) {
    _connectionNotifier.addListener(f);
  }

  void removeListener(void Function() f) {
    _connectionNotifier.removeListener(f);
  }

  void addInfoListener(void Function() f) {
    _serverInfoNotifier.addListener(f);
    _storedServerInfoNotifier.addListener(f);
  }

  void removeInfoListener(void Function() f) {
    _serverInfoNotifier.removeListener(f);
    _storedServerInfoNotifier.removeListener(f);
  }

  static void setTokenRotationHandler(Future<void> Function(String) handler) {
    _handleTokenRotation = handler;
  }

  static void setTokenBeforeReauthHandler(
    Future<String?> Function(String?) handler,
  ) {
    _handleTokenBeforeReauth = handler;
  }

  static Future<void> connectTo(String url, {String? refreshToken}) async {
    url = url.endsWith("/") ? url.substring(0, url.length - 1) : url;
    getInstance().dispose();
    _instance = ApiService._internal(url);
    _instance!.refreshToken = refreshToken ?? '';
    await _instance!.refresh();
  }

  Future<void> refresh() {
    _refreshThread ??= _refresh();

    return _refreshThread!;
  }

  Future<void> _refresh() async {
    Connection status = Connection.disconnected;
    if (baseUrl.isNotEmpty) {
      final healthy = await getInstance().healthy();
      _serverInfoNotifier.value = healthy.body;
      // not the answer of a server that was switched away from meanwhile
      if (healthy.success && _instance == this) {
        _storeServerInfo(healthy.body!);
      }
      if (healthy.success) {
        if (healthy.body != null &&
            healthy.body!['min_frontend_version'] <=
                (int.tryParse((await Config.packageInfo)?.buildNumber ?? '0') ??
                    0) &&
            (healthy.body!['version'] ?? 0) >= Config.MIN_BACKEND_VERSION) {
          status = switch (await getInstance().refreshAuth()) {
            null => Connection.disconnected,
            true => Connection.authenticated,
            false => Connection.connected,
          };
        } else {
          status = healthy.body == null ||
                  (healthy.body!['version'] ?? 0) < Config.MIN_BACKEND_VERSION
              ? Connection.unsupportedBackend
              : Connection.unsupportedFrontend;
        }
      }
    }

    getInstance()._setConnectionState(status);
    _refreshThread = null;
  }

  Future<http.Response> get(
    String url, {
    Map<String, String>? queryParameters,
    bool refreshOnException = true,
    Duration? timeout,
  }) =>
      _handleRequest(
        () => _client.get(
            Uri.parse(baseUrl + url).replace(queryParameters: queryParameters),
            headers: headers),
        refreshOnException: refreshOnException,
        timeout: timeout,
      );

  Future<http.Response> post(
    String url,
    dynamic body, {
    Encoding? encoding,
    Duration? timeout,
  }) =>
      _handleRequest(
        timeout: timeout,
        () => _client.post(
          Uri.parse(baseUrl + url),
          body: body,
          headers: headers,
          encoding: encoding,
        ),
      );

  Future<http.StreamedResponse> postStream(
    String url,
    dynamic body, {
    Map<String, String>? extraHeaders,
    Encoding? encoding,
    Duration? timeout,
  }) =>
      _handleStreamRequest(
        timeout: timeout,
        () {
          final request = http.Request('POST', Uri.parse(baseUrl + url));
          request.headers.addAll(headers);
          if (extraHeaders != null) request.headers.addAll(extraHeaders);
          if (encoding != null) request.encoding = encoding;
          if (body != null) request.body = body;

          return _client.send(request);
        },
      );

  Future<http.Response> postBytes(String url, NamedByteArray array) =>
      _handleRequest(
        timeout: _TIMEOUT_FILE_UPLOAD,
        () async {
          final request =
              http.MultipartRequest('POST', Uri.parse(baseUrl + url));
          request.headers.addAll(headers);
          request.files.add(http.MultipartFile(
            'file',
            Stream.fromIterable([array.bytes]),
            array.bytes.lengthInBytes,
            filename: array.filename,
          ));

          return http.Response.fromStream(await _client.send(request));
        },
      );

  Future<http.Response> put(
    String url,
    dynamic body, {
    Encoding? encoding,
    Duration? timeout,
  }) =>
      _handleRequest(
        timeout: timeout,
        () => _client.put(
          Uri.parse(baseUrl + url),
          body: body,
          headers: headers,
          encoding: encoding,
        ),
      );

  Future<http.Response> delete(
    String url, {
    dynamic body,
    Encoding? encoding,
    Duration? timeout,
  }) =>
      _handleRequest(timeout: timeout, () async {
        final request = http.Request(
          'DELETE',
          Uri.parse(baseUrl + url),
        );
        request.headers.addAll(headers);
        if (encoding != null) request.encoding = encoding;
        if (body != null) request.body = body;

        return http.Response.fromStream(await _client.send(request));
      });

  Future<http.Response> _handleRequest(
    Future<http.Response> Function() request, {
    bool refreshOnException = true,
    Duration? timeout,
  }) async {
    try {
      http.Response response = await request().timeout(timeout ?? _TIMEOUT);

      if ((!isConnected() && refreshOnException) ||
          response.statusCode == 401) {
        await refresh();
        if (response.statusCode == 401 && isAuthenticated()) {
          response = await request();
        }
      }

      return response;
    } catch (e) {
      debugPrint(e.toString());
      if (refreshOnException) await refresh();
    }

    return http.Response('', 500);
  }

  Future<http.StreamedResponse> _handleStreamRequest(
    Future<http.StreamedResponse> Function() request, {
    bool refreshOnException = true,
    Duration? timeout,
  }) async {
    try {
      http.StreamedResponse response =
          await request().timeout(timeout ?? _TIMEOUT);

      if ((!isConnected() && refreshOnException) ||
          response.statusCode == 401) {
        await refresh();
        if (response.statusCode == 401 && isAuthenticated()) {
          response = await request().timeout(timeout ?? _TIMEOUT);
        }
      }

      return response;
    } catch (e) {
      debugPrint(e.toString());
      if (refreshOnException) await refresh();
    }

    return http.StreamedResponse(const Stream.empty(), 500);
  }

  void _setConnectionState(Connection newState) {
    if (newState == Connection.authenticated && socket.disconnected) {
      socket.io.options?['extraHeaders'] = headers;
      socket.connect();
    } else if (newState != Connection.authenticated && !socket.disconnected) {
      socket.disconnect();
    }
    if (newState == Connection.disconnected) {
      _scheduleReconnect();
    } else {
      _cancelReconnect();
    }
    _connectionNotifier.value = newState;
  }

  /// Tells the service whether the app is visible. While it is visible and
  /// the server cannot be reached, the service tries again with a growing
  /// wait; in the background it stops trying.
  static void setInForeground(bool inForeground) {
    _inForeground = inForeground;
    final instance = _instance;
    if (instance == null) return;
    if (!inForeground) return instance._cancelReconnect();

    // Start again with the shortest wait. A refresh that is already running
    // schedules the next try itself when it fails.
    instance._cancelReconnect();
    if (instance.connectionStatus == Connection.disconnected &&
        instance._refreshThread == null) {
      instance._scheduleReconnect();
    }
  }

  /// Whether a try to reach the server again is scheduled.
  @visibleForTesting
  bool get isReconnectScheduled => _reconnectTimer?.isActive ?? false;

  // A disconnected socket does not reconnect by itself, and nothing else
  // checks the server until the next request, so the app would stay offline
  // until the user opens another page.
  void _scheduleReconnect() {
    if (!_inForeground || baseUrl.isEmpty || isReconnectScheduled) return;
    final delay = _reconnectDelay ?? reconnectDelayMin;
    final doubled = delay * 2;
    _reconnectDelay = doubled > reconnectDelayMax ? reconnectDelayMax : doubled;
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      if (_instance == this && connectionStatus == Connection.disconnected) {
        refresh();
      }
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectDelay = null;
  }

  Future<({bool success, Map<String, dynamic>? body})> healthy() async {
    try {
      final res = await get(
        '/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V',
        refreshOnException: false,
        timeout: _TIMEOUT_HEALTH,
      );
      if (res.statusCode == 200) {
        return (
          success: jsonDecode(res.body)['msg'] == 'OK',
          body: jsonDecode(res.body) as Map<String, dynamic>?,
        );
      } else {
        debugPrint("Health check: Response code ${res.statusCode}");
      }
    } catch (ex) {
      debugPrint("Health check: ${ex.toString()}");
    }

    return const (success: false, body: null);
  }

  Future<bool?> refreshAuth() async {
    if (_handleTokenBeforeReauth != null) {
      _refreshToken = await _handleTokenBeforeReauth!(_refreshToken);
    }
    if (_refreshToken == null || _refreshToken!.isEmpty) return false;
    final _headers = Map<String, String>.from(headers);
    _headers['Authorization'] = 'Bearer $_refreshToken';
    try {
      final res = await _client
          .get(
            Uri.parse('$baseUrl/auth/refresh'),
            headers: _headers,
          )
          .timeout(_TIMEOUT_REFRESH);

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        headers['Authorization'] = 'Bearer ${body['access_token']}';
        _refreshToken = body['refresh_token'];
        if (_handleTokenRotation != null) {
          await _handleTokenRotation!(_refreshToken!);
        }

        return true;
      } else if (res.statusCode == 401 || res.statusCode == 403) {
        return false;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> login(String username, String password) async {
    final res = await post(
      '/auth',
      jsonEncode({
        'username': username,
        'password': password,
        if (await Config.deviceName != null) 'device': await Config.deviceName,
      }),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      headers['Authorization'] = 'Bearer ${body['access_token']}';
      _refreshToken = body['refresh_token'];
      _setConnectionState(Connection.authenticated);

      return _refreshToken;
    }

    return null;
  }

  Future<bool> logout([int? tokenId]) async {
    if (isAuthenticated()) {
      final res =
          await delete('/auth' + (tokenId != null ? "/${tokenId}" : ""));
      if (tokenId == null) {
        headers.remove('Authorization');
        _setConnectionState(Connection.disconnected);
        if (res.statusCode == 200) refreshToken = '';
      }

      return res.statusCode == 200;
    }

    return true;
  }

  Future<bool> isOnboarding() async {
    final res = await get('/onboarding');
    if (res.statusCode != 200) return false;
    final body = jsonDecode(res.body);

    return body['onboarding'] as bool;
  }

  Future<(String?, String?)> signup({
    required String username,
    required String name,
    required String password,
    required String email,
  }) async {
    final Map<String, dynamic> sendBody = {
      'username': username,
      'name': name,
      'password': password,
      if (email.isNotEmpty) 'email': email,
      if (await Config.deviceName != null) 'device': await Config.deviceName,
    };

    final res = await post(
      '/auth/signup',
      jsonEncode(sendBody),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      headers['Authorization'] = 'Bearer ${body['access_token']}';
      _refreshToken = body['refresh_token'];
      _setConnectionState(Connection.authenticated);

      return (_refreshToken, null);
    }

    return (null, res.body);
  }

  Future<String?> onboarding(
    String username,
    String name,
    String password,
  ) async {
    if (!(await isOnboarding())) return null;
    final Map<String, dynamic> sendBody = {
      'username': username,
      'name': name,
      'password': password,
      if (await Config.deviceName != null) 'device': await Config.deviceName,
    };

    final res = await post(
      '/onboarding',
      jsonEncode(sendBody),
      timeout: _TIMEOUT_ONBOARDING,
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      headers['Authorization'] = 'Bearer ${body['access_token']}';
      _refreshToken = body['refresh_token'];
      _setConnectionState(Connection.authenticated);

      return _refreshToken;
    }

    return null;
  }

  Future<String?> createLongLivedToken(String name) async {
    final res = await post('/auth/llt', jsonEncode({'device': name}));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);

      return body['longlived_token'];
    }

    return null;
  }

  Future<bool> deleteLongLivedToken(Token token) async {
    final res = await delete('/auth/llt/${token.id}');

    return res.statusCode == 200;
  }

  Future<Map<String, String>?> getSupportedLanguages() async {
    final res = await get(
      '/health/8M4F88S8ooi4sMbLBfkkV7ctWwgibW6V/supported-languages',
    );
    if (res.statusCode != 200) return null;

    return Map<String, String>.from((jsonDecode(res.body)));
  }

  Future<(String?, String?)> loginOIDC(
    String state,
    String code, {
    String? name,
  }) async {
    final res = await post(
      '/auth/callback',
      jsonEncode({
        'state': state,
        'code': code,
        if (name != null && name.isNotEmpty) 'name': name,
        if (await Config.deviceName != null) 'device': await Config.deviceName,
      }),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (!body.containsKey('refresh_token')) {
        // Successfully linked account
        return (null, body['msg'] as String);
      }
      headers['Authorization'] = 'Bearer ${body['access_token']}';
      _refreshToken = body['refresh_token'];
      _setConnectionState(Connection.authenticated);

      return (_refreshToken, null);
    }

    return (null, res.body);
  }

  Future<(String?, String?, String?)> getLoginOIDCUrl(
      [String? provider]) async {
    bool customScheme =
        !kIsWeb && baseUrl != "${Config.defaultServer}$_API_PATH";
    final res = await get(Uri(path: '/auth/oidc', queryParameters: {
      if (provider != null) "provider": provider,
      if (customScheme) "kitchenowl_scheme": customScheme.toString(),
    }).toString());
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);

      return (
        body["login_url"] as String?,
        body["state"] as String?,
        body["nonce"] as String?
      );
    }

    return (null, null, null);
  }

  /// Unlinks the given OIDC provider from the current user.
  /// Returns null on success, otherwise the error message from the server.
  Future<String?> unlinkOIDC(String provider) async {
    final res = await delete('/auth/oidc/$provider');
    if (res.statusCode == 200) return null;

    return res.body;
  }
}
