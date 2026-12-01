import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

DateTime _parseDateTime(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.now();
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return DateTime.now();
}

enum TransactionType {
  income,
  expense,
}

class MonthlyAccumulationSummary {
  final int year;
  final int month;
  final double totalIncome;
  final double totalExpense;
  final double previousCumulative;
  final bool isCurrentMonth;

  MonthlyAccumulationSummary({
    required this.year,
    required this.month,
    required this.totalIncome,
    required this.totalExpense,
    required this.previousCumulative,
    required this.isCurrentMonth,
  });

  double get monthlyNet => totalIncome - totalExpense;
  double get cumulativeTotal => previousCumulative + monthlyNet;
  String get monthLabel => '${month.toString().padLeft(2, '0')}/$year';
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
  final String? savingsGoalId;

  TransactionItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    this.subcategory,
    required this.amount,
    required this.type,
    required this.date,
    this.note = '',
    this.savingsGoalId,
  });

  TransactionItem copyWith({
    String? id,
    String? categoryId,
    String? categoryName,
    String? subcategory,
    double? amount,
    TransactionType? type,
    DateTime? date,
    String? note,
    String? savingsGoalId,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      subcategory: subcategory ?? this.subcategory,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      note: note ?? this.note,
      savingsGoalId: savingsGoalId ?? this.savingsGoalId,
    );
  }

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'categoryId': categoryId,
      'categoryName': categoryName,
      'subcategory': subcategory,
      'amount': amount,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'date': Timestamp.fromDate(date),
      'note': note,
      'savingsGoalId': savingsGoalId,
      'updatedAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(DateTime.now()),
    };
  }

  factory TransactionItem.fromMap(String id, Map<String, dynamic> map) {
    final typeRaw = map['type'] as String? ?? 'expense';
    return TransactionItem(
      id: id,
      categoryId: map['categoryId'] as String? ?? 'other',
      categoryName: map['categoryName'] as String? ?? 'Chi tiêu khác',
      subcategory: map['subcategory'] as String?,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      type: typeRaw == 'income' ? TransactionType.income : TransactionType.expense,
      date: _parseDateTime(map['date']),
      note: map['note'] as String? ?? '',
      savingsGoalId: map['savingsGoalId'] as String?,
    );
  }

  factory TransactionItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return TransactionItem.fromMap(doc.id, doc.data() ?? const {});
  }
}

class ExpenseCategory {
  final String id;
  final String name;
  final String iconName;
  final Color color;
  final String description;
  final TransactionType type;

  ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.color,
    this.description = '',
    this.type = TransactionType.expense,
  });

  Color get bgColor => color.withValues(alpha: 0.16);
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

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'categoryId': categoryId,
      'name': name,
      'price': price,
      'marketPrice': marketPrice,
      'unit': unit,
      'description': description,
      'updatedAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(DateTime.now()),
    };
  }

  factory PresetItem.fromMap(String id, Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0.0;
    return PresetItem(
      id: id,
      categoryId: map['categoryId'] as String? ?? 'other',
      name: map['name'] as String? ?? '',
      price: price,
      marketPrice: (map['marketPrice'] as num?)?.toDouble() ?? price,
      unit: map['unit'] as String? ?? 'lần',
      description: map['description'] as String?,
    );
  }

  factory PresetItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return PresetItem.fromMap(doc.id, doc.data() ?? const {});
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

  double get progressPercentage => progressForAmount(currentAmount);

  double progressForAmount(double accumulatedAmount) {
    if (targetAmount <= 0 || accumulatedAmount <= 0) return 0;
    final pct = (accumulatedAmount / targetAmount) * 100;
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

  Map<String, dynamic> toMap({bool useServerTimestamp = false}) {
    return {
      'name': name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'icon': icon,
      'note': note,
      'updatedAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(DateTime.now()),
    };
  }

  factory SavingsGoal.fromMap(String id, Map<String, dynamic> map) {
    return SavingsGoal(
      id: id,
      name: map['name'] as String? ?? 'Quỹ tiết kiệm',
      targetAmount: (map['targetAmount'] as num?)?.toDouble() ?? 0.0,
      currentAmount: (map['currentAmount'] as num?)?.toDouble() ?? 0.0,
      icon: map['icon'] as String?,
      note: map['note'] as String? ?? '',
    );
  }

  factory SavingsGoal.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return SavingsGoal.fromMap(doc.id, doc.data() ?? const {});
  }
}
