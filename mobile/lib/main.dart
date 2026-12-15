import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/stampgo_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  runApp(StampGoApp(config: config));
}

/// Root widget for StampGo mobile app.
class StampGoApp extends StatelessWidget {
  StampGoApp({
    super.key,
    required this.config,
    this.initialAuthenticated = false,
  }) : _router = buildAppRouter(
          config: config,
          initialAuthenticated: initialAuthenticated,
        );

  final AppConfig config;
  final bool initialAuthenticated;
  final RouterConfig<Object> _router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StampGo',
      debugShowCheckedModeBanner: false,
      theme: buildStampGoTheme(),
      routerConfig: _router,
    );
  }
}
