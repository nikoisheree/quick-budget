import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../services/budget_storage.dart';

class SavingsTierInfo {
  const SavingsTierInfo({
    required this.name,
    required this.emoji,
    required this.min,
    required this.max,
  });

  final String name;
  final String emoji;
  final double min;
  final double max;
}

class AchievementBadge {
  const AchievementBadge({
    required this.icon,
    required this.name,
    required this.desc,
    required this.unlocked,
  });

  final String icon;
  final String name;
  final String desc;
  final bool unlocked;
}

class BudgetController extends ChangeNotifier {
  BudgetController({BudgetStorage? storage}) : _storage = storage ?? BudgetStorage();

  final BudgetStorage _storage;
  final _uuid = const Uuid();
  final _rng = Random();

  bool _initialized = false;
  bool _onboarded = false;
  String _profileName = '';
  String _profileAvatar = '😎';
  double _dailyBudget = 50.0;
  String _currency = 'RM';
  ThemeMode _themeMode = ThemeMode.system;
  String _sarcasmLevel = 'Savage';
  String _resetDay = 'Monday';
  bool _remindersEnabled = true;
  bool _advisoryEnabled = true;
  bool _rewardsEnabled = true;
  double _savedBank = 0.0;
  int _streak = 0;
  String _lastCompletedDay = '';
  Set<String> _savedDays = {};
  Set<String> _overDays = {};
  List<Expense> _expenses = [];
  List<QuickLogShortcut> _quickLogs = [];
  QuickLogShortcut? _pendingQuickSuggest;

  static const avatars = ['😎', '🦊', '🐼', '🚀', '🦉', '🌟'];
  static const currencies = ['RM', 'USD', 'SGD', 'EUR'];
  static const sarcasmLevels = ['Off', 'Mild', 'Savage'];
  static const resetDays = ['Monday', 'Sunday', '1st of Month'];

  bool get initialized => _initialized;
  bool get onboarded => _onboarded;
  String get profileName => _profileName;
  String get profileAvatar => _profileAvatar;
  double get dailyBudget => _dailyBudget;
  String get currency => _currency;
  ThemeMode get themeMode => _themeMode;
  String get sarcasmLevel => _sarcasmLevel;
  String get resetDay => _resetDay;
  bool get remindersEnabled => _remindersEnabled;
  bool get advisoryEnabled => _advisoryEnabled;
  bool get rewardsEnabled => _rewardsEnabled;
  double get savedBank => _savedBank;
  int get streak => _streak;
  Set<String> get savedDays => Set.unmodifiable(_savedDays);
  Set<String> get overDays => Set.unmodifiable(_overDays);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<QuickLogShortcut> get quickLogs => List.unmodifiable(_quickLogs);
  QuickLogShortcut? get pendingQuickSuggest => _pendingQuickSuggest;

  static String dayKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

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
  double get overAmount => isOverBudget ? remainingToday.abs() : 0.0;
  bool get hasActivityToday => todayExpenses.isNotEmpty;

  String get moodEmoji {
    if (overAmount > 500) return '🚀';
    if (overAmount > 200) return '🔥';
    if (overAmount > 100) return '🪦';
    if (overAmount > 50) return '💀';
    if (overAmount > 20) return '😭';
    if (isOverBudget) return '🥵';
    if (progressToday >= 1.0) return '😅';
    if (progressToday >= 0.8) return '😬';
    if (progressToday >= 0.45) return '🙂';
    return '😎';
  }

  String _pick(List<String> lines) => lines[_rng.nextInt(lines.length)];

  String get moodMessage {
    if (_sarcasmLevel == 'Off') {
      if (isOverBudget) return 'You are ${formatAmount(remainingToday)} over budget today.';
      if (progressToday >= 0.8) return 'Getting close to your daily limit.';
      return 'Keep it up! You are on track.';
    }
    if (_sarcasmLevel == 'Mild') {
      if (isOverBudget) return 'Slightly over today — tomorrow is a fresh start!';
      if (progressToday >= 0.8) return 'Almost at your daily limit!';
      return 'Doing great so far!';
    }
    if (overAmount > 500) {
      return _pick([
        "Budget left Earth's orbit. Send help.",
        "At this point you're sponsoring the whole economy.",
        'Achievement unlocked: Absolute Legend (derogatory).',
      ]);
    }
    if (overAmount > 200) {
      return _pick([
        'Everything is fine. This is totally fine. 🔥',
        'Did you just buy a small island?',
        'Even your accountant just blocked your number.',
      ]);
    }
    if (overAmount > 100) {
      return _pick([
        'RIP budget. Should we start a GoFundMe?',
        'Congrats! You turned a daily budget into a high score.',
        'At this point your bank app is probably crying too.',
      ]);
    }
    if (overAmount > 50) {
      return _pick([
        'Your wallet just packed its bags and left.',
        'I hope whatever you bought came with free regret.',
        'Budget? Never met her.',
      ]);
    }
    if (overAmount > 20) {
      return _pick([
        "Bold strategy spending money you didn't budget!",
        'That daily limit tried its best, bless its heart.',
        'Hope those carbs were worth the financial plot twist.',
      ]);
    }
    if (isOverBudget) {
      return _pick([
        'Technically we call that a learning experience.',
        'Ah yes, the "treat yourself" tax strikes again.',
        'Over budget? Nah, just generously rounding up.',
      ]);
    }
    if (progressToday >= 0.8) return 'Walking a tightrope right now!';
    return 'Keep it up! You got this!';
  }

  String get advisoryText {
    if (_sarcasmLevel == 'Off') {
      if (isOverBudget) return 'Over budget by ${formatAmount(overAmount)}. Reset fresh tomorrow.';
      if (remainingToday > 0) return '${formatAmount(remainingToday)} left today. Consider moving it to savings.';
      return 'Exact daily budget reached.';
    }
    if (overAmount > 500) {
      return 'SOS: ${formatAmount(remainingToday)}. Bro, are you paying rent every hour?';
    }
    if (overAmount > 200) {
      return 'Red Alert: ${formatAmount(remainingToday)}. Uninstall shopping apps right now.';
    }
    if (overAmount > 100) {
      return 'Wallet Alert: ${formatAmount(remainingToday)}. Even instant noodles are judging you.';
    }
    if (overAmount > 50) {
      return '${formatAmount(remainingToday)} over. Who needs savings when you have vibes and receipts?';
    }
    if (overAmount > 20) {
      return '${formatAmount(remainingToday)} over. Fun fact: staying home costs ${formatAmount(0)}.';
    }
    if (isOverBudget) {
      return '${formatAmount(remainingToday)} over. Guess that budget was just a suggestion.';
    }
    if (remainingToday > 0) {
      return '${formatAmount(remainingToday)} left today. Move it to savings so it grows!';
    }
    return 'Exactly ${formatAmount(0)} left. Living on the edge!';
  }

  double get savedToday => hasActivityToday && remainingToday > 0 ? remainingToday : 0.0;
  double get totalSaved => _savedBank + savedToday;

  static const tiers = [
    SavingsTierInfo(name: 'Tier 1 • Starter', emoji: '🌱', min: 0, max: 50),
    SavingsTierInfo(name: 'Tier 2 • Bronze Saver', emoji: '🥉', min: 50, max: 200),
    SavingsTierInfo(name: 'Tier 3 • Silver Saver', emoji: '🥈', min: 200, max: 500),
    SavingsTierInfo(name: 'Tier 4 • Gold Saver', emoji: '🏆', min: 500, max: 1000),
    SavingsTierInfo(name: 'Tier 5 • Diamond Saver', emoji: '💎', min: 1000, max: 1000),
  ];

  SavingsTierInfo get currentTier {
    var result = tiers.first;
    for (final t in tiers) {
      if (totalSaved >= t.min) result = t;
    }
    return result;
  }

  double get tierProgress {
    final t = currentTier;
    if (totalSaved >= 1000 || t.max <= t.min) return 1.0;
    return ((totalSaved - t.min) / (t.max - t.min)).clamp(0.0, 1.0);
  }

  List<AchievementBadge> get badges {
    final hasCoffee = _expenses.any((e) => e.category == ExpenseCategory.coffee);
    return [
      AchievementBadge(
        icon: '🎯',
        name: 'First Log',
        desc: 'Log your first expense',
        unlocked: _expenses.isNotEmpty,
      ),
      AchievementBadge(
        icon: '💸',
        name: 'Smart Saver',
        desc: 'Log & stay under 50% of budget',
        unlocked: hasActivityToday && !isOverBudget && progressToday <= 0.5,
      ),
      AchievementBadge(
        icon: '🔥',
        name: '3-Day Streak',
        desc: 'On track 3 days in a row',
        unlocked: _streak >= 3,
      ),
      AchievementBadge(
        icon: '☕',
        name: 'Coffee Pro',
        desc: 'Enjoy coffee inside budget',
        unlocked: hasCoffee && !isOverBudget,
      ),
      AchievementBadge(
        icon: '🛡️',
        name: 'Zero Overspend',
        desc: 'Finish a day >= 0',
        unlocked: _streak >= 1,
      ),
      AchievementBadge(
        icon: '👑',
        name: 'Budget Master',
        desc: '3+ items & under limit',
        unlocked: _expenses.length >= 3 && !isOverBudget,
      ),
    ];
  }

  int get unlockedBadgeCount => badges.where((b) => b.unlocked).length;
  int get xp => unlockedBadgeCount * 50 + totalSaved.round();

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
    _onboarded = await _storage.loadOnboarded();
    _profileName = await _storage.loadProfileName();
    _profileAvatar = await _storage.loadProfileAvatar();
    _dailyBudget = await _storage.loadDailyBudget();
    _currency = await _storage.loadCurrency();
    _themeMode = await _storage.loadThemeMode();
    _sarcasmLevel = await _storage.loadSarcasmLevel();
    _resetDay = await _storage.loadResetDay();
    _remindersEnabled = await _storage.loadRemindersEnabled();
    _advisoryEnabled = await _storage.loadAdvisoryEnabled();
    _rewardsEnabled = await _storage.loadRewardsEnabled();
    _savedBank = await _storage.loadSavedBank();
    _streak = await _storage.loadStreak();
    _lastCompletedDay = await _storage.loadLastCompletedDay();
    _savedDays = await _storage.loadDaySet(true);
    _overDays = await _storage.loadDaySet(false);
    _expenses = await _storage.loadExpenses();
    _quickLogs = await _storage.loadQuickLogs();
    _initialized = true;
    notifyListeners();
    await _syncWidget();
  }

  Future<void> completeOnboarding({
    required String name,
    required String avatar,
    required double budget,
  }) async {
    _profileName = name.trim();
    _profileAvatar = avatar;
    _dailyBudget = budget;
    _onboarded = true;
    notifyListeners();
    await _storage.saveProfileName(_profileName);
    await _storage.saveProfileAvatar(_profileAvatar);
    await _storage.saveDailyBudget(_dailyBudget);
    await _storage.saveOnboarded(true);
    await _syncWidget();
  }

  Future<void> setProfile({String? name, String? avatar}) async {
    if (name != null) {
      _profileName = name.trim();
      await _storage.saveProfileName(_profileName);
    }
    if (avatar != null) {
      _profileAvatar = avatar;
      await _storage.saveProfileAvatar(_profileAvatar);
    }
    notifyListeners();
  }

  Future<void> setDailyBudget(double amount) async {
    if (amount <= 0) return;
    _dailyBudget = amount;
    notifyListeners();
    await _storage.saveDailyBudget(amount);
    await _syncWidget();
  }

  Future<void> setCurrency(String symbol) async {
    _currency = symbol;
    notifyListeners();
    await _storage.saveCurrency(symbol);
    await _syncWidget();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }

  Future<void> setSarcasmLevel(String level) async {
    _sarcasmLevel = level;
    notifyListeners();
    await _storage.saveSarcasmLevel(level);
  }

  Future<void> setResetDay(String day) async {
    _resetDay = day;
    notifyListeners();
    await _storage.saveResetDay(day);
  }

  Future<void> setRemindersEnabled(bool value) async {
    _remindersEnabled = value;
    notifyListeners();
    await _storage.saveRemindersEnabled(value);
  }

  Future<void> setAdvisoryEnabled(bool value) async {
    _advisoryEnabled = value;
    notifyListeners();
    await _storage.saveAdvisoryEnabled(value);
  }

  Future<void> setRewardsEnabled(bool value) async {
    _rewardsEnabled = value;
    notifyListeners();
    await _storage.saveRewardsEnabled(value);
  }

  Future<void> addExpense({
    required ExpenseCategory category,
    required double amount,
    String note = '',
    String paymentMethod = 'Cash',
    bool suggestQuickLog = false,
    DateTime? createdAt,
  }) async {
    if (amount <= 0) return;
    final cleanNote = note.trim();
    final expense = Expense(
      id: _uuid.v4(),
      category: category,
      amount: amount,
      note: cleanNote,
      paymentMethod: paymentMethod,
      createdAt: createdAt ?? DateTime.now(),
    );
    _expenses = [expense, ..._expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (suggestQuickLog) {
      final label = cleanNote.isNotEmpty ? cleanNote : category.label;
      final alreadyPinned = _quickLogs.any(
        (q) => q.category == category && q.amount == amount && q.label == label,
      );
      if (!alreadyPinned) {
        _pendingQuickSuggest = QuickLogShortcut(
          id: _uuid.v4(),
          category: category,
          amount: amount,
          label: label,
        );
      }
    }

    notifyListeners();
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> acceptQuickSuggest() async {
    final s = _pendingQuickSuggest;
    if (s == null) return;
    _quickLogs = [..._quickLogs, s];
    _pendingQuickSuggest = null;
    notifyListeners();
    await _storage.saveQuickLogs(_quickLogs);
  }

  void dismissQuickSuggest() {
    _pendingQuickSuggest = null;
    notifyListeners();
  }

  Future<void> removeQuickLog(String id) async {
    _quickLogs = _quickLogs.where((q) => q.id != id).toList();
    notifyListeners();
    await _storage.saveQuickLogs(_quickLogs);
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

  Future<void> transferToSavings(double amount) async {
    if (amount <= 0) return;
    _savedBank += amount;
    await addExpense(
      category: ExpenseCategory.other,
      amount: amount,
      note: 'Transferred to Savings',
      paymentMethod: 'Bank',
    );
    await _storage.saveSavedBank(_savedBank);
    notifyListeners();
  }

  bool get canClaimMidnightReward {
    final today = dayKey(DateTime.now());
    return _lastCompletedDay != today && DateTime.now().hour == 0;
  }

  Future<bool> finishDayForToday() async {
    final today = dayKey(DateTime.now());
    _lastCompletedDay = today;
    final success = remainingToday >= 0;
    if (success) {
      _streak += 1;
      _savedBank += remainingToday;
      _savedDays = {..._savedDays, today};
      _overDays.remove(today);
    } else {
      _streak = 0;
      _overDays = {..._overDays, today};
      _savedDays.remove(today);
    }
    notifyListeners();
    await _storage.saveLastCompletedDay(_lastCompletedDay);
    await _storage.saveStreak(_streak);
    await _storage.saveSavedBank(_savedBank);
    await _storage.saveDaySet(true, _savedDays);
    await _storage.saveDaySet(false, _overDays);
    return success;
  }

  Future<void> clearTodayExpenses() async {
    final now = DateTime.now();
    _expenses = _expenses
        .where((e) =>
            e.createdAt.year != now.year ||
            e.createdAt.month != now.month ||
            e.createdAt.day != now.day)
        .toList();
    notifyListeners();
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> resetAllData() async {
    await _storage.clearAll();
    _onboarded = false;
    _profileName = '';
    _profileAvatar = '😎';
    _dailyBudget = 50.0;
    _currency = 'RM';
    _themeMode = ThemeMode.system;
    _sarcasmLevel = 'Savage';
    _resetDay = 'Monday';
    _remindersEnabled = true;
    _advisoryEnabled = true;
    _rewardsEnabled = true;
    _savedBank = 0.0;
    _streak = 0;
    _lastCompletedDay = '';
    _savedDays = {};
    _overDays = {};
    _expenses = [];
    _quickLogs = [];
    _pendingQuickSuggest = null;
    notifyListeners();
    await _syncWidget();
  }

  String exportJson() {
    return jsonEncode({
      'profileName': _profileName,
      'profileAvatar': _profileAvatar,
      'dailyBudget': _dailyBudget,
      'currency': _currency,
      'savedBank': _savedBank,
      'streak': _streak,
      'expenses': _expenses.map((e) => e.toJson()).toList(),
      'quickLogs': _quickLogs.map((q) => q.toJson()).toList(),
    });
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
