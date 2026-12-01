import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/export_service.dart';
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
              backgroundColor: const Color(0xFF223B20),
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
                    backgroundColor: const Color(0xFF223B20),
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
                  content: Text('Đã đặt lại dữ liệu về trạng thái ban đầu!'),
                  backgroundColor: Color(0xFF223B20),
                ),
              );
            },
            child: const Text('Đặt lại'),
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
    final isEditing = existingGoal != null;
    final nameCtrl = TextEditingController(text: existingGoal?.name ?? '');
    final targetCtrl = TextEditingController(
      text: existingGoal != null ? existingGoal.targetAmount.toStringAsFixed(0) : '',
    );
    final noteCtrl = TextEditingController(text: existingGoal?.note ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isEditing ? 'Chỉnh sửa mục tiêu tích lũy' : 'Thêm mục tiêu tích lũy mới',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên mục tiêu',
                  hintText: 'VD: Quỹ mua xe, Quỹ học tập...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền mục tiêu (₫)',
                  hintText: 'VD: 20000000',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF223B20),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              final target = double.tryParse(
                targetCtrl.text.trim().replaceAll(',', '').replaceAll('.', ''),
              );
              final note = noteCtrl.text.trim();
              if (name.isNotEmpty && target != null && target > 0) {
                if (isEditing) {
                  provider.updateSavingsGoal(
                    existingGoal.id,
                    name: name,
                    targetAmount: target,
                    note: note,
                  );
                } else {
                  provider.addSavingsGoal(
                    name: name,
                    targetAmount: target,
                    note: note,
                  );
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isEditing ? 'Đã cập nhật mục tiêu "$name"' : 'Đã tạo mục tiêu "$name"',
                    ),
                    backgroundColor: const Color(0xFF223B20),
                  ),
                );
              }
            },
            child: Text(isEditing ? 'Lưu' : 'Tạo mục tiêu'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản?'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF223B20),
              foregroundColor: Colors.white,
            ),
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

  Future<void> _pickReminderTime(BuildContext context, ReminderProvider reminderProvider) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: reminderProvider.reminderTime,
    );
    if (picked != null) {
      await reminderProvider.setReminderTime(picked);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã đặt giờ nhắc chi tiêu: ${reminderProvider.formattedTime}'),
            backgroundColor: const Color(0xFF223B20),
          ),
        );
      }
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
          totalIncome: provider.totalIncome,
          totalExpense: provider.totalExpense,
          monthlySummaries: provider.monthlySummaries,
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Đã xuất file ${format.toUpperCase()}: $savedPath'
                : 'Đã tạo dữ liệu báo cáo ${format.toUpperCase()}.',
          ),
          backgroundColor: const Color(0xFF223B20),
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
    final provider = context.watch<ExpenseProvider>();
    final authProvider = context.watch<AuthProvider>();
    final reminderProvider = context.watch<ReminderProvider>();
    final user = authProvider.user;
    final savingsGoals = provider.savingsGoals;
    final totalAccumulated = provider.totalAccumulatedSavings;
    final lookupSummary = provider.summaryForMonth(_lookupMonth.year, _lookupMonth.month);
    final allMonthlySummaries = provider.monthlySummaries;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tài Khoản & Tổng Kết Tích Lũy',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF223B20)),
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFF223B20),
                    backgroundImage: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: (user?.photoUrl == null || user!.photoUrl!.isEmpty)
                        ? const Icon(Icons.person, color: Color(0xFFD6E6B8), size: 32)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Quản Lý Tài Chính Cá Nhân',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF223B20),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Sổ Chi Tiêu & Tích Lũy Cộng Dồn',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. Tra cứu tích lũy cộng dồn theo tháng
            const Text(
              'Tra cứu tích lũy cộng dồn theo tháng',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF223B20)),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4EC),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF223B20)),
                              onPressed: () => _shiftLookupMonth(-1),
                            ),
                            Text(
                              'Tháng ${lookupSummary.monthLabel}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF223B20),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF223B20)),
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
                          foregroundColor: const Color(0xFF223B20),
                          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildLookupRow(
                    'Thu nhập đầu tháng ${lookupSummary.monthLabel}',
                    formatVND(lookupSummary.totalIncome),
                    const Color(0xFF2E7D32),
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Tổng chi tiêu trong tháng',
                    '-${formatVND(lookupSummary.totalExpense)}',
                    const Color(0xFFD32F2F),
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Kết quả cuối tháng (Thu - Chi)',
                    '${lookupSummary.monthlyNet >= 0 ? '+' : ''}${formatVND(lookupSummary.monthlyNet)}',
                    lookupSummary.monthlyNet >= 0
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFD32F2F),
                  ),
                  const SizedBox(height: 6),
                  _buildLookupRow(
                    'Cộng dồn các tháng trước',
                    formatVND(lookupSummary.previousCumulative),
                    Colors.grey.shade700,
                  ),
                  const Divider(height: 18),
                  _buildLookupRow(
                    'Tổng tích lũy đến hết T${lookupSummary.monthLabel}',
                    formatVND(lookupSummary.cumulativeTotal),
                    const Color(0xFF223B20),
                    isBold: true,
                  ),
                ],
              ),
            ),

            if (allMonthlySummaries.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lịch sử cộng dồn từng tháng',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF223B20)),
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
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Dư: ${m.monthlyNet >= 0 ? '+' : ''}${formatVND(m.monthlyNet)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: m.monthlyNet >= 0
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFFD32F2F),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Tổng: ${formatVND(m.cumulativeTotal)}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(0xFF223B20),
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
                const Expanded(
                  child: Text(
                    'Mục tiêu tích lũy tham chiếu',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF223B20)),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showSavingsGoalFormDialog(context, provider),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: const Text('Thêm mục tiêu'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF223B20),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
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
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.edit_outlined, size: 16, color: Colors.grey.shade600),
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
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF223B20)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress / 100,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF223B20)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Đã tích lũy: ${formatVND(effectiveAccumulated)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF223B20),
                            ),
                          ),
                          Text(
                            'Mục tiêu: ${formatVND(goal.targetAmount)}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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
            const Text(
              'Cài đặt & Dữ liệu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF223B20)),
            ),
            const SizedBox(height: 12),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.tune_rounded, color: Color(0xFF223B20)),
                      title: const Text('Cài đặt cơ bản & Giao diện'),
                      subtitle: const Text('Bật/Tắt Dark Mode, Thêm danh mục 60 màu/34 icon'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined, color: Color(0xFF223B20)),
                      title: const Text('Nhắc nhở ghi chi tiêu hằng ngày'),
                      subtitle: Text('Khung giờ nhắc: ${reminderProvider.formattedTime} (Chạm để đổi giờ)'),
                      activeThumbColor: const Color(0xFF223B20),
                      value: reminderProvider.isEnabled,
                      onChanged: (val) => reminderProvider.setEnabled(val),
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time_rounded, color: Color(0xFF223B20)),
                      title: const Text('Chọn giờ nhắc nhở'),
                      subtitle: Text('Hiện tại: ${reminderProvider.formattedTime}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickReminderTime(context, reminderProvider),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.table_chart_outlined, color: Color(0xFF223B20)),
                      title: const Text('Xuất báo cáo CSV (Excel)'),
                      subtitle: const Text('Lưu toàn bộ giao dịch dạng bảng tính'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _exportReport(context, provider, 'csv'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF223B20)),
                      title: const Text('Xuất báo cáo PDF'),
                      subtitle: const Text('Tạo bản tổng kết thu chi & tích lũy cộng dồn'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _exportReport(context, provider, 'pdf'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.refresh_rounded, color: Colors.redAccent),
                      title: const Text(
                        'Đặt lại dữ liệu ban đầu',
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Xóa toàn bộ lịch sử thu chi và đưa tích lũy về 0'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _confirmResetData(context, provider),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF223B20)),
                      title: const Text('Chính sách bảo mật & Quyền riêng tư'),
                      subtitle: const Text('Quy định lưu trữ & bảo vệ dữ liệu cá nhân'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    const ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: Color(0xFF223B20)),
                      title: Text('Phiên bản ứng dụng'),
                      subtitle: Text('v1.0.0+1 (Official Release Ready)'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                      title: const Text(
                        'Đăng xuất tài khoản',
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Đang đăng nhập: ${user?.email ?? ""}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
              color: isBold ? const Color(0xFF223B20) : Colors.grey.shade700,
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
