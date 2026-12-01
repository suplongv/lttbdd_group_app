import 'package:flutter/material.dart';
import '../models/models.dart';

/// Badge icon tròn màu pastel / neon-subdued rực rỡ cho từng danh mục thu/chi
class CategoryIconBadge extends StatelessWidget {
  final ExpenseCategory category;
  final double size;

  const CategoryIconBadge({
    super.key,
    required this.category,
    this.size = 40,
  });

  static IconData resolveIcon(String iconName) {
    switch (iconName) {
      // 10+ Icon danh mục mặc định của app
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'daily':
        return Icons.account_balance_wallet_outlined;
      case 'clothes':
        return Icons.checkroom_outlined;
      case 'cosmetics':
        return Icons.spa_outlined;
      case 'social':
        return Icons.wine_bar_outlined;
      case 'health':
        return Icons.local_hospital_outlined;
      case 'education':
      case 'school':
        return Icons.school_outlined;
      case 'utilities':
        return Icons.receipt_long_outlined;
      case 'transport':
        return Icons.directions_transit_outlined;
      case 'telecom':
        return Icons.phone_in_talk_outlined;
      case 'housing':
        return Icons.home_outlined;
      case 'salary':
        return Icons.payments_outlined;
      case 'allowance':
        return Icons.savings_outlined;
      case 'bonus':
        return Icons.card_giftcard_outlined;
      case 'side_income':
        return Icons.monetization_on_outlined;
      case 'temp_income':
        return Icons.schedule_outlined;
      case 'investment':
        return Icons.trending_up_rounded;

      // Icon bổ sung từ thư viện Flutter Material
      case 'cafe':
        return Icons.local_cafe_rounded;
      case 'fastfood':
        return Icons.fastfood_rounded;
      case 'cake':
        return Icons.cake_rounded;
      case 'esports':
        return Icons.sports_esports_rounded;
      case 'movie':
        return Icons.movie_creation_rounded;
      case 'car':
        return Icons.directions_car_rounded;
      case 'two_wheeler':
        return Icons.two_wheeler_rounded;
      case 'flight':
        return Icons.flight_takeoff_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      case 'pets':
        return Icons.pets_rounded;
      case 'electricity':
        return Icons.electric_bolt_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'wifi':
        return Icons.wifi_rounded;
      case 'book':
        return Icons.menu_book_rounded;
      case 'work':
        return Icons.work_rounded;
      case 'laptop':
        return Icons.laptop_mac_rounded;
      case 'fitness':
        return Icons.fitness_center_rounded;
      case 'stars':
        return Icons.auto_awesome_rounded;

      default:
        return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? category.color.withValues(alpha: 0.22)
        : category.bgColor;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: isDark
            ? Border.all(color: category.color.withValues(alpha: 0.5), width: 1.4)
            : null,
      ),
      child: Icon(
        resolveIcon(category.iconName),
        color: category.color,
        size: size * 0.54,
      ),
    );
  }
}
