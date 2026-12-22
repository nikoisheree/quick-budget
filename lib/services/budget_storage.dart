import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

class BudgetStorage {
  static const _keyOnboarded = 'onboarded';
  static const _keyProfileName = 'profile_name';
  static const _keyProfileAvatar = 'profile_avatar';
  static const _keyDailyBudget = 'daily_budget';
  static const _keyExpenses = 'expenses_json';
  static const _keyQuickLogs = 'quick_logs_json';
  static const _keyThemeMode = 'theme_mode';
  static const _keyCurrency = 'currency_symbol';
  static const _keySarcasm = 'sarcasm_level';
  static const _keyResetDay = 'reset_day';
  static const _keyReminders = 'reminders_enabled';
  static const _keyAdvisory = 'advisory_enabled';
  static const _keyRewards = 'rewards_enabled';
  static const _keySavedBank = 'saved_bank';
  static const _keyStreak = 'streak_count';
  static const _keyLastDay = 'last_completed_day';
  static const _keySavedDays = 'saved_days_json';
  static const _keyOverDays = 'over_days_json';

  static const String androidWidgetName = 'QuickBudgetWidgetProvider';

  Future<bool> loadOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboarded) ?? false;
  }

  Future<void> saveOnboarded(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboarded, value);
  }

  Future<String> loadProfileName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyProfileName) ?? '';
  }

  Future<void> saveProfileName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProfileName, name);
  }

  Future<String> loadProfileAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyProfileAvatar) ?? '😎';
  }

  Future<void> saveProfileAvatar(String avatar) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProfileAvatar, avatar);
  }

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

  Future<String> loadSarcasmLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySarcasm) ?? 'Savage';
  }

  Future<void> saveSarcasmLevel(String level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySarcasm, level);
  }

  Future<String> loadResetDay() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyResetDay) ?? 'Monday';
  }

  Future<void> saveResetDay(String day) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyResetDay, day);
  }

  Future<bool> loadRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyReminders) ?? true;
  }

  Future<void> saveRemindersEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyReminders, value);
  }

  Future<bool> loadAdvisoryEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAdvisory) ?? true;
  }

  Future<void> saveAdvisoryEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAdvisory, value);
  }

  Future<bool> loadRewardsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRewards) ?? true;
  }

  Future<void> saveRewardsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRewards, value);
  }

  Future<double> loadSavedBank() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keySavedBank) ?? 0.0;
  }

  Future<void> saveSavedBank(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keySavedBank, value);
  }

  Future<int> loadStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyStreak) ?? 0;
  }

  Future<void> saveStreak(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyStreak, value);
  }

  Future<String> loadLastCompletedDay() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLastDay) ?? '';
  }

  Future<void> saveLastCompletedDay(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastDay, value);
  }

  Future<Set<String>> loadDaySet(bool saved) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(saved ? _keySavedDays : _keyOverDays);
    if (raw == null || raw.isEmpty) return {};
    try {
      return (jsonDecode(raw) as List<dynamic>).map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> saveDaySet(bool saved, Set<String> days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      saved ? _keySavedDays : _keyOverDays,
      jsonEncode(days.toList()),
    );
  }

  Future<List<Expense>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyExpenses);
    if (raw == null || raw.isEmpty) return [];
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

  Future<List<QuickLogShortcut>> loadQuickLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyQuickLogs);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => QuickLogShortcut.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveQuickLogs(List<QuickLogShortcut> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyQuickLogs,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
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
