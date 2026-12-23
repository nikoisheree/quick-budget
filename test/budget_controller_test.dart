import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_budget/models/expense.dart';
import 'package:quick_budget/services/budget_storage.dart';
import 'package:quick_budget/state/budget_controller.dart';

class _FakeStorage extends BudgetStorage {
  bool onboarded = false;
  String profileName = '';
  String profileAvatar = '😎';
  double budget = 50.0;
  String currency = 'RM';
  ThemeMode themeMode = ThemeMode.system;
  String sarcasmLevel = 'Savage';
  String resetDay = 'Monday';
  bool reminders = true;
  bool advisory = true;
  bool rewards = true;
  double savedBank = 0.0;
  int streak = 0;
  String lastDay = '';
  Set<String> savedDays = {};
  Set<String> overDays = {};
  List<Expense> items = [];
  List<QuickLogShortcut> quickLogs = [];

  @override
  Future<bool> loadOnboarded() async => onboarded;
  @override
  Future<void> saveOnboarded(bool value) async => onboarded = value;
  @override
  Future<String> loadProfileName() async => profileName;
  @override
  Future<void> saveProfileName(String name) async => profileName = name;
  @override
  Future<String> loadProfileAvatar() async => profileAvatar;
  @override
  Future<void> saveProfileAvatar(String avatar) async => profileAvatar = avatar;
  @override
  Future<double> loadDailyBudget() async => budget;
  @override
  Future<void> saveDailyBudget(double amount) async => budget = amount;
  @override
  Future<String> loadCurrency() async => currency;
  @override
  Future<void> saveCurrency(String symbol) async => currency = symbol;
  @override
  Future<ThemeMode> loadThemeMode() async => themeMode;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async => themeMode = mode;
  @override
  Future<String> loadSarcasmLevel() async => sarcasmLevel;
  @override
  Future<void> saveSarcasmLevel(String level) async => sarcasmLevel = level;
  @override
  Future<String> loadResetDay() async => resetDay;
  @override
  Future<void> saveResetDay(String day) async => resetDay = day;
  @override
  Future<bool> loadRemindersEnabled() async => reminders;
  @override
  Future<void> saveRemindersEnabled(bool value) async => reminders = value;
  @override
  Future<bool> loadAdvisoryEnabled() async => advisory;
  @override
  Future<void> saveAdvisoryEnabled(bool value) async => advisory = value;
  @override
  Future<bool> loadRewardsEnabled() async => rewards;
  @override
  Future<void> saveRewardsEnabled(bool value) async => rewards = value;
  @override
  Future<double> loadSavedBank() async => savedBank;
  @override
  Future<void> saveSavedBank(double value) async => savedBank = value;
  @override
  Future<int> loadStreak() async => streak;
  @override
  Future<void> saveStreak(int value) async => streak = value;
  @override
  Future<String> loadLastCompletedDay() async => lastDay;
  @override
  Future<void> saveLastCompletedDay(String value) async => lastDay = value;
  @override
  Future<Set<String>> loadDaySet(bool saved) async =>
      saved ? savedDays : overDays;
  @override
  Future<void> saveDaySet(bool saved, Set<String> days) async {
    if (saved) {
      savedDays = days;
    } else {
      overDays = days;
    }
  }
  @override
  Future<List<Expense>> loadExpenses() async => items;
  @override
  Future<void> saveExpenses(List<Expense> expenses) async => items = expenses;
  @override
  Future<List<QuickLogShortcut>> loadQuickLogs() async => quickLogs;
  @override
  Future<void> saveQuickLogs(List<QuickLogShortcut> list) async =>
      quickLogs = list;
  @override
  Future<void> clearAll() async {
    onboarded = false;
    profileName = '';
    profileAvatar = '😎';
    budget = 50.0;
    currency = 'RM';
    themeMode = ThemeMode.system;
    sarcasmLevel = 'Savage';
    resetDay = 'Monday';
    reminders = true;
    advisory = true;
    rewards = true;
    savedBank = 0.0;
    streak = 0;
    lastDay = '';
    savedDays = {};
    overDays = {};
    items = [];
    quickLogs = [];
  }
  @override
  Future<void> syncWidget({
    required double dailyBudget,
    required double spentToday,
    required String currency,
  }) async {}
}

void main() {
  test('starts at zero and supports onboarding, quick log, add/edit/delete',
      () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();

    // Fresh download starts at strictly zero
    expect(controller.onboarded, false);
    expect(controller.streak, 0);
    expect(controller.savedBank, 0.0);
    expect(controller.unlockedBadgeCount, 0);
    expect(controller.xp, 0);
    expect(controller.quickLogs, isEmpty);

    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );
    expect(controller.onboarded, true);
    expect(controller.profileName, 'Alex');

    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 12.5,
      note: 'Lunch',
      paymentMethod: 'QR',
      suggestQuickLog: true,
    );
    expect(controller.spentToday, 12.5);
    expect(controller.remainingToday, 37.5);
    expect(controller.pendingQuickSuggest, isNotNull);

    await controller.acceptQuickSuggest();
    expect(controller.quickLogs.length, 1);

    final added = controller.expenses.first;
    await controller.updateExpense(added.copyWith(amount: 20.0));
    expect(controller.spentToday, 20.0);
    expect(controller.remainingToday, 30.0);

    await controller.deleteExpense(added.id);
    expect(controller.spentToday, 0.0);
    expect(controller.remainingToday, 50.0);
  });

  test('ignores invalid amounts (NaN, Infinity, negative, zero)', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: double.nan,
    );
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: double.infinity,
    );
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: -5.0,
    );
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 0.0,
    );
    expect(controller.expenses, isEmpty);
    expect(controller.spentToday, 0.0);

    await controller.setDailyBudget(double.nan);
    await controller.setDailyBudget(double.infinity);
    await controller.setDailyBudget(-10.0);
    expect(controller.dailyBudget, 50.0);
  });

  test('computes monthlyUsed and monthlySaved accurately', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 20.0,
      createdAt: DateTime(2025, 3, 1, 12, 0),
    );
    await controller.addExpense(
      category: ExpenseCategory.coffee,
      amount: 15.0,
      createdAt: DateTime(2025, 3, 2, 9, 0),
    );
    await controller.addExpense(
      category: ExpenseCategory.fuel,
      amount: 60.0,
      createdAt: DateTime(2025, 3, 3, 18, 0),
    );
    await controller.addExpense(
      category: ExpenseCategory.other,
      amount: 10.0,
      createdAt: DateTime(2025, 2, 28, 10, 0),
    );

    expect(controller.monthlyUsed(2025, 3), 95.0);
    expect(controller.monthlySaved(2025, 3), 65.0);
    expect(controller.monthlyUsed(2025, 2), 10.0);
    expect(controller.monthlySaved(2025, 2), 40.0);
  });

  test('prevents duplicate Quick Log shortcuts on acceptQuickSuggest', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    await controller.addExpense(
      category: ExpenseCategory.coffee,
      amount: 8.0,
      note: 'Latte',
      suggestQuickLog: true,
    );
    await controller.acceptQuickSuggest();
    expect(controller.quickLogs.length, 1);

    await controller.addExpense(
      category: ExpenseCategory.coffee,
      amount: 8.0,
      note: 'Latte',
      suggestQuickLog: true,
    );
    await controller.acceptQuickSuggest();
    expect(controller.quickLogs.length, 1);
  });

  test('clearTodayExpenses removes only today and keeps past days', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 18.0,
      note: 'Yesterday meal',
      createdAt: yesterday,
    );
    await controller.addExpense(
      category: ExpenseCategory.coffee,
      amount: 9.0,
      note: 'Today coffee',
    );
    expect(controller.expenses.length, 2);
    expect(controller.spentToday, 9.0);

    await controller.clearTodayExpenses();
    expect(controller.expenses.length, 1);
    expect(controller.expenses.first.note, 'Yesterday meal');
    expect(controller.spentToday, 0.0);
    expect(controller.remainingToday, 50.0);
  });
}
