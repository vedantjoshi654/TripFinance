import 'package:flutter/material.dart';

import '../../models.dart';
import '../../theme/app_theme.dart';

IconData categoryIcon(ExpenseCategory category) => switch (category) {
  ExpenseCategory.breakfast => Icons.free_breakfast_rounded,
  ExpenseCategory.lunch => Icons.lunch_dining_rounded,
  ExpenseCategory.dinner => Icons.dinner_dining_rounded,
  ExpenseCategory.teaSnacks => Icons.local_cafe_rounded,
  ExpenseCategory.water => Icons.water_drop_rounded,
  ExpenseCategory.drinks => Icons.local_bar_rounded,
  ExpenseCategory.localConveyance => Icons.electric_rickshaw_rounded,
  ExpenseCategory.busTrainFlight => Icons.train_rounded,
  ExpenseCategory.hotel => Icons.hotel_rounded,
  ExpenseCategory.parkingToll => Icons.local_parking_rounded,
  ExpenseCategory.fuel => Icons.local_gas_station_rounded,
  ExpenseCategory.other => Icons.receipt_long_rounded,
};

Color categoryColor(BuildContext context, ExpenseCategory category) {
  final dark = AppTokens.of(context).isDark;
  final color = switch (category) {
    ExpenseCategory.breakfast => const Color(0xFFD6902D),
    ExpenseCategory.lunch => const Color(0xFFE0693F),
    ExpenseCategory.dinner => const Color(0xFF7060E8),
    ExpenseCategory.teaSnacks => const Color(0xFF2E9E74),
    ExpenseCategory.water => const Color(0xFF2A96D2),
    ExpenseCategory.drinks => const Color(0xFFC95B96),
    ExpenseCategory.localConveyance => const Color(0xFF3A7FE8),
    ExpenseCategory.busTrainFlight => const Color(0xFF7557DB),
    ExpenseCategory.hotel => const Color(0xFF0E8E6B),
    ExpenseCategory.parkingToll => const Color(0xFF5E7288),
    ExpenseCategory.fuel => const Color(0xFFC47B12),
    ExpenseCategory.other => const Color(0xFF6B7B8F),
  };
  return dark ? Color.lerp(color, Colors.white, 0.22)! : color;
}

class CategoryOrb extends StatelessWidget {
  const CategoryOrb({
    super.key,
    required this.category,
    this.size = 42,
    this.iconSize,
  });

  final ExpenseCategory category;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(context, category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Icon(
        categoryIcon(category),
        color: color,
        size: iconSize ?? size * 0.48,
      ),
    );
  }
}
