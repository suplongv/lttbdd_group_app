import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Thanh chọn ngày/tháng với màu sắc tương thích linh hoạt giữa Light & Dark Mode
class DateSelectorBar extends StatelessWidget {
  final DateTime selectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onTapDate;
  final String? customLabel;

  const DateSelectorBar({
    super.key,
    required this.selectedDate,
    required this.onPrevious,
    required this.onNext,
    this.onTapDate,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final pillBg = AppColors.getDatePillBg(context);
    final pillText = AppColors.getDatePillText(context);

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
            color: pillText,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          Expanded(
            child: InkWell(
              onTap: onTapDate,
              borderRadius: BorderRadius.circular(16),
              child: Center(
                child: Text(
                  customLabel ?? formatPillDate(selectedDate),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: pillText,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
            color: pillText,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
    );
  }
}
