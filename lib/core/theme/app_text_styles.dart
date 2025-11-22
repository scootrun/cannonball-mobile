import 'package:flutter/material.dart';

class AppTextStyles {
  static const _defaultFontFamily = 'Effra';

  static const appBar =
      TextStyle(fontFamily: _defaultFontFamily, fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white);

  static const settingsTitle = TextStyle(
    fontFamily: _defaultFontFamily,
    fontWeight: FontWeight.bold,
    fontSize: 16,
    color: Colors.black,
  );

  static const settingsTileTitle = TextStyle(
    fontFamily: _defaultFontFamily,
    fontWeight: FontWeight.bold,
    fontSize: 14,
    color: Colors.black,
  );

  static const settingsTileValue = TextStyle(
    fontFamily: _defaultFontFamily,
    fontWeight: FontWeight.normal,
    fontSize: 14,
    color: Colors.black,
  );

  static const buttonPrimary = TextStyle(
    fontFamily: _defaultFontFamily,
    color: Colors.black,
    fontWeight: FontWeight.bold,
    fontSize: 22,
  );

  static const buttonSecondary = TextStyle(
    fontFamily: _defaultFontFamily,
    color: Colors.black,
    fontWeight: FontWeight.bold,
    fontSize: 22,
  );

  static const buttonSecondarySmall = TextStyle(
    fontFamily: _defaultFontFamily,
    color: Colors.black,
    fontWeight: FontWeight.bold,
    fontSize: 18,
  );
}
