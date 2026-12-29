import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/providers.dart';
import '../../data/tefilla/tefilla_type.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';
import 'hebrew_text.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = CurrentDestination.of(context);
    final hebrewDate = ref.watch(liturgicalDayProvider).value?.hebrewDate;
    final tefillot = ref.watch(availableTefillotProvider).value ?? const <TefillaType>[];

    void go(bool alreadyThere, void Function(BuildContext) navigate) {
      Scaffold.maybeOf(context)?.closeDrawer();
      if (!alreadyThere) navigate(context);
    }

    return Drawer(
      child: SafeArea(
        right: false,
        bottom: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerLogoHeader(hebrewDate: hebrewDate),
              DrawerItem(
                label: const Text('Home'),
                icon: Icons.home,
                selected: current.isHome,
                onTap: () => go(current.isHome, openHome),
              ),
              for (final type in tefillot)
                DrawerItem(
                  key: ValueKey('drawer-${type.key}'),
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(child: Text(type.englishName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: HebrewText(
                          type.hebrewName,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  selected: current.isTefilla(type),
                  onTap: () => go(current.isTefilla(type), (context) => openTefilla(context, type)),
                ),
              DrawerItem(
                label: const Text('Zmanim'),
                icon: Icons.date_range,
                selected: current.name == Destinations.zmanim,
                onTap: () => go(current.name == Destinations.zmanim, openZmanim),
              ),
              DrawerItem(
                key: const ValueKey('drawer-compass'),
                label: const Text('Kotel compass'),
                icon: Icons.explore_outlined,
                selected: current.name == Destinations.compass,
                onTap: () => go(current.name == Destinations.compass, openCompass),
              ),
              DrawerItem(
                label: const Text('Settings'),
                icon: Icons.settings,
                selected: current.name == Destinations.preferences,
                onTap: () => go(current.name == Destinations.preferences, openPreferences),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DrawerLogoHeader extends StatelessWidget {
  const DrawerLogoHeader({super.key, this.hebrewDate});

  final String? hebrewDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Row(
        children: [
          SvgPicture.asset(
            dark ? 'assets/images/ic_logo_night.svg' : 'assets/images/ic_logo.svg',
            width: 44,
            height: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ner Tefilla', style: theme.textTheme.titleMedium),
                if (hebrewDate != null)
                  HebrewText(
                    hebrewDate!,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DrawerItem extends StatelessWidget {
  const DrawerItem({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final Widget label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 24),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: foreground, size: 24),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: DefaultTextStyle(
                      style: context.composeBody(color: foreground),
                      child: label,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
