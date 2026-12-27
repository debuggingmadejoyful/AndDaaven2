import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BookGlyph extends StatelessWidget {
  const BookGlyph({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/images/ic_book_glyph.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

class DrawerMenuButton extends StatelessWidget {
  const DrawerMenuButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Open navigation drawer',
        icon: const BookGlyph(),
        onPressed: () => Scaffold.of(context).openDrawer(),
      );
}

class BrandTopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandTopAppBar({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
        leading: const DrawerMenuButton(),
        title: Text(title),
        actions: actions,
      );
}
