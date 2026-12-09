import 'package:flutter/material.dart';

/// Renkler `Design-png/image.png` örneğinden.
const kBg = Color(0xFFFFFFFF);
const kBorder = Color(0xFFE5E7EB);
const kText = Color(0xFF111827);
const kGrey = Color(0xFF6B7280);
const kNavy = Color(0xFF0B1533);
const kBlue = Color(0xFF2563EB);
const kIconBg = Color(0xFFF3F4F6);
const kCardRadius = 16.0;
const kButtonRadius = 12.0;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kBlue).copyWith(
    primary: kNavy,
    onPrimary: Colors.white,
    secondary: kBlue,
    surface: kBg,
    onSurface: kText,
    outline: kBorder,
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(kButtonRadius));
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(kButtonRadius),
    borderSide: const BorderSide(color: kBorder),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      foregroundColor: kText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: kBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: const BorderSide(color: kBorder),
      ),
      margin: EdgeInsets.zero,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      showDragHandle: true,
    ),
    dividerTheme: const DividerThemeData(color: kBorder, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: kBlue)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kText,
        side: const BorderSide(color: kBorder),
        shape: buttonShape,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: kNavy,
        selectedForegroundColor: Colors.white,
        side: const BorderSide(color: kBorder),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kButtonRadius)),
      side: const BorderSide(color: kBorder),
      selectedColor: kNavy,
      secondarySelectedColor: kNavy,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kBg,
      hintStyle: const TextStyle(color: kGrey),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: kBlue)),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: kText,
      subtitleTextStyle: TextStyle(color: kGrey, fontSize: 13),
    ),
  );
}
