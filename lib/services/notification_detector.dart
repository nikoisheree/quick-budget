import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/expense.dart';

class DetectedExpense {
  const DetectedExpense({
    required this.amount,
    required this.category,
    required this.note,
    required this.timestamp,
  });

  final double amount;
  final ExpenseCategory category;
  final String note;
  final DateTime timestamp;
}

class NotificationDetector {
  static const _channel = MethodChannel('com.example.quick_budget/notifications');

  Future<bool> isAccessGranted() async {
    try {
      return await _channel.invokeMethod<bool>('isAccessGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAccessSettings() async {
    try {
      await _channel.invokeMethod<void>('openAccessSettings');
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setAutoDetectEnabled',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  Future<List<DetectedExpense>> consumeDetectedExpenses() async {
    try {
      final raw = await _channel.invokeMethod<String>('consumeDetectedExpenses');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = item as Map<String, dynamic>;
        return DetectedExpense(
          amount: (map['amount'] as num).toDouble(),
          category: ExpenseCategory.fromName(map['category'] as String? ?? 'other'),
          note: map['note'] as String? ?? 'Auto-detected payment',
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (map['timestamp'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }
}
