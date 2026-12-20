import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  const AppColors._();

  static const Color background = Color(0xFFF5F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color subtleSurface = Color(0xFFF6F7F9);
  static const Color cardBorder = Color(0xFFECEEF2);

  static const Color charcoal = Color(0xFF1B1F24);
  static const Color lime = Color(0xFFB6F03C);
  static const Color limeSoft = Color(0xFFEEFBD1);

  static const Color textPrimary = Color(0xFF1B1F24);
  static const Color textSecondary = Color(0xFF59606B);

  // Semantic budget status tokens (verified >= 4.5:1 WCAG AA contrast).
  static const Color amanBg = Color(0xFFEEFBD1);
  static const Color amanText = Color(0xFF3F6212);
  static const Color amanBar = Color(0xFF99D91F);

  static const Color hampirBg = Color(0xFFFFF4DF);
  static const Color hampirText = Color(0xFFB45309);
  static const Color hampirBar = Color(0xFFF5A623);

  static const Color melebihiBg = Color(0xFFFDE8E8);
  static const Color melebihiText = Color(0xFFB91C1C);
  static const Color melebihiBar = Color(0xFFF05252);

  static const Color infoBg = Color(0xFFEEF7FF);
  static const Color infoBorder = Color(0xFFD6EAFF);
  static const Color infoText = Color(0xFF1D4ED8);

  static const Color pastelPink = Color(0xFFFF9EE8);
  static const Color pastelBlue = Color(0xFF5EC8FF);
  static const Color pastelPeach = Color(0xFFFFC599);
  static const Color pastelLime = Color(0xFFB6F03C);
  static const Color pastelSlate = Color(0xFFD9DCE2);

  static const List<Color> categoryPalette = [
    pastelPeach,
    pastelPink,
    pastelBlue,
    pastelLime,
    pastelSlate,
    Color(0xFFC4B5FD),
  ];

  static Color softTint(Color color) {
    final value = color.toARGB32();
    if (value == pastelPink.toARGB32()) return const Color(0xFFFCEAF7);
    if (value == pastelBlue.toARGB32()) return const Color(0xFFE6F5FF);
    if (value == pastelPeach.toARGB32()) return const Color(0xFFFEF0E4);
    if (value == pastelLime.toARGB32()) return const Color(0xFFEEFBD1);
    if (value == pastelSlate.toARGB32()) return const Color(0xFFEEF0F4);
    return Color.alphaBlend(color.withValues(alpha: 0.22), surface);
  }

  static Color iconOnPastel(Color color) {
    final value = color.toARGB32();
    if (value == pastelPink.toARGB32()) return const Color(0xFF9D174D);
    if (value == pastelBlue.toARGB32()) return const Color(0xFF0369A1);
    if (value == pastelPeach.toARGB32()) return const Color(0xFF9A3412);
    if (value == pastelLime.toARGB32()) return const Color(0xFF3F6212);
    if (value == pastelSlate.toARGB32()) return const Color(0xFF475569);
    return charcoal;
  }
}

class AppIcons {
  const AppIcons._();

  static const Map<String, IconData> categoryIcons = {
    'restaurant': Icons.ramen_dining_outlined,
    'sports_esports': Icons.sports_esports_outlined,
    'directions_bike': Icons.pedal_bike_rounded,
    'shopping_bag': Icons.shopping_bag_outlined,
    'receipt_long': Icons.receipt_long_outlined,
    'more_horiz': Icons.more_horiz_rounded,
    'payments': Icons.download_rounded,
    'savings': Icons.savings_outlined,
    'local_cafe': Icons.local_cafe_outlined,
    'directions_car': Icons.directions_car_outlined,
    'school': Icons.school_outlined,
    'medical_services': Icons.medical_services_outlined,
    'home': Icons.home_outlined,
    'flight': Icons.flight_outlined,
    'cloud': Icons.cloud_outlined,
  };

  static const Map<String, String> categoryIconLabels = {
    'restaurant': 'Makan',
    'sports_esports': 'Hiburan',
    'directions_bike': 'Transport',
    'shopping_bag': 'Belanja',
    'receipt_long': 'Tagihan',
    'local_cafe': 'Kopi',
    'directions_car': 'Mobil',
    'school': 'Kuliah',
    'medical_services': 'Kesehatan',
    'home': 'Rumah',
    'cloud': 'Langganan',
    'payments': 'Gaji',
    'savings': 'Tabungan',
    'more_horiz': 'Lainnya',
  };

  static IconData fromName(String name) {
    return categoryIcons[name] ?? Icons.category_outlined;
  }
}

class AppTheme {
  const AppTheme._();

  static const TextStyle pageTitleStyle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle sectionTitleStyle = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  // Static cards stay flat with a 1px border; shadow is reserved for floating chrome.
  static BoxDecoration bentoCard({
    Color color = AppColors.surface,
    double radius = 22,
    Color borderColor = AppColors.cardBorder,
    bool elevated = false,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: elevated
          ? [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.08),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ]
          : const [],
    );
  }

  static ThemeData buildTheme() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.charcoal,
        onPrimary: Colors.white,
        secondary: AppColors.lime,
        onSecondary: AppColors.charcoal,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.melebihiText,
        onError: Colors.white,
      ),
      textTheme: baseText.copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
          color: AppColors.textPrimary,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          color: AppColors.textPrimary,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.charcoal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.melebihiBar, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.charcoal,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.cardBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.charcoal,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
