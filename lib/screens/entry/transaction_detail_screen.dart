import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/category_icon_badge.dart';

class TransactionDetailScreen extends StatefulWidget {
  final ExpenseCategory category;
  final bool isIncome;
  final TransactionItem? existingTransaction;

  const TransactionDetailScreen({
    super.key,
    required this.category,
    required this.isIncome,
    this.existingTransaction,
  });

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late ExpenseCategory _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  late DateTime _calendarMonth;
  bool _showInlineCalendar = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.category;
    if (widget.existingTransaction != null) {
      final tx = widget.existingTransaction!;
      _amountController.text = tx.amount.toInt().toString();
      _noteController.text = tx.note;
      _selectedDate = tx.date;
    }
    _calendarMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _saveTransaction() {
    final cleaned = _amountController.text.trim().replaceAll(',', '').replaceAll('.', '');
    final amount = double.tryParse(cleaned);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số tiền hợp lệ lớn hơn 0'),
          backgroundColor: AppColors.expenseRed,
        ),
      );
      return;
    }

    final provider = context.read<ExpenseProvider>();
    final now = DateTime.now();
    final txDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      now.hour,
      now.minute,
    );

    if (widget.existingTransaction != null) {
      provider.deleteTransaction(widget.existingTransaction!.id);
    }

    if (widget.isIncome) {
      provider.addIncome(
        amount: amount,
        categoryId: _selectedCategory.id,
        categoryName: _selectedCategory.name,
        note: _noteController.text.trim(),
        date: txDate,
      );
    } else {
      provider.addExpense(
        categoryId: _selectedCategory.id,
        categoryName: _selectedCategory.name,
        amount: amount,
        note: _noteController.text.trim(),
        date: txDate,
      );
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          widget.existingTransaction != null
              ? 'Đã cập nhật giao dịch'
              : widget.isIncome
                  ? 'Đã thêm thu nhập ${_selectedCategory.name}'
                  : 'Đã thêm chi tiêu ${_selectedCategory.name}',
        ),
        backgroundColor: AppColors.getBrandGreen(context),
      ),
    );
  }

  void _deleteCurrentTransaction() {
    if (widget.existingTransaction == null) return;
    final provider = context.read<ExpenseProvider>();
    provider.deleteTransaction(widget.existingTransaction!.id);

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Đã xóa giao dịch'),
        backgroundColor: AppColors.expenseRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingTransaction != null;

    final bgColor = AppColors.getBgColor(context);
    final cardColor = AppColors.getCardColor(context);
    final inputBg = AppColors.getInputColor(context);
    final brandG = AppColors.getBrandGreen(context);
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: brandG,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: brandG),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'Chỉnh sửa giao dịch' : 'Nhập chi tiết',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: brandG,
          ),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
              onPressed: _deleteCurrentTransaction,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thẻ danh mục đã chọn
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CategoryIconBadge(category: _selectedCategory, size: 36),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _selectedCategory.name,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: textP,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: textS, size: 20),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Ô Nhập số tiền
            Container(
              decoration: BoxDecoration(
                color: inputBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                autofocus: !isEditing,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textP,
                ),
                decoration: InputDecoration(
                  hintText: 'Nhập số tiền',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                  suffixText: 'đ',
                  suffixStyle: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textS,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Ô Ghi chú
            Container(
              height: 108,
              decoration: BoxDecoration(
                color: inputBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _noteController,
                maxLines: 4,
                style: TextStyle(fontSize: 14, color: textP),
                decoration: const InputDecoration(
                  hintText: 'Ghi chú',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Thanh chọn ngày
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    color: textP,
                    onPressed: () {
                      setState(() {
                        _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                        _calendarMonth = DateTime(_selectedDate.year, _selectedDate.month);
                      });
                    },
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _showInlineCalendar = !_showInlineCalendar),
                      child: Center(
                        child: Text(
                          formatPillDate(_selectedDate),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: textP,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 22),
                    color: textP,
                    onPressed: () {
                      setState(() {
                        _selectedDate = _selectedDate.add(const Duration(days: 1));
                        _calendarMonth = DateTime(_selectedDate.year, _selectedDate.month);
                      });
                    },
                  ),
                ],
              ),
            ),

            if (_showInlineCalendar) ...[
              const SizedBox(height: 12),
              _InlineMonthCalendar(
                displayMonth: _calendarMonth,
                selectedDate: _selectedDate,
                onMonthChanged: (m) => setState(() => _calendarMonth = m),
                onDateSelected: (d) => setState(() => _selectedDate = d),
              ),
            ],

            const SizedBox(height: 28),

            // Nút Lưu giao dịch
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _saveTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandG,
                  foregroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF111713) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: Text(
                  isEditing ? 'Cập nhật giao dịch' : 'Lưu giao dịch',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),

            if (isEditing) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _deleteCurrentTransaction,
                  icon: const Icon(Icons.delete_forever_rounded, color: AppColors.expenseRed),
                  label: const Text(
                    'Xóa giao dịch này',
                    style: TextStyle(color: AppColors.expenseRed, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.expenseRed),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineMonthCalendar extends StatelessWidget {
  final DateTime displayMonth;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  const _InlineMonthCalendar({
    required this.displayMonth,
    required this.selectedDate,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(displayMonth.year, displayMonth.month, 1);
    final daysInMonth = DateTime(displayMonth.year, displayMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final calBg = isDark ? const Color(0xFF233027) : AppColors.inlineCalendarBg;
    final textP = AppColors.getTextPrimaryColor(context);
    final textS = AppColors.getTextSecondaryColor(context);
    final brandG = AppColors.getBrandGreen(context);

    const headers = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'CN'];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: calBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'tháng ${displayMonth.month} năm ${displayMonth.year} >',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: textP,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => onMonthChanged(
                  DateTime(displayMonth.year, displayMonth.month - 1),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.chevron_left_rounded, size: 20),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => onMonthChanged(
                  DateTime(displayMonth.year, displayMonth.month + 1),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.chevron_right_rounded, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: headers
                .map((h) => Expanded(
                      child: Center(
                        child: Text(
                          h,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textS,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),
          Column(
            children: List.generate(rows, (r) {
              return Row(
                children: List.generate(7, (c) {
                  final cellIndex = r * 7 + c;
                  final dayNum = cellIndex - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 32));
                  }
                  final cellDate = DateTime(
                    displayMonth.year,
                    displayMonth.month,
                    dayNum,
                  );
                  final isSelected = cellDate.year == selectedDate.year &&
                      cellDate.month == selectedDate.month &&
                      cellDate.day == selectedDate.day;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onDateSelected(cellDate),
                      child: Container(
                        height: 32,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? brandG : Colors.transparent,
                        ),
                        child: Center(
                          child: Text(
                            '$dayNum',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              color: isSelected ? (isDark ? const Color(0xFF111713) : Colors.white) : textP,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            }),
          ),
        ],
      ),
    );
  }
}
