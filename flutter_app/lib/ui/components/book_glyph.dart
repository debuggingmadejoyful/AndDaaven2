import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SvgPicture.asset(
      dark ? 'assets/images/ic_logo_night.svg' : 'assets/images/ic_logo.svg',
      width: size,
      height: size,
    );
  }
}

class BrandTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandTopAppBar({
    super.key,
    required this.title,
    this.showLogo = false,
    this.actions = const [],
  });

  final String title;
  final bool showLogo;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
        automaticallyImplyLeading: false,
        title: showLogo
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 28),
                  const SizedBox(width: 10),
                  Text(title),
                ],
              )
            : Text(title),
        actions: actions,
      );
}
