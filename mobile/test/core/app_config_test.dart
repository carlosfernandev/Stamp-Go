import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/network/dio_client.dart';

void main() {
  group('AppConfig', () {
    test('accepts valid https and http URLs', () {
      final httpsConfig = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
      expect(httpsConfig.isValid, isTrue);
      expect(httpsConfig.apiBaseUri?.host, 'stampgo-api.ejemplo.org');
      expect(httpsConfig.configError, isNull);

      final httpConfig = AppConfig.fromRaw('http://192.168.1.50:8000');
      expect(httpConfig.isValid, isTrue);
      expect(httpConfig.apiBaseUri?.port, 8000);
    });

    test('reports controlled error when API_BASE_URL is empty or malformed', () {
      final emptyConfig = AppConfig.fromRaw('');
      expect(emptyConfig.isValid, isFalse);
      expect(emptyConfig.configError, isNotNull);

      final malformedConfig = AppConfig.fromRaw('not-a-valid-url');
      expect(malformedConfig.isValid, isFalse);
      expect(malformedConfig.configError, isNotNull);
    });
  });

  group('DioClientFactory finite timeouts', () {
    test('enforces <=4s probe and <=8s transaction timeouts', () {
      final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
      final probe = DioClientFactory.createProbeClient(config);
      final tx = DioClientFactory.createTransactionClient(config);

      expect(probe.options.connectTimeout, const Duration(seconds: 4));
      expect(probe.options.receiveTimeout, const Duration(seconds: 4));
      expect(tx.options.connectTimeout, const Duration(seconds: 4));
      expect(tx.options.receiveTimeout, const Duration(seconds: 8));
      expect(tx.options.sendTimeout, const Duration(seconds: 8));
    });
  });
}
