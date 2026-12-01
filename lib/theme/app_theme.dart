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

  // --- BẢNG MÀU DARK MODE DỊU MẮT (SOFT MATTE FOREST DARK THEME - ANTI-GLARE) ---
  static Color getBgColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF121814) // Nền đen rêu trầm dịu mắt
        : creamBg;
  }

  static Color getCardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1B241E) // Thẻ xanh rêu trầm chống chói
        : cardSage;
  }

  static Color getInputColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF222D25) // Ô nhập liệu rêu mềm
        : inputSage;
  }

  static Color getHeaderColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF17211A)
        : headerGreen;
  }

  static Color getHeaderTitleColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFB2D8B7) // Chữ tiêu đề xanh lá mờ pastel dịu mắt
        : headerTitleGreen;
  }

  static Color getTextPrimaryColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFDCE3DD) // Chữ chính xám ngà dịu, tránh chói lóa
        : textPrimary;
  }

  static Color getTextSecondaryColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8FA394) // Chữ phụ xanh rêu xám nhẹ
        : textSecondary;
  }

  static Color getBrandGreen(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF6BA875) // Màu xanh rêu lá cây mịn lì (Matte Sage) không chói
        : darkGreen;
  }

  static Color getIncomeColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF48A974) // Thu nhập xanh ngọc bích dịu nhẹ
        : incomeGreen;
  }

  static Color getExpenseColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFCE5858) // Chi tiêu đỏ hồng đất dịu
        : expenseRed;
  }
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
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.dark,
        seedColor: const Color(0xFF6BA875),
        primary: const Color(0xFF6BA875),
        secondary: const Color(0xFF48A974),
        surface: const Color(0xFF1B241E),
      ),
      scaffoldBackgroundColor: const Color(0xFF121814),
      cardColor: const Color(0xFF1B241E),
      dialogTheme: const DialogThemeData(
        backgroundColor: Color(0xFF1B241E),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF17211A),
        foregroundColor: Color(0xFFB2D8B7),
        elevation: 0,
        centerTitle: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(const Color(0xFF6BA875)),
        trackColor: WidgetStateProperty.all(const Color(0xFF253629)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6BA875),
          foregroundColor: const Color(0xFF121814),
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
        backgroundColor: const Color(0xFF6BA875),
        contentTextStyle: const TextStyle(color: Color(0xFF121814), fontSize: 13, fontWeight: FontWeight.bold),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
