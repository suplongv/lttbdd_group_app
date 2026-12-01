import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/expense_provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_icon_badge.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Danh sách 60+ Màu sắc rực rỡ đa dạng tông độ từ thư viện Flutter Material
  static const List<Color> _categoryColors = [
    // Đỏ & Hồng
    Color(0xFFE53935), Color(0xFFD94B5A), Color(0xFFEF5350), Color(0xFFF44336),
    Color(0xFFEC407A), Color(0xFFE91E63), Color(0xFFD81B60), Color(0xFFC2185B),

    // Tím & Chàm
    Color(0xFFAB47BC), Color(0xFF9C27B0), Color(0xFF8E24AA), Color(0xFF7B1FA2),
    Color(0xFF7E57C2), Color(0xFF673AB7), Color(0xFF5E35B1), Color(0xFF512DA8),

    // Xanh Dương & Băng
    Color(0xFF5C6BC0), Color(0xFF3F51B5), Color(0xFF303F9F), Color(0xFF1A237E),
    Color(0xFF42A5F5), Color(0xFF2196F3), Color(0xFF1E88E5), Color(0xFF1565C0),
    Color(0xFF26C6DA), Color(0xFF00BCD4), Color(0xFF00ACC1), Color(0xFF00838F),

    // Xanh Lá & Ngọc Bích
    Color(0xFF26A69A), Color(0xFF009688), Color(0xFF00796B), Color(0xFF004D40),
    Color(0xFF66BB6A), Color(0xFF4CAF50), Color(0xFF43A047), Color(0xFF2E7D32),
    Color(0xFF9CCC65), Color(0xFF8BC34A), Color(0xFF7CB342), Color(0xFF558B2F),

    // Vàng, Cam & Hổ Phách
    Color(0xFFD99B26), Color(0xFFFFEB3B), Color(0xFFFDD835), Color(0xFFF57F17),
    Color(0xFFFFCA28), Color(0xFFFFC107), Color(0xFFFFB300), Color(0xFFFF8F00),
    Color(0xFFFFA726), Color(0xFFFF9800), Color(0xFFFB8C00), Color(0xFFEF6C00),
    Color(0xFFFF7043), Color(0xFFFF5722), Color(0xFFF4511E), Color(0xFFD84315),

    // Nâu, Xám & Rừng
    Color(0xFF8D6E63), Color(0xFF795548), Color(0xFF6D4C41), Color(0xFF4E342E),
    Color(0xFF78909C), Color(0xFF607D8B), Color(0xFF546E7A), Color(0xFF37474F),
    Color(0xFF9E9E9E), Color(0xFF757575), Color(0xFF616161), Color(0xFF293B2F),
  ];

  // Danh sách 34+ Icon chuẩn từ thư viện Material Flutter
  static const List<Map<String, dynamic>> _iconSpecs = [
    {'name': 'restaurant', 'icon': Icons.restaurant_rounded, 'label': 'Ăn uống'},
    {'name': 'daily', 'icon': Icons.account_balance_wallet_outlined, 'label': 'Hàng ngày'},
    {'name': 'clothes', 'icon': Icons.checkroom_outlined, 'label': 'Quần áo'},
    {'name': 'cosmetics', 'icon': Icons.spa_outlined, 'label': 'Mỹ phẩm'},
    {'name': 'social', 'icon': Icons.wine_bar_outlined, 'label': 'Giao lưu'},
    {'name': 'health', 'icon': Icons.local_hospital_outlined, 'label': 'Y tế'},
    {'name': 'education', 'icon': Icons.school_outlined, 'label': 'Giáo dục'},
    {'name': 'utilities', 'icon': Icons.receipt_long_outlined, 'label': 'Tiện ích'},
    {'name': 'transport', 'icon': Icons.directions_transit_outlined, 'label': 'Đi lại'},
    {'name': 'telecom', 'icon': Icons.phone_in_talk_outlined, 'label': 'Liên lạc'},
    {'name': 'housing', 'icon': Icons.home_outlined, 'label': 'Nhà cửa'},
    {'name': 'salary', 'icon': Icons.payments_outlined, 'label': 'Tiền lương'},
    {'name': 'allowance', 'icon': Icons.savings_outlined, 'label': 'Phụ cấp'},
    {'name': 'bonus', 'icon': Icons.card_giftcard_outlined, 'label': 'Thưởng'},
    {'name': 'side_income', 'icon': Icons.monetization_on_outlined, 'label': 'Thu nhập phụ'},
    {'name': 'investment', 'icon': Icons.trending_up_rounded, 'label': 'Đầu tư'},
    {'name': 'cafe', 'icon': Icons.local_cafe_rounded, 'label': 'Cà phê'},
    {'name': 'fastfood', 'icon': Icons.fastfood_rounded, 'label': 'Đồ ăn nhanh'},
    {'name': 'cake', 'icon': Icons.cake_rounded, 'label': 'Bánh sinh nhật'},
    {'name': 'esports', 'icon': Icons.sports_esports_rounded, 'label': 'Chơi Game'},
    {'name': 'movie', 'icon': Icons.movie_creation_rounded, 'label': 'Xem phim'},
    {'name': 'car', 'icon': Icons.directions_car_rounded, 'label': 'Ô tô'},
    {'name': 'two_wheeler', 'icon': Icons.two_wheeler_rounded, 'label': 'Xe máy'},
    {'name': 'flight', 'icon': Icons.flight_takeoff_rounded, 'label': 'Máy bay'},
    {'name': 'shopping_bag', 'icon': Icons.shopping_bag_rounded, 'label': 'Mua sắm'},
    {'name': 'pets', 'icon': Icons.pets_rounded, 'label': 'Thú cưng'},
    {'name': 'electricity', 'icon': Icons.electric_bolt_rounded, 'label': 'Điện'},
    {'name': 'water', 'icon': Icons.water_drop_rounded, 'label': 'Nước'},
    {'name': 'wifi', 'icon': Icons.wifi_rounded, 'label': 'Internet'},
    {'name': 'book', 'icon': Icons.menu_book_rounded, 'label': 'Sách vở'},
    {'name': 'work', 'icon': Icons.work_rounded, 'label': 'Công việc'},
    {'name': 'laptop', 'icon': Icons.laptop_mac_rounded, 'label': 'Thiết bị'},
    {'name': 'fitness', 'icon': Icons.fitness_center_rounded, 'label': 'Thể thao'},
    {'name': 'stars', 'icon': Icons.auto_awesome_rounded, 'label': 'Đặc biệt'},
  ];

  void _showAddCategoryDialog(BuildContext context, ExpenseProvider expenseProvider) {
    final nameCtrl = TextEditingController();
    TransactionType selectedType = TransactionType.expense;
    Color selectedColor = _categoryColors[0];
    String selectedIconName = 'restaurant';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final dlgBg = isDark ? const Color(0xFF1C261F) : AppColors.creamBg;
          final inputBg = isDark ? const Color(0xFF253329) : AppColors.inputSage;
          final primaryG = isDark ? const Color(0xFF82C485) : AppColors.darkGreen;

          final previewCategory = ExpenseCategory(
            id: 'preview',
            name: nameCtrl.text.trim().isEmpty ? 'Tên danh mục' : nameCtrl.text.trim(),
            iconName: selectedIconName,
            color: selectedColor,
            type: selectedType,
          );

          return AlertDialog(
            backgroundColor: dlgBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(
              'Thêm danh mục mới',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.darkGreen,
              ),
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width * 0.88,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Xem trước danh mục (Live Preview)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF233027) : AppColors.cardSage,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CategoryIconBadge(category: previewCategory, size: 42),
                            const SizedBox(width: 12),
                            Text(
                              previewCategory.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.getTextPrimaryColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Tên danh mục
                    const Text('Tên danh mục:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Ví dụ: Nuôi thú cưng, Game, Sách...',
                        filled: true,
                        fillColor: inputBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Loại danh mục
                    const Text('Loại danh mục:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Chi tiêu'),
                            selected: selectedType == TransactionType.expense,
                            selectedColor: primaryG,
                            labelStyle: TextStyle(
                              color: selectedType == TransactionType.expense ? Colors.white : AppColors.getTextPrimaryColor(context),
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setDialogState(() => selectedType = TransactionType.expense);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Thu nhập'),
                            selected: selectedType == TransactionType.income,
                            selectedColor: primaryG,
                            labelStyle: TextStyle(
                              color: selectedType == TransactionType.income ? Colors.white : AppColors.getTextPrimaryColor(context),
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setDialogState(() => selectedType = TransactionType.income);
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Chọn Icon từ thư viện Material Flutter (34+ icons)
                    const Text('Chọn Biểu tượng (Icon):', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 110,
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _iconSpecs.length,
                        itemBuilder: (context, index) {
                          final spec = _iconSpecs[index];
                          final iconName = spec['name'] as String;
                          final iconData = spec['icon'] as IconData;
                          final isSelected = selectedIconName == iconName;

                          return GestureDetector(
                            onTap: () => setDialogState(() => selectedIconName = iconName),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? primaryG : inputBg,
                                shape: BoxShape.circle,
                                border: isSelected ? Border.all(color: primaryG, width: 2) : null,
                              ),
                              child: Icon(
                                iconData,
                                size: 20,
                                color: isSelected ? Colors.white : AppColors.getTextPrimaryColor(context),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Chọn Bảng màu đa dạng (60+ màu)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Chọn Màu đại diện:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text('${_categoryColors.length} màu sắc', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 130,
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _categoryColors.length,
                        itemBuilder: (context, index) {
                          final color = _categoryColors[index];
                          final isSelected = selectedColor == color;

                          return GestureDetector(
                            onTap: () => setDialogState(() => selectedColor = color),
                            child: Container(
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: isSelected ? Border.all(color: primaryG, width: 3) : null,
                              ),
                              child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;

                  final newCategory = ExpenseCategory(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    iconName: selectedIconName,
                    color: selectedColor,
                    type: selectedType,
                  );

                  expenseProvider.addCustomCategory(newCategory);
                  Navigator.pop(ctx);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Đã thêm danh mục "$name"'),
                      backgroundColor: primaryG,
                    ),
                  );
                },
                child: const Text('Thêm danh mục'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = AppColors.getBgColor(context);
    final cardColor = AppColors.getCardColor(context);
    final headerColor = AppColors.getHeaderColor(context);
    final headerTitleColor = AppColors.getHeaderTitleColor(context);
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);
    final brandG = AppColors.getBrandGreen(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: headerColor,
        foregroundColor: headerTitleColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: headerTitleColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Cài đặt cơ bản',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: headerTitleColor,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: Giao diện & Chủ đề
            const Text(
              'GIAO DIỆN & CHỦ ĐỀ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.dark_mode_outlined, color: brandG, size: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Giao diện tối (Dark Mode)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textP,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isDark ? 'Đang bật chế độ Xanh Rừng Tối' : 'Bật/Tắt giao diện tối cho toàn bộ ứng dụng',
                          style: TextStyle(fontSize: 12, color: textS),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: themeProvider.isDarkMode,
                    activeThumbColor: brandG,
                    onChanged: (val) {
                      themeProvider.toggleTheme(val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Section 2: Quản lý danh mục
            const Text(
              'QUẢN LÝ DANH MỤC',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),

            InkWell(
              onTap: () => _showAddCategoryDialog(context, expenseProvider),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline_rounded, color: brandG, size: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thêm danh mục mới',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textP,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tự chọn trong 60+ Màu sắc & 34+ Icon đa dạng',
                            style: TextStyle(fontSize: 12, color: textS),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: textS),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Section 3: Bảo mật & Mã hóa
            const Text(
              'BẢO MẬT & HỆ THỐNG',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.security_rounded, color: AppColors.incomeGreen, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Mã hóa AES-256-GCM',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textP),
                        ),
                      ),
                      const Text('Đang bật', style: TextStyle(fontSize: 12, color: AppColors.incomeGreen, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const Divider(height: 20, color: AppColors.dividerColor),
                  Row(
                    children: [
                      Icon(Icons.cloud_done_outlined, color: brandG, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Firebase Cloud Firestore',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textP),
                        ),
                      ),
                      Text('Đã kết nối', style: TextStyle(fontSize: 12, color: brandG, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
