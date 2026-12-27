import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/app/gatewan_app.dart';
import 'package:gatewan/core/data/foundation_status.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the ready state in English', (tester) async {
    await tester.pumpWidget(
      const GateWanApp(
        status: FoundationStatus.ready(
          coreVersion: '0.1.0',
          cipherVersion: '4.6.1 community',
        ),
        locale: Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gate Wan'), findsOneWidget);
    expect(find.text('Project foundation is ready.'), findsOneWidget);
    expect(find.text('Core version: 0.1.0'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('shows the ready state in Persian with RTL direction', (
    tester,
  ) async {
    await tester.pumpWidget(
      const GateWanApp(
        status: FoundationStatus.ready(
          coreVersion: '0.1.0',
          cipherVersion: '4.6.1 community',
        ),
        locale: Locale('fa'),
      ),
    );
    await tester.pumpAndSettle();

    final message = find.text('پایه پروژه آماده است.');
    expect(message, findsOneWidget);
    expect(find.text('نسخه هسته: 0.1.0'), findsOneWidget);
    expect(Directionality.of(tester.element(message)), TextDirection.rtl);
  });

  testWidgets('shows an error state without fake actions', (tester) async {
    await tester.pumpWidget(
      const GateWanApp(status: FoundationStatus.failed(), locale: Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('The app could not prepare local storage.'),
      findsOneWidget,
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(ButtonStyleButton), findsNothing);
  });
}
