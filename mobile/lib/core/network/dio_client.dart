import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Finite network timeouts mandated by SAD-02 and RNF06.
class NetworkTimeouts {
  const NetworkTimeouts._();

  static const Duration probeConnect = Duration(seconds: 4);
  static const Duration probeReceive = Duration(seconds: 4);

  static const Duration transactionConnect = Duration(seconds: 4);
  static const Duration transactionReceive = Duration(seconds: 8);
  static const Duration transactionSend = Duration(seconds: 8);
}

/// Factory for `remote-api` HTTP clients with bounded timeouts.
class DioClientFactory {
  const DioClientFactory._();

  static Dio createProbeClient(AppConfig config) {
    return Dio(
      BaseOptions(
        baseUrl: config.apiBaseUri?.toString() ?? '',
        connectTimeout: NetworkTimeouts.probeConnect,
        receiveTimeout: NetworkTimeouts.probeReceive,
        headers: const {'Accept': 'application/json'},
      ),
    );
  }

  static Dio createTransactionClient(AppConfig config) {
    return Dio(
      BaseOptions(
        baseUrl: config.apiBaseUri?.toString() ?? '',
        connectTimeout: NetworkTimeouts.transactionConnect,
        receiveTimeout: NetworkTimeouts.transactionReceive,
        sendTimeout: NetworkTimeouts.transactionSend,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
  }
}
