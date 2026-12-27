import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DiskAssetBundle extends CachingAssetBundle {
  DiskAssetBundle(this.root);

  final String root;
  final List<String> loadedKeys = [];

  @override
  Future<ByteData> load(String key) async {
    loadedKeys.add(key);
    final file = File('$root/$key');
    if (!file.existsSync()) {
      throw FlutterError('Unable to load asset: $key');
    }
    final bytes = await file.readAsBytes();
    return ByteData.sublistView(bytes);
  }
}
