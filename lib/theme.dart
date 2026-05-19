import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  const AppTheme._();

  static const Color background = Color(0xFFF9FAFB);
  static const Color primaryTeal = Color(0xFF008080);
  static const Color softGreen = Color(0xFFA7D7C5);
  static const Color secondaryTeal = Color(0xFF11999E);
  static const Color border = Color(0xFFE0E0E0);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSurface = Color(0xFFFEF2F2);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.light(
      primary: primaryTeal,
      onPrimary: Colors.white,
      secondary: secondaryTeal,
      surface: surface,
      error: danger,
    ),
    textTheme: GoogleFonts.interTextTheme().apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(
        color: textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryTeal,
      foregroundColor: Colors.white,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: surface,
      selectedItemColor: primaryTeal,
      unselectedItemColor: textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
  );

  static BoxDecoration cardDecoration({double radius = 18}) {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

// Compatibility layer for the existing screens while the app moves to AppTheme.
class VaultSyncTheme {
  const VaultSyncTheme._();

  static const Color primary = Color(0xFF006565);
  static const Color primaryContainer = AppTheme.primaryTeal;
  static const Color onPrimary = Colors.white;
  static const Color onPrimaryContainer = Color(0xFFE3FFFE);
  static const Color background = AppTheme.background;
  static const Color surface = AppTheme.surface;
  static const Color surfaceVariant = Color(0xFFDCE2F7);
  static const Color textPrimary = AppTheme.textPrimary;
  static const Color textSecondary = AppTheme.textSecondary;
  static const Color onBackground = Color(0xFF141B2B);
  static const Color successBg = Color(0xFFEBF7EE);
  static const Color errorText = AppTheme.danger;
  static const Color errorBg = AppTheme.dangerSurface;
  static const Color stableBg = Color(0xFFF3F4F6);
  static const Color border = AppTheme.border;
  static const Color secondaryContainer = AppTheme.softGreen;
  static const Color teal600 = AppTheme.secondaryTeal;
  static const Color fabShadow = Color(0x59008080);
  static const Color inverseGray = Color(0xFF293040);

  static BoxDecoration get cardDecoration => AppTheme.cardDecoration();

  static BoxDecoration get statsCardDecoration =>
      AppTheme.cardDecoration(radius: 14);

  static ThemeData get theme => AppTheme.light;
}
