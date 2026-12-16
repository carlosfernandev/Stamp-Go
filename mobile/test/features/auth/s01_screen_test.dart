import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stampgo/core/config/app_config.dart';
import 'package:stampgo/core/connectivity/connectivity_probe.dart';
import 'package:stampgo/core/theme/stampgo_theme.dart';
import 'package:stampgo/features/auth/domain/auth_failure.dart';
import 'package:stampgo/features/auth/domain/auth_repository.dart';
import 'package:stampgo/features/auth/domain/auth_session.dart';
import 'package:stampgo/features/auth/presentation/s01_auth_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  AuthFailure? failure;
  AuthSession? sessionToReturn;
  int pending = 0;
  int logoutCalls = 0;
  String? lastEmail;

  AuthSession get _sessionValue =>
      sessionToReturn ??
      AuthSession(
        userId: 'usr-1',
        fullName: 'Ana Uno',
        email: 'ana@example.org',
        accessToken: 'jwt-token',
        expiresAtUtc: DateTime.utc(2027),
      );

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    if (failure != null) throw failure!;
    return _sessionValue;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    if (failure != null) throw failure!;
    return _sessionValue;
  }

  @override
  Future<AuthSession?> restoreSession({DateTime? nowUtc}) async => null;

  @override
  Future<int> pendingSyncCount() async => pending;

  @override
  Future<int> logout() async {
    logoutCalls++;
    return pending;
  }
}

Widget _app(_FakeAuthRepository repository) {
  final config = AppConfig.fromRaw('https://stampgo-api.ejemplo.org');
  final router = GoRouter(
    initialLocation: '/auth',
    routes: [
      GoRoute(
        path: '/auth',
        builder: (context, state) => S01AuthScreen(
          config: config,
          repository: repository,
          probe: ConnectivityProbe(
            hasNetworkInterface: () async => true,
            healthProbe: () async => true,
          ),
        ),
      ),
      GoRoute(
        path: '/events',
        builder: (context, state) =>
            const Scaffold(body: Text('S02 · Eventos')),
      ),
    ],
  );
  return MaterialApp.router(theme: buildStampGoTheme(), routerConfig: router);
}

Future<void> _pump(WidgetTester tester, _FakeAuthRepository repo) async {
  await tester.binding.setSurfaceSize(const Size(360, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_app(repo));
  await tester.pump();
}

Future<void> _typeLogin(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('emailField')),
    'ana@example.org',
  );
  await tester.enterText(find.byKey(const Key('passwordField')), 'stampgo123');
}

void main() {
  testWidgets('preventive validation marks fields and keeps user input', (
    tester,
  ) async {
    final repo = _FakeAuthRepository();
    await _pump(tester, repo);

    expect(find.text('Iniciar sesión'), findsWidgets);
    await tester.enterText(find.byKey(const Key('emailField')), 'bad');
    await tester.enterText(find.byKey(const Key('passwordField')), 'short');
    await tester.ensureVisible(find.text('Iniciar sesión').last);
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pump();

    expect(find.textContaining('no tiene un formato válido'), findsOneWidget);
    expect(find.textContaining('entre 8 y 72'), findsOneWidget);
    expect(find.byType(TextField).at(0).toString(), contains('TextField'));
    final emailField = tester.widget<TextField>(
      find.byKey(const Key('emailField')),
    );
    expect(emailField.controller!.text, 'bad'); // typed text preserved
  });

  testWidgets('register mode shows full-name field', (tester) async {
    final repo = _FakeAuthRepository();
    await _pump(tester, repo);

    await tester.tap(find.text('Crear cuenta').first);
    await tester.pump();
    expect(find.byKey(const Key('fullNameField')), findsOneWidget);
  });

  testWidgets('offline first login is blocked with the real cause (RF-015)', (
    tester,
  ) async {
    final repo = _FakeAuthRepository()
      ..failure = const AuthFailure(
        AuthFailureKind.offlineNoNetwork,
        connectivity: StampGoConnectivity.offlineNoNetwork,
      );
    await _pump(tester, repo);
    await _typeLogin(tester);
    await tester.ensureVisible(find.text('Iniciar sesión').last);
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('Sin conexión a Internet'), findsOneWidget);
    expect(
      find.textContaining('No se creó ninguna sesión local'),
      findsOneWidget,
    );
    expect(find.text('S02 · Eventos'), findsNothing);
  });

  testWidgets('successful login navigates to S02', (tester) async {
    final repo = _FakeAuthRepository();
    await _pump(tester, repo);
    await _typeLogin(tester);
    await tester.ensureVisible(find.text('Iniciar sesión').last);
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repo.lastEmail, 'ana@example.org');
    expect(find.text('S02 · Eventos'), findsOneWidget);
  });

  testWidgets('server 401 shows invalid credentials and stays on S01', (
    tester,
  ) async {
    final repo = _FakeAuthRepository()
      ..failure = const AuthFailure(AuthFailureKind.invalidCredentials);
    await _pump(tester, repo);
    await _typeLogin(tester);
    await tester.ensureVisible(find.text('Iniciar sesión').last);
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('Credenciales inválidas'), findsOneWidget);
    expect(find.text('S02 · Eventos'), findsNothing);
  });
}
