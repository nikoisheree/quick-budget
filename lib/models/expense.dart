import 'package:flutter/material.dart';

enum ExpenseCategory {
  food(
    label: 'Food',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFEF6C00),
    quickAmounts: [5, 10, 15, 20],
  ),
  coffee(
    label: 'Coffee',
    icon: Icons.coffee_rounded,
    color: Color(0xFF6D4C41),
    quickAmounts: [4, 8, 12, 16],
  ),
  fuel(
    label: 'Fuel',
    icon: Icons.local_gas_station_rounded,
    color: Color(0xFF1E88E5),
    quickAmounts: [10, 20, 30, 50],
  ),
  transport(
    label: 'Transport',
    icon: Icons.directions_car_rounded,
    color: Color(0xFF00897B),
    quickAmounts: [3, 5, 10, 20],
  ),
  groceries(
    label: 'Groceries',
    icon: Icons.shopping_cart_rounded,
    color: Color(0xFF43A047),
    quickAmounts: [15, 30, 50, 80],
  ),
  bills(
    label: 'Bills',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFF57C00),
    quickAmounts: [20, 50, 100, 150],
  ),
  shopping(
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFFE91E63),
    quickAmounts: [15, 30, 60, 100],
  ),
  health(
    label: 'Health',
    icon: Icons.medical_services_rounded,
    color: Color(0xFF0097A7),
    quickAmounts: [10, 25, 50, 100],
  ),
  other(
    label: 'Other',
    icon: Icons.category_rounded,
    color: Color(0xFF8E24AA),
    quickAmounts: [5, 10, 25, 50],
  );

  const ExpenseCategory({
    required this.label,
    required this.icon,
    required this.color,
    required this.quickAmounts,
  });

  final String label;
  final IconData icon;
  final Color color;
  final List<double> quickAmounts;

  static ExpenseCategory fromName(String name) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == name,
      orElse: () => ExpenseCategory.other,
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.createdAt,
    this.note = '',
    this.paymentMethod = 'Cash',
    this.isSavingsTransfer = false,
  });

  final String id;
  final ExpenseCategory category;
  final double amount;
  final DateTime createdAt;
  final String note;
  final String paymentMethod;
  final bool isSavingsTransfer;

  Expense copyWith({
    String? id,
    ExpenseCategory? category,
    double? amount,
    DateTime? createdAt,
    String? note,
    String? paymentMethod,
    bool? isSavingsTransfer,
  }) {
    return Expense(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isSavingsTransfer: isSavingsTransfer ?? this.isSavingsTransfer,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'amount': amount,
      'createdAt': createdAt.toIso8601String(),
      'note': note,
      'paymentMethod': paymentMethod,
      'isSavingsTransfer': isSavingsTransfer,
    };
  }

  factory Expense.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Expense id must be a non-empty string.');
    }

    final rawAmount = json['amount'];
    if (rawAmount is! num) {
      throw const FormatException('Expense amount must be numeric.');
    }
    final amount = rawAmount.toDouble();
    if (!amount.isFinite || amount <= 0) {
      throw const FormatException('Expense amount must be finite and > 0.');
    }

    final rawDate = json['createdAt'];
    final parsedDate = rawDate is String ? DateTime.tryParse(rawDate) : null;
    if (parsedDate == null) {
      throw const FormatException('Expense createdAt must be a valid ISO date.');
    }

    return Expense(
      id: id,
      category: ExpenseCategory.fromName(json['category'] as String? ?? 'other'),
      amount: amount,
      createdAt: parsedDate.toLocal(),
      note: json['note'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      isSavingsTransfer: json['isSavingsTransfer'] as bool? ?? false,
    );
  }
}

class QuickLogShortcut {
  const QuickLogShortcut({
    required this.id,
    required this.category,
    required this.amount,
    required this.label,
  });

  final String id;
  final ExpenseCategory category;
  final double amount;
  final String label;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'amount': amount,
      'label': label,
    };
  }

  factory QuickLogShortcut.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('QuickLogShortcut id must be non-empty.');
    }

    final rawAmount = json['amount'];
    if (rawAmount is! num) {
      throw const FormatException('QuickLogShortcut amount must be numeric.');
    }
    final amount = rawAmount.toDouble();
    if (!amount.isFinite || amount <= 0) {
      throw const FormatException(
        'QuickLogShortcut amount must be finite and > 0.',
      );
    }

    final category =
        ExpenseCategory.fromName(json['category'] as String? ?? 'other');
    final rawLabel = (json['label'] as String?)?.trim() ?? '';
    return QuickLogShortcut(
      id: id,
      category: category,
      amount: amount,
      label: rawLabel.isEmpty ? category.label : rawLabel,
    );
  }
}
