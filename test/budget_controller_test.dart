import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_budget/models/expense.dart';
import 'package:quick_budget/services/backup_service.dart';
import 'package:quick_budget/services/budget_storage.dart';
import 'package:quick_budget/services/receipt_parser.dart';
import 'package:quick_budget/state/budget_controller.dart';

class _FakeStorage extends BudgetStorage {
  bool onboarded = false;
  String profileName = '';
  String profileAvatar = '😎';
  double budget = 50.0;
  String currency = 'RM';
  ThemeMode themeMode = ThemeMode.system;
  String sarcasmLevel = 'Cheeky';
  String resetDay = 'Monday';
  bool reminders = true;
  bool advisory = true;
  bool rewards = true;
  bool blurBalances = false;
  bool lockHistoryEdit = false;
  String lastPaymentMethod = 'Cash';
  double upcomingFixedBills = 0.0;
  bool backupReminderDismissed = false;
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
  Future<bool> loadBlurBalances() async => blurBalances;
  @override
  Future<void> saveBlurBalances(bool value) async => blurBalances = value;
  @override
  Future<bool> loadLockHistoryEdit() async => lockHistoryEdit;
  @override
  Future<void> saveLockHistoryEdit(bool value) async => lockHistoryEdit = value;
  @override
  Future<String> loadLastPaymentMethod() async => lastPaymentMethod;
  @override
  Future<void> saveLastPaymentMethod(String method) async =>
      lastPaymentMethod = method;
  @override
  Future<double> loadUpcomingFixedBills() async => upcomingFixedBills;
  @override
  Future<void> saveUpcomingFixedBills(double amount) async =>
      upcomingFixedBills = amount;
  @override
  Future<bool> loadBackupReminderDismissed() async => backupReminderDismissed;
  @override
  Future<void> saveBackupReminderDismissed(bool value) async =>
      backupReminderDismissed = value;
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
    sarcasmLevel = 'Cheeky';
    resetDay = 'Monday';
    reminders = true;
    advisory = true;
    rewards = true;
    blurBalances = false;
    lockHistoryEdit = false;
    lastPaymentMethod = 'Cash';
    upcomingFixedBills = 0.0;
    backupReminderDismissed = false;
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

  test('computes effectiveRemaining and budgetPace with upcomingFixedBills',
      () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 100.0,
    );

    expect(controller.effectiveRemaining, 100.0);
    expect(controller.budgetPace, BudgetPace.onTrack);
    expect(controller.paceLabel, 'On Track');

    await controller.setUpcomingFixedBills(20.0);
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 10.0,
    );
    expect(controller.remainingToday, 90.0);
    expect(controller.effectiveRemaining, 70.0);

    // Overspending past effectiveRemaining pushes pace to over or tight
    await controller.addExpense(
      category: ExpenseCategory.shopping,
      amount: 80.0,
    );
    expect(controller.remainingToday, 10.0);
    expect(controller.effectiveRemaining, -10.0);
    expect(controller.budgetPace, BudgetPace.over);
    expect(controller.paceLabel, 'Over');

    // Reset bills and test tight band (remaining < 15% of budget)
    await controller.setUpcomingFixedBills(0.0);
    expect(controller.effectiveRemaining, 10.0);
    expect(controller.budgetPace, BudgetPace.tight);
    expect(controller.paceLabel, 'Tight');
  });

  test('settleCompletedDays rolls over past days once and guards duplicates',
      () async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1, 14, 0);
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2, 12, 0);

    final storage = _FakeStorage()
      ..onboarded = true
      ..budget = 50.0
      ..items = [
        Expense(
          id: 'e-1',
          category: ExpenseCategory.food,
          amount: 20.0,
          createdAt: twoDaysAgo,
        ),
        Expense(
          id: 'e-2',
          category: ExpenseCategory.shopping,
          amount: 70.0,
          createdAt: yesterday,
        ),
      ];

    final controller = BudgetController(storage: storage);
    await controller.init();

    final twoDaysKey = BudgetController.dayKey(twoDaysAgo);
    final yesterdayKey = BudgetController.dayKey(yesterday);

    expect(controller.savedDays.contains(twoDaysKey), isTrue);
    expect(controller.overDays.contains(yesterdayKey), isTrue);
    expect(controller.savedBank, 30.0);
    expect(controller.streak, 0);

    // Re-running settleCompletedDays must not double-credit savedBank
    await controller.settleCompletedDays();
    expect(controller.savedBank, 30.0);
    expect(controller.savedDays.length, 1);
    expect(controller.overDays.length, 1);
  });

  test('ReceiptParser parses RM, QR, ZUS Coffee, GrabPay, and Food texts', () {
    final zus = ReceiptParser.parse(
      'ZUS Coffee\nPaid RM 12.90 via DuitNow QR\nThank you!',
    );
    expect(zus, isNotNull);
    expect(zus!.amount, 12.90);
    expect(zus.category, ExpenseCategory.coffee);
    expect(zus.paymentMethod, 'QR');

    final grab = ReceiptParser.parse(
      'GrabPay receipt: Ride to KL Sentral MYR 18.50',
    );
    expect(grab, isNotNull);
    expect(grab!.amount, 18.50);
    expect(grab.category, ExpenseCategory.transport);
    expect(grab.paymentMethod, 'eWallet');

    final food = ReceiptParser.parse(
      'Mamak lunch nasi goreng paid RM11.00 by Visa Card',
    );
    expect(food, isNotNull);
    expect(food!.amount, 11.0);
    expect(food.category, ExpenseCategory.food);
    expect(food.paymentMethod, 'Card');

    expect(ReceiptParser.parse('   '), isNull);
    expect(ReceiptParser.parse('No price here'), isNull);
  });

  test('sarcasm tiers Gentle/Cheeky/Savage drive endOfDayVerdict', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    // Add QR & coffee activity
    await controller.addExpense(
      category: ExpenseCategory.coffee,
      amount: 10.0,
      paymentMethod: 'QR',
    );
    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 12.0,
      paymentMethod: 'QR',
    );

    await controller.setSarcasmLevel('Gentle');
    final gentleVerdict = controller.endOfDayVerdict;
    expect(gentleVerdict, isNotEmpty);

    await controller.setSarcasmLevel('Cheeky');
    final cheekyVerdict = controller.endOfDayVerdict;
    expect(cheekyVerdict, isNotEmpty);

    await controller.setSarcasmLevel('Savage');
    final savageVerdict = controller.endOfDayVerdict;
    expect(savageVerdict, isNotEmpty);

    expect(
      {gentleVerdict, cheekyVerdict, savageVerdict}.length,
      greaterThan(1),
    );
  });

  test('loadSampleWeek populates deterministic 7-day fixtures', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();
    await controller.completeOnboarding(
      name: 'Alex',
      avatar: '🦊',
      budget: 50.0,
    );

    await controller.loadSampleWeek();
    expect(controller.expenses.length, greaterThanOrEqualTo(7));
    expect(controller.quickLogs.length, 3);
    expect(controller.savedDays, isNotEmpty);
    expect(controller.overDays, isNotEmpty);
    expect(controller.expenses.any((e) => e.isSavingsTransfer), isTrue);
  });

  test('BackupService encrypt/decrypt round-trip, wrong passphrase, and CSV', () {
    const sampleJson = '{"profileName":"Alex","dailyBudget":50}';
    final envelope = BackupService.encryptJson(sampleJson, 'my-secret-pass');
    expect(envelope, isNot(contains('Alex')));

    final decrypted = BackupService.decryptJson(envelope, 'my-secret-pass');
    expect(decrypted, sampleJson);

    expect(
      () => BackupService.decryptJson(envelope, 'wrong-pass'),
      throwsA(isA<FormatException>()),
    );

    final csv = BackupService.toCsv(
      [
        Expense(
          id: 'id-1',
          category: ExpenseCategory.food,
          amount: 12.5,
          createdAt: DateTime(2025, 3, 10, 12, 30),
          note: 'Nasi lemak, "special"',
          paymentMethod: 'QR',
        ),
      ],
      'RM',
    );
    expect(
      csv,
      contains('id,date,category,amount,currency,paymentMethod,note,isSavingsTransfer'),
    );
    expect(csv, contains('"id-1"'));
    expect(csv, contains('12.50'));
    expect(csv, contains('"Nasi lemak, ""special"""'));
  });
}
