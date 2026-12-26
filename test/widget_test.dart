import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/i18n/locale_controller.dart';
import 'package:gatewan/main.dart';

void main() {
  testWidgets('Start page shows Persian slogan for Persian locale', (tester) async {
    final controller = LocaleController(initialOverride: const Locale('fa'));
    await tester.pumpWidget(GateWanApp(localeController: controller));
    await tester.pumpAndSettle();
    expect(find.text('گیت ون، شبکه خدمات دیجیتال'), findsOneWidget);
    expect(find.text('ورود'), findsOneWidget);
    expect(find.text('ثبت‌نام'), findsOneWidget);
  });

  testWidgets('Start page shows English text for English locale', (tester) async {
    final controller = LocaleController(initialOverride: const Locale('en'));
    await tester.pumpWidget(GateWanApp(localeController: controller));
    await tester.pumpAndSettle();
    expect(find.text('Gate Wan, digital services network'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('Unsupported system locale falls back to English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final controller = LocaleController();
    await tester.pumpWidget(GateWanApp(localeController: controller));
    await tester.pumpAndSettle();
    expect(find.text('Gate Wan, digital services network'), findsOneWidget);
  });
}
