import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppColors {
  AppColors._();

  // Light palette
  static const Color bg = Color(0xFFF8FAFC);          // Slate 50
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF1F5F9); // Slate 100
  static const Color border = Color(0xFFE2E8F0);      // Slate 200
  static const Color borderStrong = Color(0xFFCBD5E1); // Slate 300

  static const Color textPrimary = Color(0xFF0F172A);  // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF64748B);    // Slate 500
  static const Color textLight = Color(0xFF94A3B8);    // Slate 400

  // Dark palette
  static const Color darkBg = Color(0xFF090E1A);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceSubtle = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF1F2937);
  static const Color darkBorderStrong = Color(0xFF334155);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Brand & semantic accents
  static const Color primary = Color(0xFF4F46E5);      // Indigo 600
  static const Color primaryDarkMode = Color(0xFF818CF8); // Indigo 400
  static const Color primaryHover = Color(0xFF4338CA); // Indigo 700
  static const Color primarySoft = Color(0xFFEEF2FF);  // Indigo 50

  static const Color success = Color(0xFF059669);      // Emerald 600
  static const Color successDarkMode = Color(0xFF34D399);
  static const Color successSoft = Color(0xFFECFDF5);  // Emerald 50
  static const Color warning = Color(0xFFD97706);      // Amber 600
  static const Color warningDarkMode = Color(0xFFFBBF24);
  static const Color warningSoft = Color(0xFFFFFBEB);  // Amber 50
  static const Color danger = Color(0xFFE11D48);       // Rose 600
  static const Color dangerDarkMode = Color(0xFFFB7185);
  static const Color dangerSoft = Color(0xFFFFF1F2);   // Rose 50
  static const Color info = Color(0xFF0284C7);         // Sky 600
  static const Color infoDarkMode = Color(0xFF38BDF8);
  static const Color infoSoft = Color(0xFFF0F9FF);     // Sky 50

  static const Color sidebarBg = Color(0xFF0F172A);    // Deep Slate
  static const Color sidebarBorder = Color(0xFF1E293B);
  static const Color sidebarText = Color(0xFFCBD5E1);
  static const Color sidebarActive = Color(0xFF4F46E5);
}

class AppAdaptiveColors {
  final bool isDark;
  const AppAdaptiveColors(this.isDark);

  Color get bg => isDark ? AppColors.darkBg : AppColors.bg;
  Color get surface => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get surfaceSubtle => isDark ? AppColors.darkSurfaceSubtle : AppColors.surfaceSubtle;
  Color get border => isDark ? AppColors.darkBorder : AppColors.border;
  Color get borderStrong => isDark ? AppColors.darkBorderStrong : AppColors.borderStrong;

  Color get textPrimary => isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  Color get textSecondary => isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get textMuted => isDark ? AppColors.darkTextMuted : AppColors.textMuted;
  Color get textLight => AppColors.textLight;

  Color get primary => isDark ? AppColors.primaryDarkMode : AppColors.primary;
  Color get primarySoft =>
      isDark ? const Color(0xFF312E81).withValues(alpha: 0.45) : AppColors.primarySoft;

  Color get success => isDark ? AppColors.successDarkMode : AppColors.success;
  Color get successSoft =>
      isDark ? const Color(0xFF064E3B).withValues(alpha: 0.45) : AppColors.successSoft;

  Color get warning => isDark ? AppColors.warningDarkMode : AppColors.warning;
  Color get warningSoft =>
      isDark ? const Color(0xFF78350F).withValues(alpha: 0.45) : AppColors.warningSoft;

  Color get danger => isDark ? AppColors.dangerDarkMode : AppColors.danger;
  Color get dangerSoft =>
      isDark ? const Color(0xFF881337).withValues(alpha: 0.45) : AppColors.dangerSoft;

  Color get info => isDark ? AppColors.infoDarkMode : AppColors.info;
  Color get infoSoft =>
      isDark ? const Color(0xFF0C4A6E).withValues(alpha: 0.45) : AppColors.infoSoft;
}

extension AppThemeColorsContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  AppAdaptiveColors get colors => AppAdaptiveColors(isDarkMode);
}

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static const _storageKey = 'mb_admin_theme_mode';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      if (saved == 'light') {
        _themeMode = ThemeMode.light;
      } else if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = mode == ThemeMode.light
          ? 'light'
          : (mode == ThemeMode.dark ? 'dark' : 'system');
      await prefs.setString(_storageKey, val);
    } catch (_) {}
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final interFont = GoogleFonts.inter().fontFamily;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.bg,
      fontFamily: interFont,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: Color(0xFF0F172A),
        surface: AppColors.surface,
        surfaceContainerLow: Color(0xFFF8FAFC),
        surfaceContainerHighest: Color(0xFFF1F5F9),
        outlineVariant: AppColors.border,
        error: AppColors.danger,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textMuted,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final interFont = GoogleFonts.inter().fontFamily;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      fontFamily: interFont,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryDarkMode,
        primaryContainer: Color(0xFF312E81),
        onPrimaryContainer: Color(0xFFE0E7FF),
        secondary: Color(0xFF818CF8),
        secondaryContainer: Color(0xFF1E293B),
        onSecondaryContainer: Color(0xFFE2E8F0),
        surface: AppColors.darkSurface,
        surfaceContainerLow: Color(0xFF0F172A),
        surfaceContainerHighest: Color(0xFF1E293B),
        outlineVariant: AppColors.darkBorderStrong,
        error: AppColors.dangerDarkMode,
        onPrimary: Color(0xFF090E1A),
        onSurface: AppColors.darkTextPrimary,
        onSurfaceVariant: AppColors.darkTextMuted,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.darkBorderStrong, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.darkBorderStrong),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.darkSurfaceSubtle,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.darkBorderStrong),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorderStrong,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceSubtle,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.darkTextMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.darkBorderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.darkBorderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryDarkMode, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.dangerDarkMode),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          backgroundColor: AppColors.darkSurfaceSubtle,
          side: const BorderSide(color: AppColors.darkBorderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

void showAppToast(BuildContext context, String message, {bool isError = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        width: 440,
        duration: Duration(seconds: isError ? 5 : 3),
      ),
    );
}
