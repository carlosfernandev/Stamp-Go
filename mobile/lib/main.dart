import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/stampgo_theme.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  // Cold start (RF-004/P04): a valid stored session enters straight into
  // S02 without any network call; no/expired session lands on S01.
  // Any storage failure degrades to S01, never a crash or blank screen.
  var initialAuthenticated = false;
  try {
    initialAuthenticated =
        await AuthRepositoryImpl.create(config).restoreSession() != null;
  } catch (_) {
    initialAuthenticated = false;
  }
  runApp(
    StampGoApp(config: config, initialAuthenticated: initialAuthenticated),
  );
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
      builder: (context, child) {
        if (!kIsWeb || child == null) return child ?? const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 520) return child;
            return ColoredBox(
              color: const Color(0xFF2F0C24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 32,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
