import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicbay/providers/music_provider.dart';
import 'package:musicbay/screens/login_screen.dart';
import 'package:musicbay/services/api_service.dart';
import 'package:musicbay/services/library_index_service.dart';
import 'package:musicbay/widgets/recovery_codes.dart';
import 'package:provider/provider.dart';

import 'screens_test.dart' show EmptyStore;

void main() {
  testWidgets('the codes stay until the user says they are kept', (
    tester,
  ) async {
    final codes = [for (var i = 0; i < 10; i++) 'ABCD-EFGH-JKLM-NP${i}Q'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRecoveryCodes(context, codes),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();

    expect(find.textContaining('ABCD-EFGH-JKLM-NP0Q'), findsOneWidget);
    expect(find.textContaining('ABCD-EFGH-JKLM-NP9Q'), findsOneWidget);

    await tester.tap(find.text('Готово'));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Коды восстановления'), findsOneWidget, reason: 'not yet');

    await tester.ensureVisible(find.text('Я сохранил коды'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Я сохранил коды'));
    await tester.pump();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('Коды восстановления'), findsNothing);
  });

  testWidgets('the login screen sets a new password with a code', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            MusicProvider(ApiService(EmptyStore()), LibraryIndexService()),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.ensureVisible(find.text('Забыли пароль?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Забыли пароль?'));
    await tester.pumpAndSettle();

    expect(find.text('Код восстановления'), findsOneWidget);
    expect(find.text('Новый пароль'), findsOneWidget);
    expect(find.text('Сменить пароль и войти'), findsOneWidget);
    expect(find.text('Забыли пароль?'), findsNothing);

    await tester.ensureVisible(find.text('У меня уже есть аккаунт'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('У меня уже есть аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Код восстановления'), findsNothing);
    expect(find.text('Войти'), findsOneWidget);
  });
}
