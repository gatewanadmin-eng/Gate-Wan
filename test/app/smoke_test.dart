import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/app/gatewan_app.dart';

void main() {
  testWidgets('shows startup failure without fake actions', (tester) async {
    await tester.pumpWidget(const GateWanApp(startupFailed: true));
    await tester.pumpAndSettle();

    expect(find.text('The app could not prepare local storage.'), findsOneWidget);
    expect(find.byType(ButtonStyleButton), findsNothing);
  });

  test('ARB files have the same keys', () {
    final en = jsonDecode(File('lib/core/i18n/l10n/app_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    final fa = jsonDecode(File('lib/core/i18n/l10n/app_fa.arb').readAsStringSync())
        as Map<String, dynamic>;
    final enKeys = en.keys.where((k) => !k.startsWith('@')).toSet();
    final faKeys = fa.keys.where((k) => !k.startsWith('@')).toSet();
    expect(enKeys, faKeys);
  });
}
