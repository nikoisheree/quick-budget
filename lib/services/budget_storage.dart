import 'dart:async';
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
  static const _keyBlurBalances = 'blur_balances';
  static const _keyLockHistoryEdit = 'lock_history_edit';
  static const _keyLastPaymentMethod = 'last_payment_method';
  static const _keyUpcomingFixedBills = 'upcoming_fixed_bills';
  static const _keyBackupReminderDismissed = 'backup_reminder_dismissed';

  static const String androidWidgetName = 'QuickBudgetWidgetProvider';

  SharedPreferences? _prefs;
  Future<void> _writeChain = Future.value();

  Future<SharedPreferences> get _instance async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeChain = _writeChain.catchError((_) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<bool> loadOnboarded() async {
    final prefs = await _instance;
    return prefs.getBool(_keyOnboarded) ?? false;
  }

  Future<void> saveOnboarded(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyOnboarded, value);
      });

  Future<String> loadProfileName() async {
    final prefs = await _instance;
    return prefs.getString(_keyProfileName) ?? '';
  }

  Future<void> saveProfileName(String name) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyProfileName, name);
      });

  Future<String> loadProfileAvatar() async {
    final prefs = await _instance;
    return prefs.getString(_keyProfileAvatar) ?? '😎';
  }

  Future<void> saveProfileAvatar(String avatar) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyProfileAvatar, avatar);
      });

  Future<double> loadDailyBudget() async {
    final prefs = await _instance;
    final val = prefs.getDouble(_keyDailyBudget) ?? 50.0;
    return (val.isFinite && val > 0) ? val : 50.0;
  }

  Future<void> saveDailyBudget(double amount) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setDouble(_keyDailyBudget, amount);
      });

  Future<String> loadCurrency() async {
    final prefs = await _instance;
    return prefs.getString(_keyCurrency) ?? 'RM';
  }

  Future<void> saveCurrency(String symbol) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyCurrency, symbol);
      });

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await _instance;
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

  Future<void> saveThemeMode(ThemeMode mode) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyThemeMode, mode.name);
      });

  Future<String> loadSarcasmLevel() async {
    final prefs = await _instance;
    final raw = prefs.getString(_keySarcasm) ?? 'Cheeky';
    if (raw == 'Off') return 'Gentle';
    if (raw == 'Mild') return 'Cheeky';
    return raw;
  }

  Future<void> saveSarcasmLevel(String level) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keySarcasm, level);
      });

  Future<String> loadResetDay() async {
    final prefs = await _instance;
    return prefs.getString(_keyResetDay) ?? 'Monday';
  }

  Future<void> saveResetDay(String day) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyResetDay, day);
      });

  Future<bool> loadRemindersEnabled() async {
    final prefs = await _instance;
    return prefs.getBool(_keyReminders) ?? true;
  }

  Future<void> saveRemindersEnabled(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyReminders, value);
      });

  Future<bool> loadAdvisoryEnabled() async {
    final prefs = await _instance;
    return prefs.getBool(_keyAdvisory) ?? true;
  }

  Future<void> saveAdvisoryEnabled(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyAdvisory, value);
      });

  Future<bool> loadRewardsEnabled() async {
    final prefs = await _instance;
    return prefs.getBool(_keyRewards) ?? true;
  }

  Future<void> saveRewardsEnabled(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyRewards, value);
      });

  Future<bool> loadBlurBalances() async {
    final prefs = await _instance;
    return prefs.getBool(_keyBlurBalances) ?? false;
  }

  Future<void> saveBlurBalances(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyBlurBalances, value);
      });

  Future<bool> loadLockHistoryEdit() async {
    final prefs = await _instance;
    return prefs.getBool(_keyLockHistoryEdit) ?? false;
  }

  Future<void> saveLockHistoryEdit(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyLockHistoryEdit, value);
      });

  Future<String> loadLastPaymentMethod() async {
    final prefs = await _instance;
    final val = prefs.getString(_keyLastPaymentMethod) ?? 'Cash';
    return val.trim().isEmpty ? 'Cash' : val;
  }

  Future<void> saveLastPaymentMethod(String method) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyLastPaymentMethod, method);
      });

  Future<double> loadUpcomingFixedBills() async {
    final prefs = await _instance;
    final val = prefs.getDouble(_keyUpcomingFixedBills) ?? 0.0;
    return (val.isFinite && val >= 0) ? val : 0.0;
  }

  Future<void> saveUpcomingFixedBills(double amount) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setDouble(_keyUpcomingFixedBills, amount);
      });

  Future<bool> loadBackupReminderDismissed() async {
    final prefs = await _instance;
    return prefs.getBool(_keyBackupReminderDismissed) ?? false;
  }

  Future<void> saveBackupReminderDismissed(bool value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setBool(_keyBackupReminderDismissed, value);
      });

  Future<double> loadSavedBank() async {
    final prefs = await _instance;
    final val = prefs.getDouble(_keySavedBank) ?? 0.0;
    return (val.isFinite && val >= 0) ? val : 0.0;
  }

  Future<void> saveSavedBank(double value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setDouble(_keySavedBank, value);
      });

  Future<int> loadStreak() async {
    final prefs = await _instance;
    final val = prefs.getInt(_keyStreak) ?? 0;
    return val >= 0 ? val : 0;
  }

  Future<void> saveStreak(int value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setInt(_keyStreak, value);
      });

  Future<String> loadLastCompletedDay() async {
    final prefs = await _instance;
    return prefs.getString(_keyLastDay) ?? '';
  }

  Future<void> saveLastCompletedDay(String value) => _enqueue(() async {
        final prefs = await _instance;
        await prefs.setString(_keyLastDay, value);
      });

  Future<Set<String>> loadDaySet(bool saved) async {
    final prefs = await _instance;
    final key = saved ? _keySavedDays : _keyOverDays;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        await prefs.setString('${key}_corrupt_backup', raw);
        return {};
      }
      final result = <String>{};
      for (final entry in decoded) {
        if (entry is String && entry.isNotEmpty) {
          result.add(entry);
        }
      }
      return result;
    } catch (_) {
      await prefs.setString('${key}_corrupt_backup', raw);
      return {};
    }
  }

  Future<void> saveDaySet(bool saved, Set<String> days) {
    final snapshot = days.toList();
    return _enqueue(() async {
      final prefs = await _instance;
      await prefs.setString(
        saved ? _keySavedDays : _keyOverDays,
        jsonEncode(snapshot),
      );
    });
  }

  Future<List<Expense>> loadExpenses() async {
    final prefs = await _instance;
    final raw = prefs.getString(_keyExpenses);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        await prefs.setString('${_keyExpenses}_corrupt_backup', raw);
        return [];
      }
      final items = <Expense>[];
      final seenIds = <String>{};
      var hadCorrupt = false;
      for (final item in decoded) {
        if (item is! Map) {
          hadCorrupt = true;
          continue;
        }
        try {
          final parsed = Expense.fromJson(Map<String, dynamic>.from(item));
          if (seenIds.add(parsed.id)) {
            items.add(parsed);
          }
        } catch (_) {
          hadCorrupt = true;
        }
      }
      if (hadCorrupt) {
        await prefs.setString('${_keyExpenses}_corrupt_backup', raw);
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      await prefs.setString('${_keyExpenses}_corrupt_backup', raw);
      return [];
    }
  }

  Future<void> saveExpenses(List<Expense> expenses) {
    final encoded = jsonEncode(expenses.map((e) => e.toJson()).toList());
    return _enqueue(() async {
      final prefs = await _instance;
      await prefs.setString(_keyExpenses, encoded);
    });
  }

  Future<List<QuickLogShortcut>> loadQuickLogs() async {
    final prefs = await _instance;
    final raw = prefs.getString(_keyQuickLogs);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        await prefs.setString('${_keyQuickLogs}_corrupt_backup', raw);
        return [];
      }
      final items = <QuickLogShortcut>[];
      final seenIds = <String>{};
      var hadCorrupt = false;
      for (final item in decoded) {
        if (item is! Map) {
          hadCorrupt = true;
          continue;
        }
        try {
          final parsed =
              QuickLogShortcut.fromJson(Map<String, dynamic>.from(item));
          if (seenIds.add(parsed.id)) {
            items.add(parsed);
          }
        } catch (_) {
          hadCorrupt = true;
        }
      }
      if (hadCorrupt) {
        await prefs.setString('${_keyQuickLogs}_corrupt_backup', raw);
      }
      return items;
    } catch (_) {
      await prefs.setString('${_keyQuickLogs}_corrupt_backup', raw);
      return [];
    }
  }

  Future<void> saveQuickLogs(List<QuickLogShortcut> items) {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    return _enqueue(() async {
      final prefs = await _instance;
      await prefs.setString(_keyQuickLogs, encoded);
    });
  }

  Future<void> clearAll() => _enqueue(() async {
        final prefs = await _instance;
        await prefs.clear();
        try {
          await HomeWidget.saveWidgetData<String>('currency', 'RM');
          await HomeWidget.saveWidgetData<String>('remaining', '50');
          await HomeWidget.saveWidgetData<String>('budget', '50');
          await HomeWidget.saveWidgetData<String>('spent', '0');
          await HomeWidget.saveWidgetData<int>('progress', 0);
          await HomeWidget.saveWidgetData<bool>('is_over', false);
          await HomeWidget.saveWidgetData<String>('last_updated_day', _todayKey());
          await HomeWidget.updateWidget(androidName: androidWidgetName);
        } catch (_) {
          // Safe no-op on non-Android platforms or during tests.
        }
      });

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> syncWidget({
    required double dailyBudget,
    required double spentToday,
    required String currency,
    String paceLabel = 'On Track',
    int streak = 0,
    String moodEmoji = '😎',
    bool blurBalances = false,
  }) async {
    final safeBudget =
        dailyBudget.isFinite && dailyBudget >= 0 ? dailyBudget : 0.0;
    final safeSpent = spentToday.isFinite && spentToday >= 0 ? spentToday : 0.0;
    final remaining = safeBudget - safeSpent;
    final ratio =
        safeBudget <= 0 ? 0.0 : (safeSpent / safeBudget).clamp(0.0, 1.0);
    final progress = ratio.isFinite ? (ratio * 100).round() : 0;

    try {
      await HomeWidget.saveWidgetData<String>('currency', currency);
      await HomeWidget.saveWidgetData<String>(
        'remaining',
        remaining.toStringAsFixed(
          remaining.truncateToDouble() == remaining ? 0 : 2,
        ),
      );
      await HomeWidget.saveWidgetData<String>(
        'budget',
        safeBudget.toStringAsFixed(
          safeBudget.truncateToDouble() == safeBudget ? 0 : 2,
        ),
      );
      await HomeWidget.saveWidgetData<String>(
        'spent',
        safeSpent.toStringAsFixed(
          safeSpent.truncateToDouble() == safeSpent ? 0 : 2,
        ),
      );
      await HomeWidget.saveWidgetData<int>('progress', progress);
      await HomeWidget.saveWidgetData<bool>('is_over', remaining < 0);
      await HomeWidget.saveWidgetData<String>('pace_label', paceLabel);
      await HomeWidget.saveWidgetData<int>('streak', streak >= 0 ? streak : 0);
      await HomeWidget.saveWidgetData<String>('mood_emoji', moodEmoji);
      await HomeWidget.saveWidgetData<bool>('blur_balances', blurBalances);
      await HomeWidget.saveWidgetData<String>('last_updated_day', _todayKey());
      await HomeWidget.updateWidget(androidName: androidWidgetName);
    } catch (_) {
      // Safe no-op on non-Android platforms or during tests.
    }
  }
}
