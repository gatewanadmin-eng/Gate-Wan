// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum ConnectivityState { checking, online, offline }

abstract interface class ConnectivityProbe {
  Future<bool> check(List<Uri> endpoints);
}

/// Real online check: an HTTP response from any configured endpoint counts as
/// online. Domestic (Iranian) endpoints are accepted too.
class HttpConnectivityProbe implements ConnectivityProbe {
  HttpConnectivityProbe({this.timeout = const Duration(seconds: 5)});

  final Duration timeout;

  @override
  Future<bool> check(List<Uri> endpoints) async {
    if (endpoints.isEmpty) return false;
    for (final endpoint in endpoints) {
      if (await _probeOne(endpoint)) return true;
    }
    return false;
  }

  Future<bool> _probeOne(Uri endpoint) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.headUrl(endpoint).timeout(timeout);
      request.followRedirects = true;
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final response = await request.close().timeout(timeout);
      await response.drain<void>().timeout(timeout);
      // Any HTTP response means DNS, TCP and HTTP reached a server.
      return response.statusCode > 0;
    } catch (_) {
      try {
        final request = await client.getUrl(endpoint).timeout(timeout);
        final response = await request.close().timeout(timeout);
        await response.drain<void>().timeout(timeout);
        return response.statusCode > 0;
      } catch (_) {
        return false;
      }
    } finally {
      client.close(force: true);
    }
  }
}

/// Default probe endpoints. Domestic endpoints make national internet valid.
const List<String> defaultProbeEndpointStrings = [
  'https://www.aparat.com/',
  'https://www.digikala.com/',
  'https://www.github.com/',
  'https://cp.cloudflare.com/generate_204',
];

List<Uri> parseProbeEndpoints(String? stored) {
  if (stored == null || stored.trim().isEmpty) {
    return defaultProbeEndpointStrings.map(Uri.parse).toList();
  }
  try {
    final decoded = jsonDecode(stored);
    if (decoded is List) {
      final list = <Uri>[];
      for (final item in decoded) {
        final uri = Uri.tryParse(item.toString());
        if (uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.isNotEmpty) {
          list.add(uri);
        }
      }
      if (list.isNotEmpty) return list;
    }
  } catch (_) {}
  return defaultProbeEndpointStrings.map(Uri.parse).toList();
}

abstract interface class InternetPanelOpener {
  /// Returns true when the platform internet settings panel was opened.
  Future<bool> open();
}

/// Android implementation backed by MainActivity (`gatewan/device`).
class PlatformInternetPanelOpener implements InternetPanelOpener {
  const PlatformInternetPanelOpener({
    this.channel = const MethodChannel('gatewan/device'),
  });

  final MethodChannel channel;

  @override
  Future<bool> open() async {
    if (!Platform.isAndroid) return false;
    try {
      final opened = await channel.invokeMethod<bool>('openInternetPanel');
      return opened == true;
    } catch (_) {
      return false;
    }
  }
}

/// Keeps checking real connectivity for the whole app lifetime.
class ConnectivityController extends ChangeNotifier {
  ConnectivityController({
    required ConnectivityProbe probe,
    required InternetPanelOpener panelOpener,
    List<Uri>? endpoints,
    this.onlineInterval = const Duration(seconds: 20),
    this.offlineInterval = const Duration(seconds: 3),
  }) : _probe = probe,
       _panelOpener = panelOpener,
       _endpoints = endpoints ?? defaultProbeEndpointStrings.map(Uri.parse).toList();

  final ConnectivityProbe _probe;
  final InternetPanelOpener _panelOpener;
  final Duration onlineInterval;
  final Duration offlineInterval;
  List<Uri> _endpoints;
  Timer? _timer;
  bool _checking = false;
  bool _disposed = false;
  ConnectivityState _state = ConnectivityState.checking;
  bool _showManualHelp = false;
  bool _openingPanel = false;

  ConnectivityState get state => _state;
  bool get isOnline => _state == ConnectivityState.online;
  bool get isOffline => _state == ConnectivityState.offline;
  bool get showManualHelp => _showManualHelp;
  bool get openingPanel => _openingPanel;
  List<Uri> get endpoints => List.unmodifiable(_endpoints);

  void setEndpoints(List<Uri> endpoints) {
    if (endpoints.isEmpty) return;
    _endpoints = List.of(endpoints);
    _showManualHelp = false;
    unawaited(checkNow());
  }

  void start() {
    _timer?.cancel();
    unawaited(checkNow());
  }

  Future<void> checkNow() async {
    if (_checking || _disposed) return;
    _checking = true;
    var online = false;
    try {
      online = await _probe.check(_endpoints);
    } catch (_) {
      online = false;
    }
    _checking = false;
    if (_disposed) return;
    final next = online
        ? ConnectivityState.online
        : ConnectivityState.offline;
    if (next != _state) {
      _state = next;
      if (online) _showManualHelp = false;
      notifyListeners();
    }
    _timer?.cancel();
    _timer = Timer(online ? onlineInterval : offlineInterval, () {
      unawaited(checkNow());
    });
  }

  /// Called by the "اتصال" button. On Android it opens the internet panel. If
  /// that is not possible, the exact manual-connect message is shown.
  Future<void> connect() async {
    if (_openingPanel) return;
    _openingPanel = true;
    _showManualHelp = false;
    notifyListeners();
    var opened = false;
    try {
      opened = await _panelOpener.open();
    } catch (_) {
      opened = false;
    }
    _openingPanel = false;
    if (!opened) {
      _showManualHelp = true;
    }
    notifyListeners();
    // Keep checking until a real connection succeeds.
    if (_timer == null || !_timer!.isActive) {
      await checkNow();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 500), () {
        unawaited(checkNow());
      });
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
