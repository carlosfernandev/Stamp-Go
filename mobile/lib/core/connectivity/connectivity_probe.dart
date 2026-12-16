import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../network/dio_client.dart';

/// The three mutually exclusive communication worlds (RF-014, P03/P09/P10):
///
/// - [online]: device has a network interface AND the backend health
///   probe answers 200 within the finite probe timeout (≤ 4 s, RNF06).
/// - [offlineNoNetwork]: the phone has no network interface at all
///   (airplane mode, P03) — local data stays fully navigable.
/// - [remoteUnavailable]: there IS network, but the server is down,
///   times out or answers 5xx (P09) — never labelled "sin conexión".
enum StampGoConnectivity { online, offlineNoNetwork, remoteUnavailable }

extension StampGoConnectivityText on StampGoConnectivity {
  /// Banner copy in Spanish; the three worlds always read differently
  /// (icon + text, never colour alone).
  String get bannerText => switch (this) {
        StampGoConnectivity.online => 'En línea',
        StampGoConnectivity.offlineNoNetwork => 'Sin conexión — Modo local',
        StampGoConnectivity.remoteUnavailable => 'Servidor no disponible',
      };
}

/// True when the device currently has any network interface.
typedef NetworkInterfaceProbe = Future<bool> Function();

/// True when the backend health probe answers 200.
typedef HealthProbe = Future<bool> Function();

/// Emits true/false as the device network interface appears/disappears.
typedef NetworkChangedStream = Stream<bool> Function();

/// Dual connectivity probe (`ConnectivityProbe`, STG-10): OS interface
/// state from `connectivity_plus` plus a bounded `GET /api/v1/health`
/// against the real backend. All three seams are injectable for tests;
/// production defaults wire the plugin and the 4 s probe Dio client.
class ConnectivityProbe {
  ConnectivityProbe({
    this.config,
    this.probeClient,
    NetworkInterfaceProbe? hasNetworkInterface,
    this.healthProbe,
    NetworkChangedStream? onNetworkChanged,
  })  : _hasNetworkInterface = hasNetworkInterface ?? _pluginHasNetwork,
        _onNetworkChanged = onNetworkChanged ?? _pluginOnNetworkChanged;

  final AppConfig? config;
  final Dio? probeClient;

  /// Injected health probe; null means the default `GET /api/v1/health`
  /// through the finite probe client.
  final HealthProbe? healthProbe;
  final NetworkInterfaceProbe _hasNetworkInterface;
  final NetworkChangedStream _onNetworkChanged;

  static Future<bool> _pluginHasNetwork() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  static Stream<bool> _pluginOnNetworkChanged() {
    return Connectivity()
        .onConnectivityChanged
        .map((results) => results.any((r) => r != ConnectivityResult.none));
  }

  /// Backend liveness through the finite probe client (4 s connect /
  /// 4 s receive). Any failure — timeout, 5xx, invalid config — means
  /// the remote is unavailable, never an exception to the UI.
  Future<bool> _defaultHealthProbe() async {
    final appConfig = config;
    if (appConfig == null || !appConfig.isValid) return false;
    final dio = probeClient ?? DioClientFactory.createProbeClient(appConfig);
    try {
      final response = await dio.get<dynamic>(
        '/api/v1/health',
        options: Options(validateStatus: (_) => true),
      );
      return response.statusCode == 200;
    } on DioException {
      return false;
    }
  }

  Future<bool> _isHealthy() async {
    try {
      return await (healthProbe ?? _defaultHealthProbe)();
    } catch (_) {
      return false;
    }
  }

  StampGoConnectivity _resolve(bool hasNetwork, bool healthy) {
    if (!hasNetwork) return StampGoConnectivity.offlineNoNetwork;
    return healthy
        ? StampGoConnectivity.online
        : StampGoConnectivity.remoteUnavailable;
  }

  /// One-shot classification of the current world.
  Future<StampGoConnectivity> check() async {
    final hasNetwork = await _hasNetworkInterface();
    if (!hasNetwork) return StampGoConnectivity.offlineNoNetwork;
    return _resolve(true, await _isHealthy());
  }

  /// Reactive classification: emits the current world immediately, then a
  /// new value whenever the network interface or the server liveness
  /// changes (P10 recovery without restarting the app). Consecutive
  /// duplicates are suppressed; the UI never blocks on a probe.
  Stream<StampGoConnectivity> watch() async* {
    var current = await check();
    yield current;
    await for (final hasNetwork in _onNetworkChanged()) {
      final next =
          _resolve(hasNetwork, hasNetwork ? await _isHealthy() : false);
      if (next != current) {
        current = next;
        yield next;
      }
    }
  }
}
