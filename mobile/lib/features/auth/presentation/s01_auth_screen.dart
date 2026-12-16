import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_probe.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/stampgo_tokens.dart';
import '../../../shared/widgets/stampgo_scaffold.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_validator.dart';

/// S01 · Acceso y Registro (RF-003 a RF-005).
///
/// Preventive validation mirrors the server contract; server 422/401/409
/// map back to the exact field without clearing user input. Initial
/// auth without a healthy server is blocked with the real cause and a
/// clear notice (RF-015) — never a fake local success.
class S01AuthScreen extends StatefulWidget {
  const S01AuthScreen({
    super.key,
    required this.config,
    this.repository,
    this.probe,
  });

  final AppConfig config;
  final AuthRepository? repository;
  final ConnectivityProbe? probe;

  @override
  State<S01AuthScreen> createState() => _S01AuthScreenState();
}

class _S01AuthScreenState extends State<S01AuthScreen> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  late final AuthRepository _repository;
  bool _isRegister = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _hasStoredSession = false;
  Map<String, String> _fieldErrors = const {};
  String? _serverMessage;
  StampGoConnectivity? _connectivity;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AuthRepositoryImpl.create(widget.config);
    _initConnectivityAndSession();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _initConnectivityAndSession() async {
    final probe = widget.probe;
    if (probe != null) {
      try {
        final state = await probe.check();
        if (mounted) setState(() => _connectivity = state);
      } catch (_) {
        // Banner simply stays unknown until the first auth attempt.
      }
    }
    try {
      final restored = await _repository.restoreSession();
      if (mounted) setState(() => _hasStoredSession = restored != null);
    } catch (_) {
      // No readable stored session: S01 stays as the entry screen.
    }
  }

  void _showFailure(AuthFailure failure) {
    setState(() {
      _connectivity = failure.connectivity ?? _connectivity;
      switch (failure.kind) {
        case AuthFailureKind.validation:
          _fieldErrors = failure.fieldErrors;
          _serverMessage = null;
        case AuthFailureKind.invalidCredentials:
          _fieldErrors = const {};
          _serverMessage =
              'Credenciales inválidas. Revisa tu correo y contraseña.';
        case AuthFailureKind.emailConflict:
          _fieldErrors = const {
            'email': 'Este correo ya está registrado. Inicia sesión.',
          };
          _serverMessage = null;
        case AuthFailureKind.offlineNoNetwork:
        case AuthFailureKind.remoteUnavailable:
          _fieldErrors = const {};
          _serverMessage = failure.degradedMessage;
        case AuthFailureKind.unknown:
          _fieldErrors = const {};
          _serverMessage =
              'No se pudo completar el acceso. Inténtalo de nuevo.';
      }
    });
  }

  Future<void> _submit() async {
    final errors = _isRegister
        ? AuthValidator.validateRegistration(
            fullName: _fullName.text,
            email: _email.text,
            password: _password.text,
          )
        : AuthValidator.validateLogin(
            email: _email.text,
            password: _password.text,
          );
    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _serverMessage = null;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _serverMessage = null;
    });
    try {
      if (_isRegister) {
        await _repository.register(
          fullName: _fullName.text,
          email: _email.text,
          password: _password.text,
        );
      } else {
        await _repository.login(email: _email.text, password: _password.text);
      }
      if (mounted) context.go(AppRoutes.events);
    } on AuthFailure catch (failure) {
      if (mounted) _showFailure(failure);
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverMessage =
              'No se pudo completar el acceso. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _logout() async {
    final pending = await _repository.pendingSyncCount();
    if (!mounted) return;
    final dialogResult = pending == 0
        ? true
        : await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Cerrar sesión'),
              content: Text(
                'Tienes $pending ingresos sin sincronizar. '
                'Si cierras sesión ahora se perderán. ¿Continuar?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          );
    final confirmed = dialogResult == true;
    if (!confirmed || !mounted) return;
    await _repository.logout();
    if (mounted) {
      setState(() {
        _hasStoredSession = false;
        _password.clear();
        _fieldErrors = const {};
        _serverMessage = null;
      });
    }
  }

  InputDecoration _decoration(String label, String? field) =>
      InputDecoration(labelText: label, errorText: _fieldErrors[field]);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return StampGoScaffold(
      title: 'S01 · Acceso StampGo',
      config: widget.config,
      showBackToEvents: false,
      connectivityStatus: _connectivity,
      testTag: 'P01 · P02 · P04',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
            decoration: BoxDecoration(
              color: tokens.inkPrimary,
              borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'StampGo',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: tokens.inkOnAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tickets digitales con código QR y check-in en puerta '
                  'sin conexión a Internet.',
                  style: TextStyle(color: tokens.borderControl),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Iniciar sesión'),
                      ),
                      ButtonSegment(value: true, label: Text('Crear cuenta')),
                    ],
                    selected: {_isRegister},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _isRegister = selection.single;
                        _fieldErrors = const {};
                        _serverMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_isRegister) ...[
                    TextField(
                      key: const Key('fullNameField'),
                      controller: _fullName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration('Nombre completo', 'fullName'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    key: const Key('emailField'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('Correo electrónico', 'email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('passwordField'),
                    controller: _password,
                    obscureText: _obscurePassword,
                    keyboardType: TextInputType.visiblePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: _decoration(
                      'Contraseña (mín. 8 caracteres)',
                      'password',
                    ).copyWith(
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                  if (_serverMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
                      decoration: BoxDecoration(
                        color: tokens.surfaceBg,
                        border: Border.all(color: tokens.borderControl),
                        borderRadius: BorderRadius.circular(
                          StampGoMetrics.cardRadius,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: tokens.inkPrimary),
                          const SizedBox(width: StampGoMetrics.minActionGap),
                          Expanded(
                            child: Text(
                              _serverMessage!,
                              style: TextStyle(color: tokens.inkPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: Text(
                      _submitting
                          ? 'Verificando…'
                          : (_isRegister ? 'Crear cuenta' : 'Iniciar sesión'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_hasStoredSession) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ],
      ),
    );
  }
}
