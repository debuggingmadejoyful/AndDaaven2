import 'package:davening/ui/navigation.dart';
import 'package:davening/ui/preferences/preferences_screen.dart';
import 'package:davening/ui/zmanim/zmanim_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drawer destinations replace whatever is above Home', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);
    expect(observer.names, [Destinations.home]);

    await tapDrawerItem(tester, find.text('Shacharit'));
    expect(find.text('Fake Shacharit'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Mincha'));
    expect(find.text('Fake Mincha'), findsOneWidget);
    expect(find.text('Fake Shacharit'), findsNothing);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Kiddush Levana'));
    expect(find.text('Fake Kiddush Levana'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Zmanim'));
    expect(find.byType(ZmanimScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.zmanim]);

    await tapDrawerItem(tester, find.text('Preferences'));
    expect(find.byType(PreferencesScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.preferences]);

    await tapDrawerItem(tester, find.text('Shacharit'));
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Home'));
    expect(observer.names, [Destinations.home]);
    expect(find.text('Shacharit שחרית'), findsOneWidget);
  });

  testWidgets('choosing the open destination again only closes the drawer', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);

    await tapDrawerItem(tester, find.text('Mincha'));
    await tapDrawerItem(tester, find.text('Mincha'));
    expect(observer.names, [Destinations.home, Destinations.tefilla]);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('home buttons open tefillot and back returns to Home', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);

    await tester.tap(find.text("Ma'ariv מעריב"));
    await settleApp(tester);
    expect(find.text('Fake Maariv'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    expect(observer.names, [Destinations.home]);
  });

  testWidgets('the drawer marks the current destination as selected', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}));
    await tapDrawerItem(tester, find.text('Zmanim'));
    await openDrawer(tester);
    final zmanim = tester.widget<Material>(
      find.ancestor(of: find.text('Zmanim').last, matching: find.byType(Material)).first,
    );
    final home = tester.widget<Material>(
      find.ancestor(of: find.text('Home'), matching: find.byType(Material)).first,
    );
    expect(zmanim.color, isNot(Colors.transparent));
    expect(home.color, Colors.transparent);
  });
}
