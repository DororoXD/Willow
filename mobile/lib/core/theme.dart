import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WillowColors {
  static const forest = Color(0xFF1F3127);
  static const moss = Color(0xFF47594F);
  static const sage = Color(0xFF74877F);
  static const dew = Color(0xFF85BCD0);
  static const mintTop = Color(0xFFC6EDD3);
  static const mintMid = Color(0xFFA6E0C2);
  static const mintBottom = Color(0xFF76AF9B);

  static const frost = Color(0x9EFFFFFF);
  static const mintSoft = Color(0xFFD6F0E0);
  static const dewDeep = Color(0xFF4E8FA6);
  static const amber = Color(0xFFC98A3A);
  static const rose = Color(0xFFC8644E);
  static const onForest = Color(0xFFE3F3EA);

  static const leaf = moss;
  static const leafLight = mintSoft;
  static const bark = Color(0xFF8A6A50);
  static const water = dew;
  static const cream = mintTop;
  static const ink = forest;
  static const riskLow = Color(0xFF5E8E6C);
  static const riskModerate = amber;
  static const riskHigh = rose;

  static Color forRisk(String? level) => switch (level) {
        'high' => riskHigh,
        'moderate' => riskModerate,
        'low' => riskLow,
        _ => sage,
      };

  static Color forWorkloadFlag(String? flag) => switch (flag) {
        'red' => riskHigh,
        'amber' => riskModerate,
        'green' => riskLow,
        _ => Colors.transparent,
      };
}

class WillowTheme {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [WillowColors.mintTop, WillowColors.mintMid, WillowColors.mintBottom],
    stops: [0, 0.52, 1],
  );

  static ThemeData light() {
    final base = ThemeData(useMaterial3: true);
    final text = GoogleFonts.dmSansTextTheme(base.textTheme).apply(
      bodyColor: WillowColors.forest,
      displayColor: WillowColors.forest,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: WillowColors.forest,
      primary: WillowColors.forest,
      onPrimary: Colors.white,
      secondary: WillowColors.moss,
      surface: WillowColors.mintTop,
      onSurface: WillowColors.forest,
    );

    const stadium = StadiumBorder();

    return base.copyWith(
      colorScheme: scheme,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: WillowColors.forest,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: WillowColors.frost,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.7),
        contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        floatingLabelStyle: const TextStyle(color: WillowColors.moss),
        border: const UnderlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: const UnderlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: const UnderlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: WillowColors.forest,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: stadium,
          textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: WillowColors.forest,
          backgroundColor: Colors.white.withValues(alpha: 0.7),
          minimumSize: const Size.fromHeight(56),
          side: BorderSide.none,
          shape: stadium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: WillowColors.forest),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: WillowColors.forest,
        foregroundColor: Colors.white,
        shape: StadiumBorder(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.7),
        selectedColor: WillowColors.forest,
        secondarySelectedColor: WillowColors.forest,
        labelStyle: text.labelLarge?.copyWith(color: WillowColors.forest),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: Colors.white),
        checkmarkColor: Colors.white,
        side: BorderSide.none,
        shape: stadium,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: WillowColors.forest,
        inactiveTrackColor: Color(0x331F3127),
        thumbColor: WillowColors.forest,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: WillowColors.forest,
        linearTrackColor: Color(0x221F3127),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: const BorderSide(color: WillowColors.sage, width: 2),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? WillowColors.moss : Colors.transparent,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: WillowColors.mintTop),
      dialogTheme: const DialogThemeData(backgroundColor: WillowColors.mintTop),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: WillowColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}