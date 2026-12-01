import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/expense_provider.dart';
import '../providers/reminder_provider.dart';
import '../utils/formatters.dart';
import 'add_entry_screen.dart';
import 'voice_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hideBalance = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedTypeOrCategoryFilter =
      'all'; // 'all', 'income', or category.id
  DateTime? _selectedMonth; // null = tất cả các tháng
  bool _reminderDismissed = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _shiftMonth(int deltaMonths) {
    final base =
        _selectedMonth ?? DateTime(DateTime.now().year, DateTime.now().month);
    setState(() {
      _selectedMonth = DateTime(base.year, base.month + deltaMonths);
    });
  }

  List<TransactionItem> _applyFilters(List<TransactionItem> all) {
    final query = _searchQuery.trim().toLowerCase();
    return all.where((tx) {
      if (_selectedMonth != null) {
        if (tx.date.year != _selectedMonth!.year ||
            tx.date.month != _selectedMonth!.month) {
          return false;
        }
      }

      if (_selectedTypeOrCategoryFilter == 'income') {
        if (tx.type != TransactionType.income) return false;
      } else if (_selectedTypeOrCategoryFilter != 'all') {
        if (tx.type != TransactionType.expense ||
            tx.categoryId != _selectedTypeOrCategoryFilter) {
          return false;
        }
      }

      if (query.isNotEmpty) {
        final noteMatch = tx.note.toLowerCase().contains(query);
        final catMatch = tx.categoryName.toLowerCase().contains(query);
        final subMatch = (tx.subcategory ?? '').toLowerCase().contains(query);
        if (!noteMatch && !catMatch && !subMatch) return false;
      }

      return true;
    }).toList();
  }

  void _showMonthlyIncomeDialog(
    BuildContext context,
    ExpenseProvider provider, {
    int? year,
    int? month,
  }) {
    final now = DateTime.now();
    final targetYear = year ?? now.year;
    final targetMonth = month ?? now.month;
    final existing = provider.getPrimaryMonthlyIncome(targetYear, targetMonth);
    final controller = TextEditingController(
      text: existing > 0 ? existing.toStringAsFixed(0) : '',
    );
    final monthLabel = '${targetMonth.toString().padLeft(2, '0')}/$targetYear';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Nhập thu nhập đầu tháng $monthLabel',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nhập tổng thu nhập của tháng. Cuối tháng hệ thống sẽ tự trừ tổng chi tiêu và cộng dồn vào tiền tích lũy.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tổng thu nhập tháng (₫)',
                hintText: 'VD: 18000000',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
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
                provider.setMonthlyIncome(
                  amount: amt,
                  year: targetYear,
                  month: targetMonth,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Đã lưu thu nhập đầu tháng $monthLabel: ${formatVND(amt)}',
                    ),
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final reminderProvider = context.watch<ReminderProvider>();
    final currentSummary = provider.currentMonthSummary;
    final emergencyFund = provider.emergencyFund;
    final totalAccumulated = provider.totalAccumulatedSavings;
    final prevAccumulated = provider.previousMonthsAccumulated;
    final accumulatedProgress =
        emergencyFund.progressForAmount(totalAccumulated);

    final allTransactions = provider.transactions;
    final filteredTransactions = _applyFilters(allTransactions);
    final quickPresets = provider.presets.take(6).toList();
    final hasActiveFilter = _searchQuery.trim().isNotEmpty ||
        _selectedTypeOrCategoryFilter != 'all' ||
        _selectedMonth != null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sổ Chi Tiêu Thông Minh',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF223B20),
              ),
            ),
            Text(
              formatHeaderDate(DateTime.now()),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          if (provider.isSyncing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.mic_none_rounded, color: Color(0xFF223B20)),
            tooltip: 'Ghi âm giọng nói',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const VoiceEntryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined,
                color: Color(0xFF223B20)),
            tooltip: 'Nhập thu nhập đầu tháng',
            onPressed: () => _showMonthlyIncomeDialog(context, provider),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.refreshFromCloud(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sync error banner if Firestore sync failed
              if (provider.syncError != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded,
                          color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          provider.syncError!,
                          style: TextStyle(
                              fontSize: 12, color: Colors.red.shade900),
                        ),
                      ),
                      TextButton(
                        onPressed: () => provider.refreshFromCloud(),
                        child: const Text('Thử lại'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => provider.clearSyncError(),
                      ),
                    ],
                  ),
                ),
              ],

              // Daily reminder banner if enabled & not recorded today
              if (reminderProvider.isEnabled &&
                  !provider.hasRecordedToday &&
                  !_reminderDismissed) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4EC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD6E6B8)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        color: Color(0xFF223B20),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Nhắc nhở (${reminderProvider.formattedTime}): Hôm nay bạn chưa ghi khoản chi nào.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF223B20),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => const AddEntryScreen(),
                          );
                        },
                        child: const Text('Ghi ngay'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 16, color: Color(0xFF223B20)),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () =>
                            setState(() => _reminderDismissed = true),
                      ),
                    ],
                  ),
                ),
              ],

              // 1. Current Month Budget Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF223B20), Color(0xFF335830)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF223B20).withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Số dư còn lại Tháng ${currentSummary.monthLabel}',
                            style: const TextStyle(
                              color: Color(0xFFD6E6B8),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _hideBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: const Color(0xFFD6E6B8),
                            size: 20,
                          ),
                          tooltip: _hideBalance ? 'Hiện số dư' : 'Ẩn số dư',
                          onPressed: () => setState(() => _hideBalance = !_hideBalance),
                        ),
                        InkWell(
                          onTap: () =>
                              _showMonthlyIncomeDialog(context, provider),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_rounded,
                                    size: 13, color: Color(0xFFD6E6B8)),
                                SizedBox(width: 4),
                                Text(
                                  'Nhập thu nhập tháng',
                                  style: TextStyle(
                                    color: Color(0xFFD6E6B8),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _hideBalance ? '•••••••• ₫' : formatVND(currentSummary.monthlyNet),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.arrow_downward_rounded,
                                        size: 14, color: Color(0xFF85DCBA)),
                                    SizedBox(width: 4),
                                    Text('Thu đầu tháng',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatVND(currentSummary.totalIncome),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.arrow_upward_rounded,
                                        size: 14, color: Color(0xFFE8A87C)),
                                    SizedBox(width: 4),
                                    Text('Đã chi tháng này',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatVND(currentSummary.totalExpense),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 2. Cumulative Multi-Month Accumulation Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF223B20).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.savings_rounded,
                              color: Color(0xFF223B20), size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tích lũy cộng dồn qua các tháng',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF223B20),
                                ),
                              ),
                              Text(
                                'Mục tiêu tham chiếu: ${formatVND(emergencyFund.targetAmount)}',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildSummaryLine(
                      'Đã tích lũy các tháng trước:',
                      formatVND(prevAccumulated),
                      Colors.grey.shade700,
                    ),
                    const SizedBox(height: 4),
                    _buildSummaryLine(
                      'Dư tạm tính tháng ${currentSummary.monthLabel}:',
                      '${currentSummary.monthlyNet >= 0 ? '+' : ''}${formatVND(currentSummary.monthlyNet)}',
                      currentSummary.monthlyNet >= 0
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFD32F2F),
                    ),
                    const Divider(height: 16),
                    _buildSummaryLine(
                      'Tổng tích lũy cộng dồn:',
                      formatVND(totalAccumulated),
                      const Color(0xFF223B20),
                      isBold: true,
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: accumulatedProgress / 100,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF223B20)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          emergencyFund.name,
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                        ),
                        Text(
                          '${accumulatedProgress.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 3. Quick Record Presets
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ghi nhanh chi tiêu',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF223B20),
                    ),
                  ),
                  Text(
                    '1-chạm ghi ngay',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: quickPresets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (ctx, i) {
                    final preset = quickPresets[i];
                    return InkWell(
                      onTap: () {
                        provider.quickRecordPreset(preset);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Đã ghi: ${preset.name} (${formatVND(preset.price)})'),
                            backgroundColor: const Color(0xFF223B20),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 145,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              preset.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    formatVND(preset.price),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF223B20),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.flash_on_rounded,
                                    size: 14, color: Colors.orange),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 24),

              // 4. Search & Filter Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Giao dịch gần đây',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF223B20),
                    ),
                  ),
                  Text(
                    hasActiveFilter
                        ? '${filteredTransactions.length}/${allTransactions.length} giao dịch'
                        : '${allTransactions.length} giao dịch',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Tìm theo ghi chú, mục chi tiêu...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 20, color: Color(0xFF223B20)),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả thời gian',
                        style: TextStyle(fontSize: 12)),
                    selected: _selectedMonth == null,
                    selectedColor: const Color(0xFF223B20),
                    labelStyle: TextStyle(
                      color: _selectedMonth == null
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _selectedMonth = null),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: _selectedMonth != null
                          ? const Color(0xFF223B20)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _selectedMonth != null
                            ? const Color(0xFF223B20)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: _selectedMonth != null
                                ? Colors.white
                                : Colors.black87,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(),
                          onPressed: () => _shiftMonth(-1),
                        ),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _selectedMonth ??= DateTime(
                                  DateTime.now().year, DateTime.now().month);
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 6),
                            child: Text(
                              _selectedMonth == null
                                  ? 'Theo tháng'
                                  : 'Tháng ${_selectedMonth!.month.toString().padLeft(2, '0')}/${_selectedMonth!.year}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _selectedMonth != null
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: _selectedMonth != null
                                ? Colors.white
                                : Colors.black87,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          constraints: const BoxConstraints(),
                          onPressed: () => _shiftMonth(1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Tất cả',
                            style: TextStyle(fontSize: 12)),
                        selected: _selectedTypeOrCategoryFilter == 'all',
                        selectedColor: const Color(0xFF223B20),
                        labelStyle: TextStyle(
                          color: _selectedTypeOrCategoryFilter == 'all'
                              ? Colors.white
                              : Colors.black87,
                        ),
                        onSelected: (_) => setState(
                            () => _selectedTypeOrCategoryFilter = 'all'),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Thu nhập',
                            style: TextStyle(fontSize: 12)),
                        selected: _selectedTypeOrCategoryFilter == 'income',
                        selectedColor: const Color(0xFF2E7D32),
                        labelStyle: TextStyle(
                          color: _selectedTypeOrCategoryFilter == 'income'
                              ? Colors.white
                              : Colors.black87,
                        ),
                        onSelected: (_) => setState(
                            () => _selectedTypeOrCategoryFilter = 'income'),
                      ),
                    ),
                    ...provider.categories.map((cat) {
                      final isSelected =
                          _selectedTypeOrCategoryFilter == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat.name,
                              style: const TextStyle(fontSize: 12)),
                          selected: isSelected,
                          selectedColor: const Color(0xFF223B20),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                          onSelected: (_) => setState(
                              () => _selectedTypeOrCategoryFilter = cat.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (filteredTransactions.isEmpty)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        hasActiveFilter
                            ? Icons.search_off_rounded
                            : Icons.receipt_long_outlined,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        hasActiveFilter
                            ? 'Không tìm thấy giao dịch phù hợp'
                            : 'Chưa có giao dịch nào',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasActiveFilter
                            ? 'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc tháng/danh mục'
                            : 'Bấm nút "+" bên dưới hoặc nhập thu nhập đầu tháng để bắt đầu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500),
                      ),
                      if (hasActiveFilter) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedTypeOrCategoryFilter = 'all';
                              _selectedMonth = null;
                            });
                          },
                          child: const Text('Xóa bộ lọc'),
                        ),
                      ],
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredTransactions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    final tx = filteredTransactions[i];
                    final isIncome = tx.type == TransactionType.income;
                    return Dismissible(
                      key: Key(tx.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.delete_outline_rounded,
                            color: Colors.white),
                      ),
                      onDismissed: (_) {
                        provider.deleteTransaction(tx.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Đã xóa giao dịch: ${tx.subcategory ?? tx.categoryName}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: InkWell(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) =>
                                AddEntryScreen(existingTransaction: tx),
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isIncome
                                      ? const Color(0xFF85DCBA)
                                          .withValues(alpha: 0.2)
                                      : const Color(0xFFE27D60)
                                          .withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isIncome
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: isIncome
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFFD32F2F),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.subcategory ?? tx.categoryName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13),
                                    ),
                                    if (tx.note.isNotEmpty)
                                      Text(
                                        tx.note,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600),
                                      ),
                                    Text(
                                      formatTransactionDate(tx.date),
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${isIncome ? '+' : '-'}${formatVND(tx.amount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isIncome
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFFD32F2F),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryLine(
    String label,
    String value,
    Color valueColor, {
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 13 : 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: isBold ? const Color(0xFF223B20) : Colors.grey.shade700,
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
