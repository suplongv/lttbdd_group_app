import 'package:flutter/material.dart';

/// Bảng màu & Design Tokens thống nhất cho toàn bộ ứng dụng Save For You
class AppColors {
  AppColors._();

  // Nền chính Light Mode
  static const Color welcomeBg = Color(0xFFCEE2A3); // Xanh cốm nhạt màn hình Welcome
  static const Color creamBg = Color(0xFFF7FAEC); // Nền kem ngà chính của app
  static const Color headerGreen = Color(0xFF92C58E); // Header xanh lá pastel
  static const Color headerTitleGreen = Color(0xFF4E744B); // Chữ tiêu đề trên nền headerGreen

  // Màu thương hiệu chủ đạo (Xanh rừng đậm)
  static const Color darkGreen = Color(0xFF293B2F);
  static const Color darkGreenAlt = Color(0xFF33483A);
  static const Color greetingGreen = Color(0xFF538B67);

  // Thẻ & Ô nhập liệu
  static const Color cardSage = Color(0xFFDFE5DE);
  static const Color inputSage = Color(0xFFDDE3DC);
  static const Color authInputFill = Color(0xFFEFF2EB);
  static const Color authInputBorder = Color(0xFF6B766D);
  static const Color headerCircleBtn = Color(0xFFDDE4DA);

  // Thanh chọn ngày & Lịch
  static const Color datePillBg = Color(0xFFE7ECBF);
  static const Color datePillText = Color(0xFF8C7E42);
  static const Color budgetGoldText = Color(0xFF9B8440);
  static const Color calendarBg = Color(0xFFE9EFD5);
  static const Color calendarHeaderBg = Color(0xFFD5D9B8);
  static const Color calendarSelected = Color(0xFFC8CB9F);
  static const Color inlineCalendarBg = Color(0xFFD4DCD3);
  static const Color inlineCalendarSelected = Color(0xFF9BD66E);
  static const Color summaryBoxBg = Color(0xFFF7F3E9);

  // Thanh điều hướng dưới (Bottom Navigation Bar)
  static const Color navBarBg = Color(0xFFEBE5DA);
  static const Color navActiveCircle = Color(0xFFF6F4EC);
  static const Color navBorder = Color(0xFFDDD6C9);

  // Màu chữ & Trạng thái
  static const Color textPrimary = Color(0xFF25352A);
  static const Color textSecondary = Color(0xFF5F6B62);
  static const Color textMuted = Color(0xFF8B948D);
  static const Color expenseRed = Color(0xFFE03E3E);
  static const Color incomeBlue = Color(0xFF2B6CE6);
  static const Color incomeGreen = Color(0xFF2E8B57);
  static const Color dividerColor = Color(0xFFC8CFC7);

  // --- BẢNG MÀU DARK MODE PHONG PHÚ RỰC RỠ & ĐA DẠNG SẮC THÁI ---
  static Color getBgColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF131B15) // Nền rêu đen phong cách
        : creamBg;
  }

  static Color getCardColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1E2B21) // Thẻ xanh rừng đậm nổi bật
        : cardSage;
  }

  static Color getInputColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF26372B) // Ô nhập liệu xanh rêu nổi bật
        : inputSage;
  }

  static Color getHeaderColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF18261B) // Header xanh lá đậm hài hòa
        : headerGreen;
  }

  static Color getHeaderTitleColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFA7F3D0) // Chữ tiêu đề xanh ngọc bạc hà rực rỡ
        : headerTitleGreen;
  }

  static Color getTextPrimaryColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFE5ECE6) // Chữ chính sáng rõ nét
        : textPrimary;
  }

  static Color getTextSecondaryColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF9CB2A1) // Chữ phụ xanh xám dịu
        : textSecondary;
  }

  static Color getBrandGreen(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF4ADE80) // Màu xanh lá neon-mint rực rỡ nổi bật
        : darkGreen;
  }

  static Color getDatePillBg(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF2E391F) // Khung chọn ngày màu Vàng Rêu ấm
        : datePillBg;
  }

  static Color getDatePillText(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFF59E0B) // Chữ Vàng Hoàng Kim rực rỡ
        : datePillText;
  }

  static Color getIncomeColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF34D399) // Thu nhập Xanh Ngọc Lục Bảo tươi sáng
        : incomeGreen;
  }

  static Color getExpenseColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFF6B6B) // Chi tiêu Đỏ San Hô rực rỡ
        : expenseRed;
  }

  static Color getGreetingColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF6EE7B7) // Lời chào Xanh Bạc Hà ngọc bích
        : greetingGreen;
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.darkGreen,
        primary: AppColors.darkGreen,
        secondary: AppColors.headerGreen,
        surface: AppColors.creamBg,
      ),
      scaffoldBackgroundColor: AppColors.creamBg,
      cardColor: AppColors.cardSage,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.headerGreen,
        foregroundColor: AppColors.headerTitleGreen,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.headerTitleGreen,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkGreen,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.dark,
        seedColor: const Color(0xFF4ADE80),
        primary: const Color(0xFF4ADE80),
        secondary: const Color(0xFF34D399),
        surface: const Color(0xFF1E2B21),
      ),
      scaffoldBackgroundColor: const Color(0xFF131B15),
      cardColor: const Color(0xFF1E2B21),
      dialogTheme: const DialogThemeData(
        backgroundColor: Color(0xFF1E2B21),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF18261B),
        foregroundColor: Color(0xFFA7F3D0),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Color(0xFFA7F3D0),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(const Color(0xFF4ADE80)),
        trackColor: WidgetStateProperty.all(const Color(0xFF22442B)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4ADE80),
          foregroundColor: const Color(0xFF131B15),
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
        backgroundColor: const Color(0xFF4ADE80),
        contentTextStyle: const TextStyle(color: Color(0xFF131B15), fontSize: 13, fontWeight: FontWeight.bold),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
