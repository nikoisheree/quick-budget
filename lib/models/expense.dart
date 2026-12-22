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
  });

  final String id;
  final ExpenseCategory category;
  final double amount;
  final DateTime createdAt;
  final String note;

  Expense copyWith({
    String? id,
    ExpenseCategory? category,
    double? amount,
    DateTime? createdAt,
    String? note,
  }) {
    return Expense(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'amount': amount,
      'createdAt': createdAt.toIso8601String(),
      'note': note,
    };
  }

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      category: ExpenseCategory.fromName(json['category'] as String? ?? 'other'),
      amount: (json['amount'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      note: json['note'] as String? ?? '',
    );
  }
}
