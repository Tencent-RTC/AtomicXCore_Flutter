import 'package:flutter/material.dart';

import 'example_symbol.dart';

const accent = Color(0xff285baa);
const groupedBackground = Color(0xfff4f6fa);

const secondaryLabel = Color(0xff495769);
const formLabelStyle = TextStyle(fontSize: 15, color: secondaryLabel);

ThemeData exampleTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: accent).copyWith(
    primary: accent,
    surface: Colors.white,
    primaryContainer: const Color(0xffe6edf9),
    secondaryContainer: const Color(0xffdce5f7),
    onSecondaryContainer: accent,
    onSurface: Colors.black,
    onSurfaceVariant: secondaryLabel,
  );
  return ThemeData(
    colorScheme: scheme,
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const SymbolIcon(ExampleSymbol.back, size: 20),
    ),
    scaffoldBackgroundColor: Colors.white,
    dividerTheme: const DividerThemeData(color: Color(0x303c3c43)),
    visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      toolbarHeight: 56,
      titleSpacing: 4,
      iconTheme: IconThemeData(color: Colors.black),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      backgroundColor: groupedBackground,
      titleTextStyle: TextStyle(
        color: Color(0xff202c42),
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      hintStyle: const TextStyle(color: Color(0xff65758b)),
      constraints: const BoxConstraints(minHeight: 44),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xffd1d1d6)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xffd1d1d6)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
  );
}
