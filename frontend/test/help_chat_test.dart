import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truescan/features/help_chat/help_faq.dart';
import 'package:truescan/main.dart';

import 'fakes/in_memory_services.dart';

void main() {
  test('all 50 preset questions resolve to their specific answers', () {
    expect(helpFaq, hasLength(50));
    for (final entry in helpFaq.entries) {
      expect(answerHelpQuestion(entry.key), entry.value, reason: entry.key);
    }
    expect(
      answerHelpQuestion('  HOW   TO USE THIS APP?!  '),
      answerHelpQuestion('How do I use this app to scan a product?'),
    );
    expect(answerHelpQuestion('hello'), answerHelpQuestion('Hi'));
    expect(answerHelpQuestion('Can you track my order?'), helpFallback);
    expect(answerHelpQuestion('hi, can you track my order?'), helpFallback);
  });

  testWidgets(
    'welcome help opens, answers, dismisses and leaves sign-in available',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = createTestController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(TrueScanApp(controller: controller));

      await tester.tap(find.byTooltip('Open TrueScan Help'));
      await tester.pumpAndSettle();
      expect(find.text('TrueScan Help'), findsOneWidget);
      final hi = find.widgetWithText(ActionChip, 'Hi');
      await tester.tap(hi);
      await tester.pumpAndSettle();
      expect(find.text(answerHelpQuestion('Hi')), findsWidgets);

      tester.view.viewInsets = const FakeViewPadding(bottom: 230);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Can you track my order?');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.text(helpFallback), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close TrueScan Help'));
      await tester.pumpAndSettle();
      expect(find.text('TrueScan Help'), findsNothing);
      final signIn = find.byKey(const Key('welcome_sign_in'));
      await tester.scrollUntilVisible(signIn, 200);
      await tester.ensureVisible(signIn);
      await tester.tap(signIn);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    },
  );
}
