import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:provider/provider.dart';

import '../../Provider/ThemeProvider.dart';
import '../../TermsScreen.dart';
// import '../../TermsScreen.dart'; // Ensure path is correct

// ============================================================================
// 1. SETTINGS SCREEN
// ============================================================================
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showThemeBottomSheet(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) {
        final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
        final primaryColor = CupertinoTheme.of(context).primaryColor;
        final textColor = CupertinoColors.label.resolveFrom(context);

        //  THE FIX: Correctly check if Custom Theme is active
        final isCustomSelected = themeProvider.currentThemeType == ThemeModeType.custom;

        return CupertinoActionSheet(
          title: Text('Choose App Theme', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CupertinoColors.secondaryLabel.resolveFrom(context))),
          actions: [
            _buildThemeOption(context, themeProvider, 'Follow System', ThemeModeType.system, CupertinoIcons.device_phone_portrait),
            _buildThemeOption(context, themeProvider, 'Light Mode', ThemeModeType.light, CupertinoIcons.sun_max),
            _buildThemeOption(context, themeProvider, 'Dark Mode', ThemeModeType.dark, CupertinoIcons.moon),
            _buildThemeOption(context, themeProvider, 'SnapQuest Special Light', ThemeModeType.sqLight, CupertinoIcons.sun_haze),
            _buildThemeOption(context, themeProvider, 'SnapQuest Special Dark', ThemeModeType.sqDark, CupertinoIcons.moon_stars),

            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                // We navigate to the builder. It opens in the current theme.
                Navigator.push(context, CupertinoPageRoute(builder: (context) => const CustomThemeBuilderScreen()));
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.slider_horizontal_3, color: isCustomSelected ? primaryColor : textColor, size: 20),
                  const SizedBox(width: 8),
                  Text(
                      'Create Custom Theme',
                      style: TextStyle(
                          color: isCustomSelected ? primaryColor : textColor,
                          fontSize: 16,
                          fontWeight: isCustomSelected ? FontWeight.bold : FontWeight.normal
                      )
                  ),
                  if (isCustomSelected) ...[
                    const SizedBox(width: 8),
                    Icon(CupertinoIcons.check_mark, color: primaryColor, size: 18),
                  ]
                ],
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: CupertinoColors.destructiveRed.resolveFrom(context))),
          ),
        );
      },
    );
  }

  CupertinoActionSheetAction _buildThemeOption(BuildContext context, ThemeProvider provider, String title, ThemeModeType type, IconData icon) {
    final isSelected = provider.currentThemeType == type;
    final primaryColor = CupertinoTheme.of(context).primaryColor;
    final textColor = CupertinoColors.label.resolveFrom(context);

    return CupertinoActionSheetAction(
      onPressed: () {
        provider.setTheme(type);
        Navigator.pop(context);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? primaryColor : textColor, size: 20),
          const SizedBox(width: 10),
          Text(title, style: TextStyle(color: isSelected ? primaryColor : textColor, fontSize: 16, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400)),
          if (isSelected) ...[
            const SizedBox(width: 8),
            Icon(CupertinoIcons.check_mark, color: primaryColor, size: 18),
          ]
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = CupertinoTheme.of(context).scaffoldBackgroundColor;
    final textColor = CupertinoColors.label.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: bgColor,
      navigationBar: const CupertinoNavigationBar(
        previousPageTitle: 'Profile',
        middle: Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            const SizedBox(height: 20),
            CupertinoListSection.insetGrouped(
              backgroundColor: bgColor,
              children: [
                CupertinoListTile(
                  leading: Icon(CupertinoIcons.paintbrush, color: CupertinoTheme.of(context).primaryColor),
                  title: Text('App Theme', style: TextStyle(color: textColor)),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => _showThemeBottomSheet(context),
                ),
                CupertinoListTile(
                  leading: Icon(CupertinoIcons.doc_text, color: CupertinoTheme.of(context).primaryColor),
                  title: Text('Terms and Conditions', style: TextStyle(color: textColor)),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () {
                    Navigator.push(context, CupertinoPageRoute(builder: (context) => TermsScreen()));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CustomThemeBuilderScreen extends StatefulWidget {
  const CustomThemeBuilderScreen({super.key});

  @override
  State<CustomThemeBuilderScreen> createState() => _CustomThemeBuilderScreenState();
}

class _CustomThemeBuilderScreenState extends State<CustomThemeBuilderScreen> {
  //  Local Draft State
  late Color d_bgColor, d_primaryColor, d_cardColor, d_textColor, d_hintColor, d_iconColor;
  late Color d_navBgColor, d_botSelColor, d_botUnselColor, d_dividerColor;
  late double d_contrast;

  final List<Color> _colorPalette = [
    Colors.black, Colors.white, CupertinoColors.systemGrey, CupertinoColors.systemGrey5,
    CupertinoColors.activeBlue, CupertinoColors.activeGreen, CupertinoColors.activeOrange,
    CupertinoColors.destructiveRed, Colors.purple, Colors.pink, Colors.teal,
    Colors.indigo, Colors.brown, Colors.cyan, const Color(0xFF0F172A), const Color(0xFFFAFAFA)
  ];

  @override
  void initState() {
    super.initState();
    final p = Provider.of<ThemeProvider>(context, listen: false);
    d_bgColor = p.customBgColor;
    d_primaryColor = p.customPrimaryColor;
    d_cardColor = p.customCardColor;
    d_textColor = p.customTextColor;
    d_hintColor = p.customHintColor;
    d_iconColor = p.customIconColor;
    d_navBgColor = p.customNavBgColor;
    d_botSelColor = p.customBottomNavSelectedColor;
    d_botUnselColor = p.customBottomNavUnselectedColor;
    d_dividerColor = p.customDividerColor;
    d_contrast = p.customContrast;
  }

  //  HELPER: Apply contrast and opacity to a base color for the Preview Circle
  Color _getEffectiveColor(Color base, double opacity, double contrast) {
    HSLColor hsl = HSLColor.fromColor(base);
    // Adjust saturation based on contrast (0.0 to 2.0)
    double newSaturation = (hsl.saturation * contrast).clamp(0.0, 1.0);
    // Adjust lightness slightly to make high contrast colors more vivid
    double newLightness = hsl.lightness;
    if (contrast > 1.0) {
      newLightness = (hsl.lightness > 0.5) ? (hsl.lightness * 1.1).clamp(0.0, 1.0) : (hsl.lightness * 0.9).clamp(0.0, 1.0);
    }

    return hsl.withSaturation(newSaturation).withLightness(newLightness).toColor().withOpacity(opacity);
  }

  void _applyTheme() {
    Provider.of<ThemeProvider>(context, listen: false).updateCustomColors(
      bgColor: d_bgColor,
      primaryColor: d_primaryColor,
      cardColor: d_cardColor,
      textColor: d_textColor,
      hintColor: d_hintColor,
      iconColor: d_iconColor,
      navBgColor: d_navBgColor,
      bottomNavSel: d_botSelColor,
      bottomNavUnsel: d_botUnselColor,
      dividerColor: d_dividerColor,
      contrast: d_contrast,
    );
    Navigator.pop(context);
  }

  void _openColorPicker(String title, Color currentColor, Function(Color, double) onDraftUpdated) {
    Color tempBaseColor = currentColor.withOpacity(1.0);
    double tempOpacity = currentColor.opacity;
    double tempContrast = d_contrast;

    showCupertinoModalPopup(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Calculate the preview color live
            final previewColor = _getEffectiveColor(tempBaseColor, tempOpacity, tempContrast);

            return Container(
              height: 650,
              padding: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: CupertinoColors.systemBackground.resolveFrom(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Container(width: 40, height: 5, decoration: BoxDecoration(color: CupertinoColors.systemGrey4, borderRadius: BorderRadius.circular(10))),
                    const SizedBox(height: 15),
                    Text("Adjust $title", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),

                    // 🎯 BIG PREVIEW CIRCLE
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 90, height: 90,
                          decoration: BoxDecoration(
                            color: previewColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: CupertinoColors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: previewColor.withOpacity(0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 1. Color Grid
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6, crossAxisSpacing: 12, mainAxisSpacing: 12,
                        ),
                        itemCount: _colorPalette.length + 1,
                        itemBuilder: (context, index) {
                          if (index == _colorPalette.length) {
                            return GestureDetector(
                              onTap: () {
                                showCupertinoDialog(
                                  context: context,
                                  builder: (ctx) => CupertinoAlertDialog(
                                    title: const Text("Custom Wheel"),
                                    content: Material(
                                      color: Colors.transparent,
                                      child: ColorPicker(
                                        pickerColor: tempBaseColor,
                                        onColorChanged: (c) {
                                          setModalState(() => tempBaseColor = c);
                                        },
                                        enableAlpha: false,
                                        paletteType: PaletteType.hsvWithHue,
                                      ),
                                    ),
                                    actions: [
                                      CupertinoDialogAction(child: const Text("Done"), onPressed: () {
                                        setModalState(() {});
                                        onDraftUpdated(_getEffectiveColor(tempBaseColor, tempOpacity, tempContrast), tempContrast);
                                        Navigator.pop(ctx);
                                      }),
                                    ],
                                  ),
                                );
                              },
                              child: Container(
                                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [Colors.red, Colors.yellow, Colors.green, Colors.blue, Colors.purple, Colors.red])),
                                child: const Icon(CupertinoIcons.add, color: Colors.white, size: 20),
                              ),
                            );
                          }
                          final color = _colorPalette[index];
                          final isSelected = tempBaseColor.value == color.value;
                          return GestureDetector(
                            onTap: () {
                              setModalState(() => tempBaseColor = color);
                              onDraftUpdated(_getEffectiveColor(tempBaseColor, tempOpacity, tempContrast), tempContrast);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle,
                                border: Border.all(color: isSelected ? CupertinoTheme.of(context).primaryColor : CupertinoColors.systemGrey4, width: isSelected ? 3 : 1),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // 2. Control Panel
                    Container(
                      margin: const EdgeInsets.all(20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _buildSliderRow(
                              context, "Opacity", CupertinoIcons.drop, tempOpacity, 0.0, 1.0,
                                  (val) {
                                setModalState(() => tempOpacity = val);
                                onDraftUpdated(_getEffectiveColor(tempBaseColor, tempOpacity, tempContrast), tempContrast);
                              }
                          ),
                          const SizedBox(height: 15),
                          _buildSliderRow(
                              context, "Contrast", CupertinoIcons.circle_bottomthird_split, tempContrast, 0.0, 2.0,
                                  (val) {
                                setModalState(() => tempContrast = val);
                                onDraftUpdated(_getEffectiveColor(tempBaseColor, tempOpacity, tempContrast), tempContrast);
                              }
                          ),
                        ],
                      ),
                    ),

                    CupertinoButton(
                        child: const Text("Keep Changes", style: TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: () => Navigator.pop(context)
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSliderRow(BuildContext context, String label, IconData icon, double value, double min, double max, Function(double) onChanged) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [Icon(icon, size: 18), const SizedBox(width: 8), Text(label, style: const TextStyle(fontWeight: FontWeight.w600))]),
            Text("${(value * 100).toInt()}%", style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        CupertinoSlider(
          value: value, min: min, max: max,
          activeColor: CupertinoTheme.of(context).primaryColor,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildColorTile(String title, Color color, Function(Color, double) onUpdate) {
    return CupertinoListTile(
      title: Text(title, style: TextStyle(color: CupertinoColors.label.resolveFrom(context), fontSize: 15)),
      trailing: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
            color: color, shape: BoxShape.circle,
            border: Border.all(color: CupertinoColors.systemGrey4, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))]
        ),
      ),
      onTap: () => _openColorPicker(title, color, onUpdate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = CupertinoTheme.of(context);

    return CupertinoPageScaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      navigationBar: CupertinoNavigationBar(
        previousPageTitle: 'Settings',
        middle: const Text('Theme Builder', style: TextStyle(fontWeight: FontWeight.bold)),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text('Apply', style: TextStyle(fontWeight: FontWeight.bold, color: theme.primaryColor)),
          onPressed: _applyTheme,
        ),
      ),
      child: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text("Design Mode: Tap a color to adjust. Changes apply globally only after clicking 'Apply'.", style: TextStyle(color: CupertinoColors.systemGrey, fontSize: 13)),
            ),

            CupertinoListSection.insetGrouped(
              backgroundColor: theme.scaffoldBackgroundColor,
              header: const Text("Branding & Surfaces"),
              children: [
                _buildColorTile("Background Color", d_bgColor, (c, con) => setState(() { d_bgColor = c; d_contrast = con; })),
                _buildColorTile("Primary Accent", d_primaryColor, (c, con) => setState(() { d_primaryColor = c; d_contrast = con; })),
                _buildColorTile("Card / Sheet Surface", d_cardColor, (c, con) => setState(() { d_cardColor = c; d_contrast = con; })),
              ],
            ),

            CupertinoListSection.insetGrouped(
              backgroundColor: theme.scaffoldBackgroundColor,
              header: const Text("Typography & Elements"),
              children: [
                _buildColorTile("Heading Text", d_textColor, (c, con) => setState(() { d_textColor = c; d_contrast = con; })),
                _buildColorTile("Subtext / Hint Color", d_hintColor, (c, con) => setState(() { d_hintColor = c; d_contrast = con; })),
                _buildColorTile("Universal Icon Tint", d_iconColor, (c, con) => setState(() { d_iconColor = c; d_contrast = con; })),
              ],
            ),

            CupertinoListSection.insetGrouped(
              backgroundColor: theme.scaffoldBackgroundColor,
              header: const Text("Bars & Navigation"),
              children: [
                _buildColorTile("Top/Bottom Bar Bg", d_navBgColor, (c, con) => setState(() { d_navBgColor = c; d_contrast = con; })),
                _buildColorTile("Tab Bar (Selected)", d_botSelColor, (c, con) => setState(() { d_botSelColor = c; d_contrast = con; })),
                _buildColorTile("Tab Bar (Unselected)", d_botUnselColor, (c, con) => setState(() { d_botUnselColor = c; d_contrast = con; })),
              ],
            ),

            CupertinoListSection.insetGrouped(
              backgroundColor: theme.scaffoldBackgroundColor,
              header: const Text("Structural Accents"),
              children: [
                _buildColorTile("Dividers & Borders", d_dividerColor, (c, con) => setState(() { d_dividerColor = c; d_contrast = con; })),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}