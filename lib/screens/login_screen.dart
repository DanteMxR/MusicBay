import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/music_provider.dart';

enum _Mode { login, register, recover }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _server = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  _Mode _mode = _Mode.login;

  void _switchTo(_Mode mode) {
    setState(() {
      _mode = mode;
      _password.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    _server.text = context.read<MusicProvider>().serverUrl;
  }

  @override
  void dispose() {
    _server.dispose();
    _username.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final music = context.read<MusicProvider>();
    switch (_mode) {
      case _Mode.register:
        await music.register(_server.text, _username.text, _password.text);
      case _Mode.recover:
        await music.recover(
          _server.text,
          _username.text,
          _code.text,
          _password.text,
        );
      case _Mode.login:
        await music.login(_server.text, _username.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final music = context.watch<MusicProvider>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.22),
              theme.scaffoldBackgroundColor,
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.35,
                    ),
                  ),
                ),
                child: AutofillGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.music_note_rounded,
                        size: 84,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'MusicBay',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _server,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Адрес сервера',
                          hintText: 'https://music.example.com',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _username,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Имя'),
                      ),
                      if (_mode == _Mode.recover) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Введите один из кодов восстановления, которые вы сохранили '
                          'при регистрации или в разделе «Аккаунт». Код сработает один раз, '
                          'а остальные устройства выйдут из аккаунта.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _code,
                          autocorrect: false,
                          textCapitalization: TextCapitalization.characters,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Код восстановления',
                            hintText: 'XXXX-XXXX-XXXX-XXXX',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        autofillHints: [
                          _mode == _Mode.login
                              ? AutofillHints.password
                              : AutofillHints.newPassword,
                        ],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: _mode == _Mode.recover
                              ? 'Новый пароль'
                              : 'Пароль',
                        ),
                      ),
                      if (music.loginError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          music.loginError!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          onPressed: music.loginLoading ? null : _submit,
                          child: music.loginLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(switch (_mode) {
                                  _Mode.register => 'Создать аккаунт',
                                  _Mode.recover => 'Сменить пароль и войти',
                                  _Mode.login => 'Войти',
                                }),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_mode == _Mode.login)
                        TextButton(
                          onPressed: music.loginLoading
                              ? null
                              : () => _switchTo(_Mode.recover),
                          child: const Text('Забыли пароль?'),
                        ),
                      TextButton(
                        onPressed: music.loginLoading
                            ? null
                            : () => _switchTo(
                                _mode == _Mode.login
                                    ? _Mode.register
                                    : _Mode.login,
                              ),
                        child: Text(
                          _mode == _Mode.login
                              ? 'Создать новый аккаунт'
                              : 'У меня уже есть аккаунт',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
