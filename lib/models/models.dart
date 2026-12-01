import 'package:flutter/material.dart';

enum TransactionType {
  income,
  expense,
}

class TransactionItem {
  final String id;
  final String categoryId;
  final String categoryName;
  final String? subcategory;
  final double amount;
  final TransactionType type;
  final DateTime date;
  final String note;

  TransactionItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    this.subcategory,
    required this.amount,
    required this.type,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'subcategory': subcategory,
      'amount': amount,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'date': date.toIso8601String(),
      'note': note,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? 'other',
      categoryName: map['categoryName'] as String? ?? 'Khác',
      subcategory: map['subcategory'] as String?,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      type: map['type'] == 'income' ? TransactionType.income : TransactionType.expense,
      date: map['date'] != null ? DateTime.parse(map['date'] as String) : DateTime.now(),
      note: map['note'] as String? ?? '',
    );
  }
}

class ExpenseCategory {
  final String id;
  final String name;
  final String iconName;
  final Color color;
  final Color bgColor;
  final TransactionType type;
  final String description;

  ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.color,
    Color? bgColor,
    this.type = TransactionType.expense,
    this.description = '',
  }) : bgColor = bgColor ?? color.withValues(alpha: 0.16);
}

class PresetItem {
  final String id;
  final String categoryId;
  final String name;
  final double price;
  final double marketPrice;
  final String unit;
  final String? description;

  PresetItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.marketPrice,
    this.unit = 'lần',
    this.description,
  });

  PresetItem copyWith({
    String? name,
    double? price,
    double? marketPrice,
    String? unit,
    String? description,
  }) {
    return PresetItem(
      id: id,
      categoryId: categoryId,
      name: name ?? this.name,
      price: price ?? this.price,
      marketPrice: marketPrice ?? this.marketPrice,
      unit: unit ?? this.unit,
      description: description ?? this.description,
    );
  }
}

class SavingsGoal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String? icon;
  final String note;

  SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.icon,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'icon': icon,
      'note': note,
    };
  }

  factory SavingsGoal.fromMap(Map<String, dynamic> map) {
    return SavingsGoal(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      targetAmount: (map['targetAmount'] as num?)?.toDouble() ?? 0.0,
      currentAmount: (map['currentAmount'] as num?)?.toDouble() ?? 0.0,
      icon: map['icon'] as String?,
      note: map['note'] as String? ?? '',
    );
  }

  double get progressPercentage {
    if (targetAmount <= 0) return 0;
    final pct = (currentAmount / targetAmount) * 100;
    return pct > 100 ? 100 : pct;
  }

  SavingsGoal copyWith({
    String? name,
    double? targetAmount,
    double? currentAmount,
    String? icon,
    String? note,
  }) {
    return SavingsGoal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      icon: icon ?? this.icon,
      note: note ?? this.note,
    );
  }
}
