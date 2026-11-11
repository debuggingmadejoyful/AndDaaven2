import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StatusBarInsets extends StatefulWidget {
  const StatusBarInsets({super.key, required this.child});

  static const MethodChannel channel = MethodChannel('davening/insets');

  final Widget child;

  @override
  State<StatusBarInsets> createState() => _StatusBarInsetsState();
}

class _StatusBarInsetsState extends State<StatusBarInsets> with WidgetsBindingObserver {
  double? _statusBarTop;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => _refresh();

  Future<void> _refresh() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final pixels = await StatusBarInsets.channel.invokeMethod<int>('statusBarTop');
      if (!mounted || pixels == null) return;
      final logical = pixels / View.of(context).devicePixelRatio;
      if (logical != _statusBarTop) setState(() => _statusBarTop = logical);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusBarTop = _statusBarTop;
    final media = MediaQuery.of(context);
    if (statusBarTop == null || statusBarTop <= 0 || statusBarTop >= media.padding.top) return widget.child;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(top: statusBarTop),
        viewPadding: media.viewPadding.copyWith(top: statusBarTop),
      ),
      child: widget.child,
    );
  }
}
