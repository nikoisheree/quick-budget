import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../services/budget_storage.dart';

class BudgetController extends ChangeNotifier {
  BudgetController({BudgetStorage? storage}) : _storage = storage ?? BudgetStorage();

  final BudgetStorage _storage;
  final _uuid = const Uuid();

  double _dailyBudget = 50.0;
  String _currency = 'RM';
  ThemeMode _themeMode = ThemeMode.system;
  List<Expense> _expenses = [];
  bool _initialized = false;

  double get dailyBudget => _dailyBudget;
  String get currency => _currency;
  ThemeMode get themeMode => _themeMode;
  List<Expense> get expenses => List.unmodifiable(_expenses);
  bool get initialized => _initialized;

  List<Expense> get todayExpenses {
    final now = DateTime.now();
    return _expenses
        .where((e) =>
            e.createdAt.year == now.year &&
            e.createdAt.month == now.month &&
            e.createdAt.day == now.day)
        .toList();
  }

  double get spentToday =>
      todayExpenses.fold(0.0, (sum, item) => sum + item.amount);

  double get remainingToday => _dailyBudget - spentToday;

  double get progressToday {
    if (_dailyBudget <= 0) return 0.0;
    return (spentToday / _dailyBudget).clamp(0.0, 1.0);
  }

  bool get isOverBudget => remainingToday < 0;

  Map<DateTime, List<Expense>> get groupedExpenses {
    final map = <DateTime, List<Expense>>{};
    for (final expense in _expenses) {
      final day = DateTime(
        expense.createdAt.year,
        expense.createdAt.month,
        expense.createdAt.day,
      );
      map.putIfAbsent(day, () => []).add(expense);
    }
    return map;
  }

  Future<void> init() async {
    _dailyBudget = await _storage.loadDailyBudget();
    _currency = await _storage.loadCurrency();
    _themeMode = await _storage.loadThemeMode();
    _expenses = await _storage.loadExpenses();
    _initialized = true;
    notifyListeners();
    await _syncWidget();
  }

  Future<void> setDailyBudget(double amount) async {
    if (amount <= 0) return;
    _dailyBudget = amount;
    notifyListeners();
    await _storage.saveDailyBudget(amount);
    await _syncWidget();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }

  Future<void> addExpense({
    required ExpenseCategory category,
    required double amount,
    String note = '',
    DateTime? createdAt,
  }) async {
    if (amount <= 0) return;
    final expense = Expense(
      id: _uuid.v4(),
      category: category,
      amount: amount,
      note: note.trim(),
      createdAt: createdAt ?? DateTime.now(),
    );
    _expenses = [expense, ..._expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> updateExpense(Expense updated) async {
    final index = _expenses.indexWhere((e) => e.id == updated.id);
    if (index == -1) return;
    _expenses = List.of(_expenses)..[index] = updated;
    _expenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> deleteExpense(String id) async {
    _expenses = _expenses.where((e) => e.id != id).toList();
    notifyListeners();
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  String formatAmount(double amount) {
    final abs = amount.abs();
    final formatted = abs.truncateToDouble() == abs
        ? abs.toStringAsFixed(0)
        : abs.toStringAsFixed(2);
    return amount < 0 ? '-$_currency$formatted' : '$_currency$formatted';
  }

  Future<void> _syncWidget() async {
    await _storage.syncWidget(
      dailyBudget: _dailyBudget,
      spentToday: spentToday,
      currency: _currency,
    );
  }
}
