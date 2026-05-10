import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemeModeType { system, light, dark, sqLight, sqDark, custom }

class ThemeProvider extends ChangeNotifier {
  ThemeModeType _currentThemeType = ThemeModeType.system;
  ThemeModeType get currentThemeType => _currentThemeType;

  // 🎨 Custom Theme Variables
  Color _customBgColor = Colors.white;
  Color _customPrimaryColor = CupertinoColors.activeBlue;
  Color _customCardColor = CupertinoColors.white;
  Color _customTextColor = Colors.black;
  Color _customHintColor = CupertinoColors.systemGrey;
  Color _customIconColor = Colors.black;
  Color _customNavBgColor = CupertinoColors.systemBackground;
  Color _customBottomNavSelectedColor = CupertinoColors.activeBlue;
  Color _customBottomNavUnselectedColor = CupertinoColors.systemGrey;
  Color _customDividerColor = CupertinoColors.systemGrey4;

  double _customContrast = 1.0;

  // Getters
  Color get customBgColor => _customBgColor;
  Color get customPrimaryColor => _customPrimaryColor;
  Color get customCardColor => _customCardColor;
  Color get customTextColor => _customTextColor;
  Color get customHintColor => _customHintColor;
  Color get customIconColor => _customIconColor;
  Color get customNavBgColor => _customNavBgColor;
  Color get customBottomNavSelectedColor => _customBottomNavSelectedColor;
  Color get customBottomNavUnselectedColor => _customBottomNavUnselectedColor;
  Color get customDividerColor => _customDividerColor;
  double get customContrast => _customContrast;

  ThemeProvider() { _loadTheme(); }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedThemeIndex = prefs.getInt('theme_mode') ?? 0;
    _currentThemeType = ThemeModeType.values[savedThemeIndex];

    _customBgColor = Color(prefs.getInt('custom_bg') ?? Colors.white.value);
    _customPrimaryColor = Color(prefs.getInt('custom_primary') ?? CupertinoColors.activeBlue.value);
    _customCardColor = Color(prefs.getInt('custom_card') ?? Colors.white.value);
    _customTextColor = Color(prefs.getInt('custom_text') ?? Colors.black.value);
    _customHintColor = Color(prefs.getInt('custom_hint') ?? CupertinoColors.systemGrey.value);
    _customIconColor = Color(prefs.getInt('custom_icon') ?? Colors.black.value);
    _customNavBgColor = Color(prefs.getInt('custom_nav_bg') ?? CupertinoColors.systemBackground.color.value);
    _customBottomNavSelectedColor = Color(prefs.getInt('custom_bot_sel') ?? CupertinoColors.activeBlue.value);
    _customBottomNavUnselectedColor = Color(prefs.getInt('custom_bot_unsel') ?? CupertinoColors.systemGrey.value);
    _customDividerColor = Color(prefs.getInt('custom_div') ?? CupertinoColors.systemGrey4.color.value);
    _customContrast = prefs.getDouble('custom_contrast') ?? 1.0;
    notifyListeners();
  }

  static Color applyContrast(Color color, double contrast) {
    HSLColor hsl = HSLColor.fromColor(color);
    double newSaturation = (hsl.saturation * contrast).clamp(0.0, 1.0);
    return hsl.withSaturation(newSaturation).toColor();
  }

  Future<void> setTheme(ThemeModeType type) async {
    _currentThemeType = type;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode', type.index);
    notifyListeners();
  }

  Future<void> updateCustomColors({
    Color? bgColor, Color? primaryColor, Color? cardColor,
    Color? textColor, Color? hintColor, Color? iconColor,
    Color? navBgColor, Color? bottomNavSel, Color? bottomNavUnsel,
    Color? dividerColor, double? contrast,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (bgColor != null) { _customBgColor = bgColor; await prefs.setInt('custom_bg', bgColor.value); }
    if (primaryColor != null) { _customPrimaryColor = primaryColor; await prefs.setInt('custom_primary', primaryColor.value); }
    if (cardColor != null) { _customCardColor = cardColor; await prefs.setInt('custom_card', cardColor.value); }
    if (textColor != null) { _customTextColor = textColor; await prefs.setInt('custom_text', textColor.value); }
    if (hintColor != null) { _customHintColor = hintColor; await prefs.setInt('custom_hint', hintColor.value); }
    if (iconColor != null) { _customIconColor = iconColor; await prefs.setInt('custom_icon', iconColor.value); }
    if (navBgColor != null) { _customNavBgColor = navBgColor; await prefs.setInt('custom_nav_bg', navBgColor.value); }
    if (bottomNavSel != null) { _customBottomNavSelectedColor = bottomNavSel; await prefs.setInt('custom_bot_sel', bottomNavSel.value); }
    if (bottomNavUnsel != null) { _customBottomNavUnselectedColor = bottomNavUnsel; await prefs.setInt('custom_bot_unsel', bottomNavUnsel.value); }
    if (dividerColor != null) { _customDividerColor = dividerColor; await prefs.setInt('custom_div', dividerColor.value); }
    if (contrast != null) { _customContrast = contrast; await prefs.setDouble('custom_contrast', contrast); }

    _currentThemeType = ThemeModeType.custom;
    await prefs.setInt('theme_mode', ThemeModeType.custom.index);
    notifyListeners();
  }

  CupertinoThemeData getCupertinoTheme(BuildContext context) {
    final Brightness systemBrightness = MediaQuery.platformBrightnessOf(context);
    switch (_currentThemeType) {
      case ThemeModeType.light:
        return const CupertinoThemeData(brightness: Brightness.light, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: CupertinoColors.white, barBackgroundColor: CupertinoColors.white);
      case ThemeModeType.dark:
        return const CupertinoThemeData(brightness: Brightness.dark, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: CupertinoColors.black, barBackgroundColor: CupertinoColors.black);
      case ThemeModeType.sqLight:
      // 🛠️ CHANGED: Set to pure white (0xFFFFFFFF)
        return const CupertinoThemeData(brightness: Brightness.light, primaryColor: Color(0xFFFF6B6B), scaffoldBackgroundColor: CupertinoColors.white, barBackgroundColor: CupertinoColors.white);
      case ThemeModeType.sqDark:
        return const CupertinoThemeData(brightness: Brightness.dark, primaryColor: Color(0xFF38BDF8), scaffoldBackgroundColor: Color(0xFF0F172A), barBackgroundColor: Color(0xFF0F172A));
      case ThemeModeType.custom:
        return CupertinoThemeData(
            brightness: ThemeData.estimateBrightnessForColor(_customBgColor),
            primaryColor: applyContrast(_customPrimaryColor, _customContrast),
            scaffoldBackgroundColor: _customBgColor,
            barBackgroundColor: _customNavBgColor,
            textTheme: CupertinoTextThemeData(primaryColor: applyContrast(_customPrimaryColor, _customContrast))
        );
      case ThemeModeType.system:
      default:
        return systemBrightness == Brightness.dark
            ? const CupertinoThemeData(brightness: Brightness.dark, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: CupertinoColors.black, barBackgroundColor: CupertinoColors.black)
            : const CupertinoThemeData(brightness: Brightness.light, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: CupertinoColors.white, barBackgroundColor: CupertinoColors.white);
    }
  }

  ThemeData getThemeData(BuildContext context) {
    final Brightness systemBrightness = MediaQuery.platformBrightnessOf(context);
    switch (_currentThemeType) {
      case ThemeModeType.light: return _buildLight();
      case ThemeModeType.dark: return _buildDark();
      case ThemeModeType.sqLight: return _buildSnapQuestLight();
      case ThemeModeType.sqDark: return _buildSnapQuestDark();
      case ThemeModeType.custom: return _buildCustom();
      default: return systemBrightness == Brightness.dark ? _buildDark() : _buildLight();
    }
  }

  ThemeData _buildLight() => ThemeData(brightness: Brightness.light, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: CupertinoColors.white, cardColor: CupertinoColors.white);
  ThemeData _buildDark() => ThemeData(brightness: Brightness.dark, primaryColor: CupertinoColors.activeBlue, scaffoldBackgroundColor: Colors.black, cardColor: const Color(0xFF121212));

  // 🛠️ Synchronized with Cupertino for sqLight
  ThemeData _buildSnapQuestLight() => ThemeData(brightness: Brightness.light, primaryColor: const Color(0xFFFF6B6B), scaffoldBackgroundColor: CupertinoColors.white, cardColor: CupertinoColors.white);

  ThemeData _buildSnapQuestDark() => ThemeData(brightness: Brightness.dark, primaryColor: const Color(0xFF38BDF8), scaffoldBackgroundColor: const Color(0xFF0F172A), cardColor: const Color(0xFF1E293B));

  ThemeData _buildCustom() => ThemeData(
    brightness: ThemeData.estimateBrightnessForColor(_customBgColor),
    primaryColor: applyContrast(_customPrimaryColor, _customContrast),
    scaffoldBackgroundColor: _customBgColor,
    cardColor: _customCardColor,
    hintColor: _customHintColor,
    iconTheme: IconThemeData(color: applyContrast(_customIconColor, _customContrast)),
    textTheme: Typography.material2021().black.apply(bodyColor: _customTextColor, displayColor: _customTextColor),
  );
}