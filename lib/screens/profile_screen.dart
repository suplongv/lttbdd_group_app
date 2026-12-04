import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/export_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'privacy_policy_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late DateTime _lookupMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _lookupMonth = DateTime(now.year, now.month);
  }

  void _shiftLookupMonth(int delta) {
    setState(() {
      _lookupMonth = DateTime(_lookupMonth.year, _lookupMonth.month + delta);
    });
  }

  void _showMonthlyIncomeDialog(
    BuildContext context,
    ExpenseProvider provider,
    int year,
    int month,
  ) {
    final existing = provider.getPrimaryMonthlyIncome(year, month);
    final controller = TextEditingController(
      text: existing > 0 ? existing.toStringAsFixed(0) : '',
    );
    final label = '${month.toString().padLeft(2, '0')}/$year';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Nhập thu nhập đầu tháng $label',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cuối tháng hệ thống tự lấy số thu nhập này trừ tổng chi tiêu trong tháng và cộng dồn với các tháng trước.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tổng thu nhập đầu tháng (₫)',
                hintText: 'VD: 18000000',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.getBrandGreen(context),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final amt = double.tryParse(
                controller.text.trim().replaceAll(',', '').replaceAll('.', ''),
              );
              if (amt != null && amt > 0) {
                provider.setMonthlyIncome(amount: amt, year: year, month: month);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã cập nhật thu nhập tháng $label: ${formatVND(amt)}'),
                    backgroundColor: AppColors.getBrandGreen(context),
                  ),
                );
              }
            },
            child: const Text('Lưu thu nhập'),
          ),
        ],
      ),
    );
  }

  void _confirmResetData(BuildContext context, ExpenseProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận đặt lại dữ liệu?'),
        content: const Text(
          'Thao tác này sẽ xóa toàn bộ lịch sử thu chi và đưa số tiền tích lũy về 0.\nBạn có chắc chắn muốn thực hiện?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              provider.resetToCleanDefault();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Đã khôi phục dữ liệu ban đầu thành công.'),
                  backgroundColor: Colors.redAccent,
                ),
              );
            },
            child: const Text('Xóa toàn bộ'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận đăng xuất?'),
        content: const Text('Bạn có muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              auth.logout();
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  void _showSavingsGoalFormDialog(
    BuildContext context,
    ExpenseProvider provider, {
    SavingsGoal? existingGoal,
  }) {
    final nameCtrl = TextEditingController(text: existingGoal?.name ?? '');
    final targetCtrl = TextEditingController(
      text: existingGoal != null ? existingGoal.targetAmount.toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existingGoal == null ? 'Thêm mục tiêu tích lũy' : 'Sửa mục tiêu tích lũy',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên mục tiêu',
                hintText: 'VD: Mua xe máy, Quỹ khẩn cấp...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số tiền mục tiêu (₫)',
                hintText: 'VD: 50000000',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.getBrandGreen(context),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              final target = double.tryParse(
                targetCtrl.text.trim().replaceAll(',', '').replaceAll('.', ''),
              );
              if (name.isNotEmpty && target != null && target > 0) {
                if (existingGoal == null) {
                  provider.addSavingsGoal(name: name, targetAmount: target);
                } else {
                  provider.updateSavingsGoal(
                    existingGoal.id,
                    name: name,
                    targetAmount: target,
                  );
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã lưu mục tiêu "$name"'),
                    backgroundColor: AppColors.getBrandGreen(context),
                  ),
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _pickReminderTime(BuildContext context, ReminderProvider reminderProvider) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: reminderProvider.reminderTime,
    );
    if (picked != null) {
      reminderProvider.setReminderTime(picked);
    }
  }

  Future<void> _exportReport(
    BuildContext context,
    ExpenseProvider provider,
    String format,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      String? savedPath;
      if (format == 'csv') {
        savedPath = await ExportService().exportCsv(provider.transactions);
      } else {
        savedPath = await ExportService().exportPdf(
          transactions: provider.transactions,
          savingsGoals: provider.savingsGoals,
          monthlySummaries: provider.monthlySummaries,
          totalIncome: provider.totalIncome,
          totalExpense: provider.totalExpense,
          periodLabel: 'Toan bo thoi gian',
        );
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Đã xuất file ${format.toUpperCase()}: $savedPath'
                : 'Đã tạo dữ liệu báo cáo ${format.toUpperCase()}.',
          ),
          backgroundColor: AppColors.getBrandGreen(context),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Xuất báo cáo thất bại: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = AppColors.getBgColor(context);
    final cardColor = AppColors.getCardColor(context);
    final headerColor = AppColors.getHeaderColor(context);
    final headerTitleColor = AppColors.getHeaderTitleColor(context);
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);
    final brandG = AppColors.getBrandGreen(context);
    final borderColor = isDark ? const Color(0xFF2E3831) : Colors.grey.shade200;

    final provider = context.watch<ExpenseProvider>();
    final authProvider = context.watch<AuthProvider>();
    final reminderProvider = context.watch<ReminderProvider>();
    final user = authProvider.user;
    final savingsGoals = provider.savingsGoals;
    final totalAccumulated = provider.totalAccumulatedSavings;
    final lookupSummary = provider.summaryForMonth(_lookupMonth.year, _lookupMonth.month);
    final allMonthlySummaries = provider.monthlySummaries;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: headerColor,
        foregroundColor: headerTitleColor,
        elevation: 0,
        title: Text(
          'Tài Khoản & Tổng Kết Tích Lũy',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: headerTitleColor),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. User Info Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: brandG,
                    backgroundImage: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: (user?.photoUrl == null || user!.photoUrl!.isEmpty)
                        ? const Icon(Icons.person, color: Colors.white, size: 32)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Quản Lý Tài Chính Cá Nhân',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: textP,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Sổ Chi Tiêu & Tích Lũy Cộng Dồn',
                          style: TextStyle(fontSize: 12, color: textS),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. Tra cứu tích lũy cộng dồn theo tháng
            Text(
              'Tra cứu tích lũy cộng dồn theo tháng',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textP),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF26332A) : const Color(0xFFF0F4EC),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.chevron_left_rounded, color: textP),
                              onPressed: () => _shiftLookupMonth(-1),
                            ),
                            Text(
                              'Tháng ${lookupSummary.monthLabel}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: textP,
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.chevron_right_rounded, color: textP),
                              onPressed: () => _shiftLookupMonth(1),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showMonthlyIncomeDialog(
                          context,
                          provider,
                          _lookupMonth.year,
                          _lookupMonth.month,
                        ),
                        icon: const Icon(Icons.edit_rounded, size: 15),
                        label: const Text('Nhập thu nhập'),
                        style: TextButton.styleFrom(
                          foregroundColor: brandG,
                          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildLookupRow(
                    'Thu nhập đầu tháng ${lookupSummary.monthLabel}',
                    formatVND(lookupSummary.totalIncome),
                    AppColors.getIncomeColor(context),
                    textP: textP,
                    textS: textS,
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Tổng chi tiêu trong tháng',
                    '-${formatVND(lookupSummary.totalExpense)}',
                    AppColors.getExpenseColor(context),
                    textP: textP,
                    textS: textS,
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Kết quả cuối tháng (Thu - Chi)',
                    '${lookupSummary.monthlyNet >= 0 ? '+' : ''}${formatVND(lookupSummary.monthlyNet)}',
                    lookupSummary.monthlyNet >= 0
                        ? AppColors.getIncomeColor(context)
                        : AppColors.getExpenseColor(context),
                    textP: textP,
                    textS: textS,
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Cộng dồn các tháng trước',
                    formatVND(lookupSummary.previousCumulative),
                    textS,
                    textP: textP,
                    textS: textS,
                  ),
                  Divider(height: 18, color: borderColor),
                  _buildLookupRow(
                    'Tổng tích lũy đến hết T${lookupSummary.monthLabel}',
                    formatVND(lookupSummary.cumulativeTotal),
                    brandG,
                    isBold: true,
                    textP: textP,
                    textS: textS,
                  ),
                ],
              ),
            ),

            if (allMonthlySummaries.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lịch sử cộng dồn từng tháng',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textP),
                    ),
                    const SizedBox(height: 8),
                    ...allMonthlySummaries.map((m) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                m.isCurrentMonth ? 'T${m.monthLabel} (Nay)' : 'T${m.monthLabel}',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: textP),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Dư: ${m.monthlyNet >= 0 ? '+' : ''}${formatVND(m.monthlyNet)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: m.monthlyNet >= 0
                                      ? AppColors.getIncomeColor(context)
                                      : AppColors.getExpenseColor(context),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Tổng: ${formatVND(m.cumulativeTotal)}',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: brandG,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // 3. Mục tiêu tích lũy tham chiếu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Mục tiêu tích lũy tham chiếu',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textP),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showSavingsGoalFormDialog(context, provider),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: const Text('Thêm mục tiêu'),
                  style: TextButton.styleFrom(
                    foregroundColor: brandG,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: savingsGoals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final goal = savingsGoals[i];
                final effectiveAccumulated = math.max(0.0, totalAccumulated);
                final progress = goal.progressForAmount(effectiveAccumulated);
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              goal.name,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textP),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.edit_outlined, size: 16, color: textS),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Chỉnh sửa mục tiêu',
                            onPressed: () => _showSavingsGoalFormDialog(
                              context,
                              provider,
                              existingGoal: goal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${progress.toStringAsFixed(1)}%',
                            style: TextStyle(fontWeight: FontWeight.bold, color: brandG),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress / 100,
                          minHeight: 8,
                          backgroundColor: isDark ? const Color(0xFF28322B) : Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(brandG),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Đã tích lũy: ${formatVND(effectiveAccumulated)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: brandG,
                            ),
                          ),
                          Text(
                            'Mục tiêu: ${formatVND(goal.targetAmount)}',
                            style: TextStyle(fontSize: 12, color: textS),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // 4. Settings & Data Actions
            Text(
              'Cài đặt & Dữ liệu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textP),
            ),
            const SizedBox(height: 12),
            Material(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.tune_rounded, color: brandG),
                      title: Text('Cài đặt cơ bản & Giao diện', style: TextStyle(color: textP)),
                      subtitle: Text('Bật/Tắt Dark Mode, Thêm danh mục 60 màu/34 icon', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        );
                      },
                    ),
                    Divider(height: 1, color: borderColor),
                    SwitchListTile(
                      secondary: Icon(Icons.notifications_active_outlined, color: brandG),
                      title: Text('Nhắc nhở ghi chi tiêu hằng ngày', style: TextStyle(color: textP)),
                      subtitle: Text('Khung giờ nhắc: ${reminderProvider.formattedTime} (Chạm để đổi giờ)', style: TextStyle(color: textS)),
                      activeThumbColor: brandG,
                      value: reminderProvider.isEnabled,
                      onChanged: (val) => reminderProvider.setEnabled(val),
                    ),
                    ListTile(
                      leading: Icon(Icons.access_time_rounded, color: brandG),
                      title: Text('Chọn giờ nhắc nhở', style: TextStyle(color: textP)),
                      subtitle: Text('Hiện tại: ${reminderProvider.formattedTime}', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () => _pickReminderTime(context, reminderProvider),
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: Icon(Icons.table_chart_outlined, color: brandG),
                      title: Text('Xuất báo cáo CSV (Excel)', style: TextStyle(color: textP)),
                      subtitle: Text('Lưu toàn bộ giao dịch dạng bảng tính', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () => _exportReport(context, provider, 'csv'),
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: Icon(Icons.picture_as_pdf_outlined, color: brandG),
                      title: Text('Xuất báo cáo PDF', style: TextStyle(color: textP)),
                      subtitle: Text('Tạo bản tổng kết thu chi & tích lũy cộng dồn', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () => _exportReport(context, provider, 'pdf'),
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: const Icon(Icons.refresh_rounded, color: Colors.redAccent),
                      title: const Text(
                        'Đặt lại dữ liệu ban đầu',
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Xóa toàn bộ lịch sử thu chi và đưa tích lũy về 0', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () => _confirmResetData(context, provider),
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: Icon(Icons.privacy_tip_outlined, color: brandG),
                      title: Text('Chính sách bảo mật & Quyền riêng tư', style: TextStyle(color: textP)),
                      subtitle: Text('Quy định lưu trữ & bảo vệ dữ liệu cá nhân', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                        );
                      },
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: brandG),
                      title: Text('Phiên bản ứng dụng', style: TextStyle(color: textP)),
                      subtitle: Text('v1.0.0+1 (Official Release Ready)', style: TextStyle(color: textS)),
                    ),
                    Divider(height: 1, color: borderColor),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                      title: const Text(
                        'Đăng xuất tài khoản',
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Đang đăng nhập: ${user?.email ?? ""}', style: TextStyle(color: textS)),
                      trailing: Icon(Icons.chevron_right_rounded, color: textS),
                      onTap: () => _confirmLogout(context, authProvider),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildLookupRow(
    String label,
    String value,
    Color valueColor, {
    bool isBold = false,
    required Color textP,
    required Color textS,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 13 : 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? textP : textS,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
