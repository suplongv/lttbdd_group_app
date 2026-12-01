import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showEditNameDialog(BuildContext context, AuthProvider authProvider) {
    final nameCtrl = TextEditingController(
      text: authProvider.user?.displayName ?? 'Nguyễn Văn A',
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dlgBg = isDark ? const Color(0xFF1C261F) : AppColors.creamBg;
    final inputBg = isDark ? const Color(0xFF253329) : AppColors.inputSage;
    final brandG = AppColors.getBrandGreen(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dlgBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Chỉnh sửa tên hiển thị',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: brandG,
          ),
        ),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Nhập họ và tên mới',
            filled: true,
            fillColor: inputBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              if (newName.isNotEmpty) {
                await authProvider.updateDisplayName(newName);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showHelpSheet(BuildContext context, ExpenseProvider expenseProvider) {
    final bgColor = AppColors.getBgColor(context);
    final brandG = AppColors.getBrandGreen(context);
    final textS = AppColors.getTextSecondaryColor(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Trợ giúp & Cài đặt nhanh',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: brandG,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '• Bấm nút Mic hoặc "Nhập thủ công" ở Trang chủ để ghi thu/chi.\n'
              '• Chọn tab Ngân sách để đặt hạn mức chi tiêu cho từng danh mục.\n'
              '• Vuốt sang trái trên giao dịch ở Trang chủ để xóa nhanh.',
              style: TextStyle(fontSize: 13, color: textS, height: 1.5),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  expenseProvider.resetToCleanDefault();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã đặt lại dữ liệu về mặc định')),
                  );
                },
                icon: const Icon(Icons.refresh_rounded, color: AppColors.expenseRed),
                label: const Text(
                  'Đặt lại dữ liệu mẫu về 0',
                  style: TextStyle(color: AppColors.expenseRed, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.expenseRed),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dlgBg = isDark ? const Color(0xFF1C261F) : AppColors.creamBg;
    final brandG = AppColors.getBrandGreen(context);
    final textS = AppColors.getTextSecondaryColor(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dlgBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Đăng xuất tài khoản?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: brandG,
          ),
        ),
        content: Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi Save For You?',
          style: TextStyle(fontSize: 13.5, color: textS),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () {
              Navigator.pop(ctx);
              authProvider.logout();
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final user = authProvider.user;

    final bgColor = AppColors.getBgColor(context);
    final cardColor = AppColors.getCardColor(context);
    final headerColor = AppColors.getHeaderColor(context);
    final headerTitleColor = AppColors.getHeaderTitleColor(context);
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);
    final brandG = AppColors.getBrandGreen(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: Column(
        children: [
          // Header
          Container(
            color: headerColor,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 10,
              bottom: 14,
              left: 18,
              right: 18,
            ),
            child: Row(
              children: [
                const SizedBox(width: 72),
                Expanded(
                  child: Text(
                    'Cá nhân',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: headerTitleColor,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _showHelpSheet(context, expenseProvider),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.headerCircleBtn.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Trợ giúp',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: headerTitleColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
              child: Column(
                children: [
                  // Biểu tượng Avatar tròn nét mảnh lớn ở giữa
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: brandG, width: 3.2),
                    ),
                    child: Icon(
                      Icons.person_outline_rounded,
                      size: 56,
                      color: brandG,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Thẻ thông tin người dùng
                  InkWell(
                    onTap: () => _showEditNameDialog(context, authProvider),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.displayName ?? 'Nguyễn Văn A',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: brandG,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  user?.email ?? 'nguyenvana111111@gmail.com',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textP,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: textS,
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 12,
                                        color: textS,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Chỉnh sửa',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: textS,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: textP,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Thẻ Cài đặt cơ bản
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.settings_outlined, color: brandG, size: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cài đặt cơ bản',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: brandG,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Giao diện tối, Quản lý danh mục...',
                                  style: TextStyle(fontSize: 12.5, color: textS),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: textP, size: 22),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Nút Đăng xuất
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => _confirmLogout(context, authProvider),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cardColor,
                        foregroundColor: AppColors.expenseRed,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Đăng xuất',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.expenseRed,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
