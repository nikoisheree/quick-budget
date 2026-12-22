import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

class BudgetStorage {
  static const _keyDailyBudget = 'daily_budget';
  static const _keyExpenses = 'expenses_json';
  static const _keyThemeMode = 'theme_mode';
  static const _keyCurrency = 'currency_symbol';

  static const String androidWidgetName = 'QuickBudgetWidgetProvider';

  Future<double> loadDailyBudget() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyDailyBudget) ?? 50.0;
  }

  Future<void> saveDailyBudget(double amount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyDailyBudget, amount);
  }

  Future<String> loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyCurrency) ?? 'RM';
  }

  Future<void> saveCurrency(String symbol) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCurrency, symbol);
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_keyThemeMode) ?? 'system';
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  Future<List<Expense>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyExpenses);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Expense.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveExpenses(List<Expense> expenses) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(expenses.map((e) => e.toJson()).toList());
    await prefs.setString(_keyExpenses, encoded);
  }

  Future<void> syncWidget({
    required double dailyBudget,
    required double spentToday,
    required String currency,
  }) async {
    final remaining = dailyBudget - spentToday;
    final progress = dailyBudget <= 0
        ? 0
        : ((spentToday / dailyBudget).clamp(0.0, 1.0) * 100).round();

    try {
      await HomeWidget.saveWidgetData<String>('currency', currency);
      await HomeWidget.saveWidgetData<String>(
        'remaining',
        remaining.toStringAsFixed(remaining.truncateToDouble() == remaining ? 0 : 2),
      );
      await HomeWidget.saveWidgetData<String>(
        'budget',
        dailyBudget.toStringAsFixed(dailyBudget.truncateToDouble() == dailyBudget ? 0 : 2),
      );
      await HomeWidget.saveWidgetData<String>(
        'spent',
        spentToday.toStringAsFixed(spentToday.truncateToDouble() == spentToday ? 0 : 2),
      );
      await HomeWidget.saveWidgetData<int>('progress', progress);
      await HomeWidget.saveWidgetData<bool>('is_over', remaining < 0);
      await HomeWidget.updateWidget(androidName: androidWidgetName);
    } catch (_) {
      // Safe no-op on non-Android platforms or during tests.
    }
  }
}
