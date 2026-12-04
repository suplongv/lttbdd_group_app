import 'package:flutter/material.dart';

/// Bảng màu & Design Tokens thống nhất cho toàn bộ ứng dụng Save For You
class AppColors {
  AppColors._();

  // Nền chính Light Mode
  static const Color creamBg = Color(0xFFF8FAF7);
  static const Color headerGreen = Color(0xFF92C58E);
  static const Color headerTitleGreen = Color(0xFF223B20);

  // Màu thương hiệu chủ đạo (Xanh rừng)
  static const Color darkGreen = Color(0xFF223B20);
  static const Color cardSage = Color(0xFFDFE5DE);
  static const Color inputSage = Color(0xFFDDE3DC);

  // Màu chữ & Trạng thái Light Mode
  static const Color textPrimary = Color(0xFF25352A);
  static const Color textSecondary = Color(0xFF5F6B62);
  static const Color textMuted = Color(0xFF8B948D);
  static const Color expenseRed = Color(0xFFE03E3E);
  static const Color incomeBlue = Color(0xFF2B6CE6);
  static const Color incomeGreen = Color(0xFF2E8B57);
  static const Color dividerColor = Color(0xFFC8CFC7);

  // --- BẢNG MÀU DARK MODE (tông xanh lá / emerald hiện đại, dịu mắt) ---
  /// Nền chính (scaffold): đen xám chì ánh xanh nhẹ
  static const Color darkBg = Color(0xFF121413);

  /// Nền thẻ (card / surface): xám rêu đậm cao cấp
  static const Color darkCard = Color(0xFF1E2320);

  /// Nền ô nhập / ô phụ nằm trên thẻ (sáng hơn card một bậc)
  static const Color darkInput = Color(0xFF272D29);

  /// Viền / divider trên nền tối
  static const Color darkBorder = Color(0xFF2E3530);

  /// Màu nhấn thương hiệu (primary / accent): xanh lá sáng
  static const Color darkAccent = Color(0xFF4ADE80);

  /// Biến thể đậm hơn của màu nhấn (dùng cho gradient / trạng thái nhấn)
  static const Color darkAccentDeep = Color(0xFF22C55E);

  /// Chữ chính: trắng ngà dịu mắt
  static const Color darkTextPrimary = Color(0xFFF1F5F9);

  /// Chữ phụ / nhãn: xám sáng vừa phải
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  /// Số âm (chi tiêu): đỏ san hô
  static const Color darkExpense = Color(0xFFF87171);

  /// Số dương (thu nhập): xanh lá sáng
  static const Color darkIncome = Color(0xFF4ADE80);

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color getBgColor(BuildContext context) =>
      _isDark(context) ? darkBg : creamBg;

  static Color getCardColor(BuildContext context) =>
      _isDark(context) ? darkCard : cardSage;

  static Color getInputColor(BuildContext context) =>
      _isDark(context) ? darkInput : inputSage;

  static Color getBorderColor(BuildContext context) =>
      _isDark(context) ? darkBorder : const Color(0xFFEEEEEE);

  static Color getDividerColor(BuildContext context) =>
      _isDark(context) ? darkBorder : dividerColor;

  static Color getHeaderColor(BuildContext context) =>
      _isDark(context) ? darkCard : headerGreen;

  static Color getHeaderTitleColor(BuildContext context) =>
      _isDark(context) ? darkTextPrimary : headerTitleGreen;

  static Color getTextPrimaryColor(BuildContext context) =>
      _isDark(context) ? darkTextPrimary : textPrimary;

  static Color getTextSecondaryColor(BuildContext context) =>
      _isDark(context) ? darkTextSecondary : textSecondary;

  static Color getTextMutedColor(BuildContext context) =>
      _isDark(context) ? darkTextSecondary : textMuted;

  static Color getBrandGreen(BuildContext context) =>
      _isDark(context) ? darkAccent : darkGreen;

  /// Màu chữ/icon đặt trên nền màu thương hiệu.
  /// Dark mode: nền xanh sáng -> chữ tối để đủ tương phản.
  static Color getOnBrandColor(BuildContext context) =>
      _isDark(context) ? darkBg : Colors.white;

  static Color getIncomeColor(BuildContext context) =>
      _isDark(context) ? darkIncome : incomeGreen;

  static Color getExpenseColor(BuildContext context) =>
      _isDark(context) ? darkExpense : expenseRed;
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF223B20),
        primary: const Color(0xFF223B20),
        secondary: const Color(0xFFD6E6B8),
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8FAF7),
      cardColor: AppColors.cardSage,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF223B20),
        elevation: 0,
        centerTitle: false,
      ),
    );
  }

  static ThemeData get darkTheme {
    const bg = AppColors.darkBg;
    const card = AppColors.darkCard;
    const accent = AppColors.darkAccent;
    const textP = AppColors.darkTextPrimary;
    const textS = AppColors.darkTextSecondary;

    final scheme = ColorScheme.fromSeed(
      brightness: Brightness.dark,
      seedColor: accent,
    ).copyWith(
      primary: accent,
      onPrimary: bg,
      secondary: AppColors.darkAccentDeep,
      onSecondary: bg,
      surface: card,
      onSurface: textP,
      onSurfaceVariant: textS,
      surfaceContainerHighest: AppColors.darkInput,
      surfaceContainerHigh: AppColors.darkInput,
      surfaceContainer: card,
      surfaceContainerLow: card,
      surfaceContainerLowest: bg,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorder,
      error: AppColors.darkExpense,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      cardColor: card,
      dividerColor: AppColors.darkBorder,
      textTheme: base.textTheme.apply(bodyColor: textP, displayColor: textP),
      iconTheme: const IconThemeData(color: textP),
      cardTheme: const CardThemeData(color: card, surfaceTintColor: Colors.transparent),
      dividerTheme: const DividerThemeData(color: AppColors.darkBorder),
      dialogTheme: const DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textP,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      bottomAppBarTheme: const BottomAppBarThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: bg,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkInput,
        labelStyle: const TextStyle(color: textS),
        hintStyle: const TextStyle(color: textS),
        prefixIconColor: textS,
        suffixIconColor: textS,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent, width: 1.6),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: card,
        selectedColor: accent,
        side: const BorderSide(color: AppColors.darkBorder),
        labelStyle: const TextStyle(color: textP),
        secondaryLabelStyle: const TextStyle(color: bg),
        checkmarkColor: bg,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? bg : textS,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : AppColors.darkInput,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : AppColors.darkBorder,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: AppColors.darkInput,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: bg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: accent,
        contentTextStyle: const TextStyle(
          color: bg,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
