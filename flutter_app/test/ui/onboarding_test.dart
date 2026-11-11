import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/ui/components/onboarding_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch asks for a nusach and remembers the choice', (tester) async {
    final preferences = await preferencesWith({});
    await pumpApp(tester, preferences);

    expect(find.byType(OnboardingDialog), findsOneWidget);
    expect(find.text('Choose your nusach'), findsOneWidget);
    for (final nusach in Nusach.values) {
      expect(find.text(nusach.displayName), findsOneWidget);
    }

    await tester.tap(find.text('Edot HaMizrach'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await settleApp(tester);

    expect(find.byType(OnboardingDialog), findsNothing);
    expect(preferences.current.onboardingDone, isTrue);
    expect(preferences.current.nusach, Nusach.edotHamizrach);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString(PreferenceKeys.nusach), 'edot_hamizrach');
    expect(stored.getBool(PreferenceKeys.onboardingDone), isTrue);
  });

  testWidgets('dismissing the dialog keeps Ashkenaz and does not ask again', (tester) async {
    final preferences = await preferencesWith({});
    await pumpApp(tester, preferences);
    await tester.tapAt(const Offset(4, 4));
    await settleApp(tester);

    expect(find.byType(OnboardingDialog), findsNothing);
    expect(preferences.current.onboardingDone, isTrue);
    expect(preferences.current.nusach, Nusach.ashkenaz);
  });

  testWidgets('the dialog is not shown once onboarding is done', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true, 'nusach': 'sefard'}));
    expect(find.byType(OnboardingDialog), findsNothing);
    expect(find.text('Shacharit שחרית'), findsOneWidget);
  });
}
