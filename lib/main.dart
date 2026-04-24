import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tipian/firebase_options.dart';
import 'package:tipian/pages/video.dart';

/// Global theme-mode notifier.
///
/// Declared at library scope so any widget (e.g. ProfilePage) can write to it
/// and the root [MainApp] rebuilds reactively without an external state
/// management package.
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(
  ThemeMode.light,
);

// Brand constants used in both themes.
const _kBrand = Color(0xFFFFC50D);
const _kBrandDark = Color(0xFFE6AE00);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: _lightTheme(),
          darkTheme: _darkTheme(),
          home: const Scaffold(body: Center(child: VideoSplashScreen())),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Light theme
// ---------------------------------------------------------------------------

ThemeData _lightTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: _kBrand,
    brightness: Brightness.light,
    primary: _kBrand,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: const Color(0xFF1A1A2E),
    surfaceContainerHighest: const Color(0xFFF7F7F9),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    fontFamily: 'Poppins',
    scaffoldBackgroundColor: const Color(0xFFF7F7F9),
    cardColor: Colors.white,
    dividerColor: Colors.grey.shade200,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF1A1A2E),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      modalBackgroundColor: Colors.white,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? _kBrand : Colors.grey,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? _kBrand.withAlpha(100)
            : Colors.grey.shade300,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Dark theme
// ---------------------------------------------------------------------------
//
// Design rationale
// ─────────────────
// • Background #0F0F1A  — deepest layer; avoids pure black (reduces OLED
//   halo and matches Material dark baseline of #121212 shifted slightly
//   towards the brand's indigo undertone for coherence).
// • Surface #1C1C2E    — default card elevation (+1 dp equivalent).
// • Elevated #252540   — dialogs / sheets (+4 dp equivalent).
// • Brand yellow retained at full saturation: it achieves ≥ 4.5:1 WCAG AA
//   contrast against all dark surfaces above.
// • Text: #E8E8F0 primary (not pure white — avoids eye strain per
//   Apple HIG § Dark Mode and Material Design dark theme guidance).
// ---------------------------------------------------------------------------

ThemeData _darkTheme() {
  const bg = Color(0xFF0F0F1A);
  const surface = Color(0xFF1C1C2E);
  const elevated = Color(0xFF252540);
  const textPrimary = Color(0xFFE8E8F0);
  const textSecondary = Color(0xFF9A9AAF);

  final base = ColorScheme.fromSeed(
    seedColor: _kBrand,
    brightness: Brightness.dark,
    primary: _kBrand,
    onPrimary: const Color(0xFF1A1A2E),
    surface: surface,
    onSurface: textPrimary,
    surfaceContainerHighest: elevated,
    outline: const Color(0xFF3A3A5C),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    fontFamily: 'Poppins',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    cardColor: surface,
    dividerColor: const Color(0xFF2E2E50),
    // ── AppBar ──────────────────────────────────────────────────────────────
    appBarTheme: const AppBarTheme(
      backgroundColor: surface,
      foregroundColor: textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
    ),
    // ── Bottom nav ──────────────────────────────────────────────────────────
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: surface,
    ),
    // ── Inputs ──────────────────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: elevated,
      hintStyle: const TextStyle(color: textSecondary),
      labelStyle: const TextStyle(color: textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _kBrand, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
    ),
    // ── Dialog ──────────────────────────────────────────────────────────────
    dialogTheme: DialogThemeData(
      backgroundColor: elevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
        color: textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        fontFamily: 'Poppins',
      ),
      contentTextStyle: const TextStyle(
        color: textSecondary,
        fontFamily: 'Poppins',
      ),
    ),
    // ── Bottom sheet ─────────────────────────────────────────────────────────
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: elevated,
      modalBackgroundColor: elevated,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Color(0xAA000000),
    ),
    // ── SnackBar ─────────────────────────────────────────────────────────────
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF2E2E50),
      contentTextStyle: const TextStyle(
        color: textPrimary,
        fontFamily: 'Poppins',
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    // ── Popup / context menu ─────────────────────────────────────────────────
    popupMenuTheme: PopupMenuThemeData(
      color: elevated,
      textStyle: const TextStyle(color: textPrimary, fontFamily: 'Poppins'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    // ── ListTile ─────────────────────────────────────────────────────────────
    listTileTheme: const ListTileThemeData(
      textColor: textPrimary,
      iconColor: textSecondary,
    ),
    // ── Switch ───────────────────────────────────────────────────────────────
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? _kBrand : textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? _kBrand.withAlpha(100)
            : const Color(0xFF3A3A5C),
      ),
    ),
    // ── Icon ────────────────────────────────────────────────────────────────
    iconTheme: const IconThemeData(color: textPrimary),
    // ── Text ────────────────────────────────────────────────────────────────
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: textPrimary),
      bodyMedium: TextStyle(color: textPrimary),
      bodySmall: TextStyle(color: textSecondary),
      titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(color: textPrimary),
      labelLarge: TextStyle(color: textPrimary),
    ),
    // ── ElevatedButton ───────────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _kBrand,
        foregroundColor: const Color(0xFF1A1A2E),
        disabledBackgroundColor: const Color(0xFF3A3A5C),
        disabledForegroundColor: textSecondary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    // ── OutlinedButton ───────────────────────────────────────────────────────
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF41A0EB),
        side: const BorderSide(color: Color(0xFF41A0EB)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    // ── TextButton ───────────────────────────────────────────────────────────
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: const Color(0xFF41A0EB)),
    ),
    // ── Divider ─────────────────────────────────────────────────────────────
    dividerTheme: const DividerThemeData(color: Color(0xFF2E2E50)),
    // ── Chip ────────────────────────────────────────────────────────────────
    chipTheme: const ChipThemeData(
      backgroundColor: Color(0xFF252540),
      labelStyle: TextStyle(color: textPrimary),
    ),
    // ── FloatingActionButton ─────────────────────────────────────────────────
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _kBrand,
      foregroundColor: Color(0xFF1A1A2E),
    ),
    // ── CircularProgressIndicator ────────────────────────────────────────────
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: _kBrand),
  );
}
