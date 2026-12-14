import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/music_provider.dart';
import '../services/api_service.dart';

/// Shows a set of recovery codes until the user says they have kept it. The server never
/// shows them again, so the dialog does not close by a tap outside or by Back.
Future<void> showRecoveryCodes(BuildContext context, List<String> codes) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _RecoveryCodesDialog(codes: codes),
  );
}

class _RecoveryCodesDialog extends StatefulWidget {
  final List<String> codes;

  const _RecoveryCodesDialog({required this.codes});

  @override
  State<_RecoveryCodesDialog> createState() => _RecoveryCodesDialogState();
}

class _RecoveryCodesDialogState extends State<_RecoveryCodesDialog> {
  bool _saved = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.codes.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Коды скопированы')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Коды восстановления'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Если забудете пароль, любой из этих кодов позволит задать новый. '
                'Каждый код работает один раз. Сохраните их сейчас: больше они не покажутся.',
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  [
                    for (var i = 0; i < widget.codes.length; i++)
                      '${(i + 1).toString().padLeft(2)}. ${widget.codes[i]}',
                  ].join('\n'),
                  style: const TextStyle(fontFamily: 'monospace', height: 1.6),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _copy,
                icon: const Icon(Icons.copy),
                label: const Text('Скопировать'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _saved,
                onChanged: (v) => setState(() => _saved = v ?? false),
                title: const Text('Я сохранил коды'),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: _saved ? () => Navigator.pop(context) : null,
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }
}

Future<String?> _askPassword(BuildContext context) async {
  final controller = TextEditingController();
  final password = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Новые коды'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Старые коды перестанут работать. Чтобы продолжить, введите пароль.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Пароль'),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Получить коды'),
        ),
      ],
    ),
  );
  controller.dispose();
  return password == null || password.isEmpty ? null : password;
}

/// Gets a new set of codes and shows it. The password comes from the caller, right after
/// login, or is asked for. True when the user has new codes.
Future<bool> renewRecoveryCodes(
  BuildContext context,
  ApiService api, {
  String? password,
}) async {
  password ??= await _askPassword(context);
  if (password == null || !context.mounted) return false;
  final List<String> codes;
  try {
    codes = await api.regenerateRecoveryCodes(password);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
    return false;
  }
  if (!context.mounted) return false;
  await showRecoveryCodes(context, codes);
  return true;
}

/// Says what the app has to say about recovery codes right after login.
Future<void> showRecoveryPrompt(
  BuildContext context,
  ApiService api,
  RecoveryPrompt prompt,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (prompt.recovered) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Пароль изменён. Остальные устройства вышли из аккаунта'),
      ),
    );
  }
  final codes = prompt.codes;
  if (codes != null) {
    await showRecoveryCodes(context, codes);
    return;
  }
  final password = prompt.password;
  if (password == null) return;

  // An account without codes, such as one made before they existed, cannot get back in
  // when the password is lost.
  final now = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Нет кодов восстановления'),
      content: const Text(
        'Без них не получится войти, если вы забудете пароль. Получите коды сейчас, '
        'это займёт минуту. Позже их можно получить в разделе «Аккаунт».',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Позже'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Получить коды'),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (now == true) {
    await renewRecoveryCodes(context, api, password: password);
  } else {
    messenger.showSnackBar(
      const SnackBar(content: Text('Коды можно получить в разделе «Аккаунт»')),
    );
  }
}
