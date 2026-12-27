import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/ui/components/app_drawer.dart';
import 'package:davening/ui/components/hebrew_text.dart';
import 'package:davening/ui/home/home_screen.dart';
import 'package:davening/ui/zmanim/zmanim_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_test_harness.dart';

Text renderedHebrew(WidgetTester tester, Finder scope) => tester.widget<Text>(
      find.descendant(of: find.descendant(of: scope, matching: find.byType(HebrewText)).first, matching: find.byType(Text)),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the Home Hebrew date uses the chosen font and follows changes', (tester) async {
    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    final home = find.byType(HomeScreen);
    final heading = renderedHebrew(tester, home);
    expect(heading.data, contains('תשפ'));
    expect(heading.style!.fontFamily, 'Shofar');
    expect(heading.style!.fontSize, Theme.of(tester.element(home)).textTheme.titleLarge!.fontSize);
    expect(tester.widget<Text>(find.textContaining('Parashat')).style?.fontFamily, isNot('Shofar'));

    await preferences.setHebrewFont(HebrewFont.keterYg);
    await settleApp(tester);
    expect(renderedHebrew(tester, home).style!.fontFamily, 'KeterYG');

    await preferences.setHebrewFont(HebrewFont.system);
    await settleApp(tester);
    expect(renderedHebrew(tester, home).style!.fontFamily, isNull);
  });

  testWidgets('the drawer header and Zmanim Hebrew texts use the chosen font', (tester) async {
    final preferences = await preferencesWith({'onboarding_done': true, 'hebrew_font': 'TAAMEY_D'});
    await pumpApp(tester, preferences);
    await openDrawer(tester);
    expect(renderedHebrew(tester, find.byType(DrawerLogoHeader)).style!.fontFamily, 'TaameyD');
    await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.text('Zmanim')));
    await settleApp(tester);
    final zmanim = find.byType(ZmanimScreen);
    final hebrew = find.descendant(of: zmanim, matching: find.byType(HebrewText));
    expect(hebrew, findsWidgets);
    for (final element in hebrew.evaluate()) {
      final text = tester.widget<Text>(find.descendant(of: find.byWidget(element.widget), matching: find.byType(Text)));
      expect(text.style!.fontFamily, 'TaameyD');
    }
  });
}
