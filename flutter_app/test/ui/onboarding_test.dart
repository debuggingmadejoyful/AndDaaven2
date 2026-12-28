import 'package:davening/data/changelog/changelog.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/ui/components/onboarding_dialog.dart';
import 'package:davening/ui/components/whats_new_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch asks for nusach, instructions, and translation with expected defaults', (tester) async {
    final preferences = await preferencesWith({});
    await pumpApp(tester, preferences);

    expect(find.byType(OnboardingDialog), findsOneWidget);
    expect(find.text('Choose your nusach'), findsOneWidget);
    for (final nusach in Nusach.values) {
      expect(find.text(nusach.displayName), findsOneWidget);
    }

    Switch switchIn(String key) => tester.widget<Switch>(
          find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Switch)),
        );

    expect(switchIn('onboarding-show-instructions').value, isTrue);
    expect(switchIn('onboarding-instructions-english').value, isTrue);
    expect(switchIn('onboarding-show-translation').value, isFalse);

    await tester.tap(find.text('Edot HaMizrach'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-instructions-english')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-show-translation')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await settleApp(tester);

    expect(find.byType(OnboardingDialog), findsNothing);
    expect(preferences.current.onboardingDone, isTrue);
    expect(preferences.current.nusach, Nusach.edotHamizrach);
    expect(preferences.current.showInstructions, isTrue);
    expect(preferences.current.showInstructionsInEnglish, isFalse);
    expect(preferences.current.showTranslation, isTrue);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString(PreferenceKeys.nusach), 'edot_hamizrach');
    expect(stored.getBool(PreferenceKeys.showInstructions), isTrue);
    expect(stored.getBool(PreferenceKeys.showInstructionsInEnglish), isFalse);
    expect(stored.getBool(PreferenceKeys.showTranslation), isTrue);
    expect(stored.getBool(PreferenceKeys.onboardingDone), isTrue);
  });

  testWidgets('onboarding nusach title uses normal onSurface color while footer note is muted', (tester) async {
    await pumpApp(tester, await preferencesWith({}));
    final dialogContext = tester.element(find.byType(OnboardingDialog));
    final theme = Theme.of(dialogContext);
    final title = tester.widget<Text>(find.text(Nusach.ashkenaz.displayName));
    final note = tester.widget<Text>(find.text('You can change these later in Settings.'));

    expect(title.style?.color, theme.textTheme.bodyLarge?.color);
    expect(title.style?.color, theme.colorScheme.onSurface);
    expect(note.style?.color, theme.colorScheme.onSurfaceVariant);
  });

  testWidgets('dismissing the dialog keeps Ashkenaz, instructions on, English instructions on, and translation off',
      (tester) async {
    final preferences = await preferencesWith({});
    await pumpApp(tester, preferences);
    await tester.tapAt(const Offset(4, 4));
    await settleApp(tester);

    expect(find.byType(OnboardingDialog), findsNothing);
    expect(preferences.current.onboardingDone, isTrue);
    expect(preferences.current.nusach, Nusach.ashkenaz);
    expect(preferences.current.showInstructions, isTrue);
    expect(preferences.current.showInstructionsInEnglish, isTrue);
    expect(preferences.current.showTranslation, isFalse);
  });

  testWidgets('the dialog is not shown once onboarding is done', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true, 'nusach': 'sefard'}));
    expect(find.byType(OnboardingDialog), findsNothing);
    expect(find.byType(WhatsNewDialog), findsNothing);
    expect(find.byKey(const ValueKey('home-SHACHARIT')), findsOneWidget);
    expect(find.text('Shacharit'), findsOneWidget);
  });

  testWidgets('upgrading user sees What\'s new popup once and remembers seen version', (tester) async {
    final preferences = await preferencesWith({
      'onboarding_done': true,
      PreferenceKeys.lastSeenChangelogVersion: 0,
    });
    await pumpApp(tester, preferences);

    expect(find.byType(OnboardingDialog), findsNothing);
    expect(find.byType(WhatsNewDialog), findsOneWidget);
    expect(find.text("What's new in $currentChangelogLabel"), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await settleApp(tester);

    expect(find.byType(WhatsNewDialog), findsNothing);
    expect(preferences.current.lastSeenChangelogVersion, currentChangelogVersion);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getInt(PreferenceKeys.lastSeenChangelogVersion), currentChangelogVersion);
  });

  testWidgets('first launch records changelog version without showing What\'s new immediately', (tester) async {
    final preferences = await preferencesWith({});
    await pumpApp(tester, preferences);
    await tester.tap(find.text('Continue'));
    await settleApp(tester);

    expect(find.byType(WhatsNewDialog), findsNothing);
    expect(preferences.current.lastSeenChangelogVersion, currentChangelogVersion);
  });
}
