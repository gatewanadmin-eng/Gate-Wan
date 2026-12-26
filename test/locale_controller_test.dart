import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/i18n/locale_controller.dart';

void main() {
  group('LocaleController', () {
    test('supported UI locales are English and Persian', () {
      expect(supportedUiLocales.map((l) => l.languageCode), ['en', 'fa']);
    });

    test('parses BCP-47 tags case-insensitively', () {
      expect(LocaleController.parseSupportedLocale('fa-IR'), const Locale('fa'));
      expect(LocaleController.parseSupportedLocale('en_US'), const Locale('en'));
      expect(LocaleController.parseSupportedLocale('de-DE'), isNull);
    });

    test('falls back to English for unsupported system languages', () {
      expect(LocaleController.resolveSupported(const Locale('de')), const Locale('en'));
      expect(LocaleController.resolveSupported(const Locale('fa')), const Locale('fa'));
      expect(LocaleController.resolveSupported(const Locale('en', 'GB')), const Locale('en'));
    });

    test('setOverride notifies listeners and persists the tag', () async {
      final persisted = <String?>[];
      final controller = LocaleController(persist: (tag) async => persisted.add(tag));
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.setOverride(const Locale('fa'));
      expect(controller.appLocale, const Locale('fa'));
      expect(notified, 1);
      expect(persisted, ['fa']);

      await controller.setOverride(null);
      expect(controller.appLocale, isNull);
      expect(persisted, ['fa', null]);
    });

    test('rejects unsupported locale overrides', () async {
      final controller = LocaleController();
      expect(() => controller.setOverride(const Locale('de')), throwsArgumentError);
    });
  });
}
