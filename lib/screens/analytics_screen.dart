import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/expense_provider.dart';
import '../services/export_service.dart';
import '../utils/formatters.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  DateTime? _selectedMonth;
  int _touchedPieIndex = -1;

  void _shiftMonth(int delta) {
    final base = _selectedMonth ?? DateTime(DateTime.now().year, DateTime.now().month);
    setState(() {
      _selectedMonth = DateTime(base.year, base.month + delta);
      _touchedPieIndex = -1;
    });
  }

  Future<void> _handleExport(
    BuildContext context,
    String format,
    List<TransactionItem> transactions,
    List<SavingsGoal> savingsGoals,
    List<MonthlyAccumulationSummary> monthlySummaries,
    double totalIncome,
    double totalExpense,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      String? savedPath;
      final periodLabel = _selectedMonth == null
          ? 'Tat ca'
          : 'Thang ${_selectedMonth!.month.toString().padLeft(2, '0')}/${_selectedMonth!.year}';
      if (format == 'csv') {
        savedPath = await ExportService().exportCsv(transactions);
      } else {
        savedPath = await ExportService().exportPdf(
          transactions: transactions,
          savingsGoals: savingsGoals,
          monthlySummaries: monthlySummaries,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          periodLabel: periodLabel,
        );
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Đã xuất báo cáo ${format.toUpperCase()}: $savedPath'
                : 'Đã tạo dữ liệu báo cáo ${format.toUpperCase()}.',
          ),
          backgroundColor: const Color(0xFF223B20),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Không thể xuất báo cáo: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final monthlySummaries = provider.monthlySummaries;
    final filteredTransactions = _selectedMonth == null
        ? provider.transactions
        : provider.transactions
            .where((t) =>
                t.date.year == _selectedMonth!.year &&
                t.date.month == _selectedMonth!.month)
            .toList();

    final double totalIncome = filteredTransactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final double totalExpense = filteredTransactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final double balance = totalIncome - totalExpense;

    final double savingsRate = totalIncome > 0
        ? ((totalIncome - totalExpense) / totalIncome * 100).clamp(0, 100)
        : 0;

    final Map<String, double> categoryExpenses = {};
    for (final tx in filteredTransactions) {
      if (tx.type == TransactionType.expense) {
        categoryExpenses[tx.categoryId] =
            (categoryExpenses[tx.categoryId] ?? 0.0) + tx.amount;
      }
    }

    final sortedEntries = categoryExpenses.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxCashflowValue = math.max(
      1.0,
      math.max(totalIncome, math.max(totalExpense, balance.abs())),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thống Kê Chi Tiêu',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Color(0xFF223B20),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.download_rounded, color: Color(0xFF223B20)),
            tooltip: 'Xuất báo cáo',
            onSelected: (value) => _handleExport(
              context,
              value,
              filteredTransactions,
              provider.savingsGoals,
              monthlySummaries,
              totalIncome,
              totalExpense,
            ),
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'csv',
                child: Row(
                  children: [
                    Icon(Icons.table_chart_outlined, size: 18, color: Color(0xFF223B20)),
                    SizedBox(width: 8),
                    Text('Xuất báo cáo CSV (Excel)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 18, color: Color(0xFF223B20)),
                    SizedBox(width: 8),
                    Text('Xuất báo cáo PDF'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period filter chips
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Tất cả', style: TextStyle(fontSize: 12)),
                  selected: _selectedMonth == null,
                  selectedColor: const Color(0xFF223B20),
                  labelStyle: TextStyle(
                    color: _selectedMonth == null ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() {
                    _selectedMonth = null;
                    _touchedPieIndex = -1;
                  }),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _selectedMonth != null ? const Color(0xFF223B20) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selectedMonth != null ? const Color(0xFF223B20) : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: _selectedMonth != null ? Colors.white : Colors.black87,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        constraints: const BoxConstraints(),
                        onPressed: () => _shiftMonth(-1),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _selectedMonth ??= DateTime(DateTime.now().year, DateTime.now().month);
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          child: Text(
                            _selectedMonth == null
                                ? 'Theo tháng'
                                : 'Tháng ${_selectedMonth!.month.toString().padLeft(2, '0')}/${_selectedMonth!.year}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _selectedMonth != null ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: _selectedMonth != null ? Colors.white : Colors.black87,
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

            const SizedBox(height: 14),

            // 1. Overview Metric Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tỷ lệ tiết kiệm thực tế',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF223B20),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF223B20),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${savingsRate.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (savingsRate / 100).clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF223B20)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Tổng thu', formatVND(totalIncome), const Color(0xFF2E7D32)),
                      Container(width: 1, height: 32, color: Colors.grey.shade200),
                      _buildStatColumn('Tổng chi', formatVND(totalExpense), const Color(0xFFD32F2F)),
                      Container(width: 1, height: 32, color: Colors.grey.shade200),
                      _buildStatColumn('Tích lũy', formatVND(balance), const Color(0xFF223B20)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 2. Bảng cộng dồn tích lũy qua các tháng
            if (monthlySummaries.isNotEmpty) ...[
              const Text(
                'Bảng cộng dồn tích lũy qua các tháng',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF223B20),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text('Tháng', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text('Thu đầu tháng', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text('Đã chi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text('Cộng dồn', textAlign: TextAlign.end, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                        ),
                      ],
                    ),
                    const Divider(height: 14),
                    ...monthlySummaries.map((m) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                m.monthLabel,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                formatVND(m.totalIncome),
                                style: const TextStyle(fontSize: 11, color: Color(0xFF2E7D32)),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                formatVND(m.totalExpense),
                                style: const TextStyle(fontSize: 11, color: Color(0xFFD32F2F)),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                formatVND(m.cumulativeTotal),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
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
              const SizedBox(height: 20),
            ],

            // 3. Cashflow Bar Chart
            if (totalIncome > 0 || totalExpense > 0) ...[
              const Text(
                'Biểu đồ Thu - Chi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF223B20),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 190,
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: BarChart(
                  BarChartData(
                    maxY: maxCashflowValue * 1.15,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            const labels = ['Thu nhập', 'Chi tiêu', 'Tích lũy'];
                            final idx = value.toInt();
                            if (idx < 0 || idx >= labels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                labels[idx],
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      BarChartGroupData(
                        x: 0,
                        barRods: [
                          BarChartRodData(
                            toY: totalIncome,
                            color: const Color(0xFF2E7D32),
                            width: 28,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                      BarChartGroupData(
                        x: 1,
                        barRods: [
                          BarChartRodData(
                            toY: totalExpense,
                            color: const Color(0xFFD32F2F),
                            width: 28,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                      BarChartGroupData(
                        x: 2,
                        barRods: [
                          BarChartRodData(
                            toY: math.max(0, balance),
                            color: const Color(0xFF223B20),
                            width: 28,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // 4. Spending Breakdown by Category + Donut Chart
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Phân bổ chi tiêu theo nhóm',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF223B20),
                  ),
                ),
                Text(
                  '${sortedEntries.length} danh mục',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (sortedEntries.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Center(
                  child: Text(
                    'Chưa có dữ liệu chi tiêu để phân tích.\nHãy ghi chép các khoản chi tiêu đầu tiên.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ),
              )
            else ...[
              Container(
                height: 210,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: PieChart(
                  PieChartData(
                    centerSpaceRadius: 42,
                    sectionsSpace: 2,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            _touchedPieIndex = -1;
                          } else {
                            _touchedPieIndex = response.touchedSection!.touchedSectionIndex;
                          }
                        });
                      },
                    ),
                    sections: List.generate(sortedEntries.length, (i) {
                      final entry = sortedEntries[i];
                      final cat = provider.categories.firstWhere(
                        (c) => c.id == entry.key,
                        orElse: () => ExpenseCategory(
                          id: entry.key,
                          name: 'Chi tiêu',
                          iconName: 'category',
                          color: Colors.teal,
                          description: '',
                        ),
                      );
                      final pct = totalExpense > 0 ? (entry.value / totalExpense * 100) : 0.0;
                      final isTouched = i == _touchedPieIndex;
                      return PieChartSectionData(
                        color: cat.color,
                        value: entry.value,
                        radius: isTouched ? 58 : 48,
                        title: pct >= 7 ? '${pct.toStringAsFixed(0)}%' : '',
                        titleStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    }),
                  ),
                ),
              ),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedEntries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final entry = sortedEntries[i];
                  final cat = provider.categories.firstWhere(
                    (c) => c.id == entry.key,
                    orElse: () => ExpenseCategory(
                      id: entry.key,
                      name: 'Chi tiêu',
                      iconName: 'category',
                      color: Colors.teal,
                      description: '',
                    ),
                  );

                  final double percentage =
                      totalExpense > 0 ? (entry.value / totalExpense * 100) : 0;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 8,
                              backgroundColor: cat.color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                            Text(
                              formatVND(entry.value),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF223B20),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${percentage.toStringAsFixed(1)}%)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: percentage / 100,
                            minHeight: 6,
                            backgroundColor: Colors.grey.shade100,
                            valueColor: AlwaysStoppedAnimation<Color>(cat.color),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 24),

            // 5. Financial Advice Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4EC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD6E6B8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_rounded, color: Color(0xFF223B20), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Lời khuyên tài chính thông minh',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF223B20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Nhập tổng thu nhập vào đầu mỗi tháng và ghi lại toàn bộ chi tiêu để cuối tháng nhìn rõ khoản tích lũy thực tế.\n'
                    '• Duy trì số dư cuối tháng dương liên tục giúp quỹ tích lũy cộng dồn tăng trưởng bền vững.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
      ],
    );
  }
}
