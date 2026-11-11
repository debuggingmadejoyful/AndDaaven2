import 'package:flutter/painting.dart';

import '../../data/preferences/preference_enums.dart';

const String hebrewSample = 'בָּרוּךְ אַתָּה יְיָ';

extension HebrewTypeface on HebrewFont {
  String? get fontFamily => switch (this) {
        HebrewFont.shofar => 'Shofar',
        HebrewFont.keterYg => 'KeterYG',
        HebrewFont.taameyD => 'TaameyD',
        HebrewFont.taameyDavidClm => 'TaameyDavidCLM',
        HebrewFont.system => null,
      };

  double? get lineHeight => switch (this) {
        HebrewFont.shofar => 1.4,
        HebrewFont.keterYg => 1.3,
        HebrewFont.taameyD => 1.3,
        HebrewFont.taameyDavidClm => 1.3,
        HebrewFont.system => null,
      };

  TextStyle labelStyle(TextStyle style) => style.copyWith(fontFamily: fontFamily);

  TextStyle applyTo(TextStyle style) => style.copyWith(
        fontFamily: fontFamily,
        height: lineHeight,
        leadingDistribution: lineHeight == null ? null : TextLeadingDistribution.even,
      );
}
