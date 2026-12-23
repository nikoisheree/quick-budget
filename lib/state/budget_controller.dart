import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/expense.dart';
import '../services/backup_service.dart';
import '../services/budget_storage.dart';

enum BudgetPace { onTrack, tight, over }

enum DayHeat { none, saved, closeCall, over }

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
  String _sarcasmLevel = 'Cheeky';
  String _resetDay = 'Monday';
  bool _remindersEnabled = true;
  bool _advisoryEnabled = true;
  bool _rewardsEnabled = true;
  bool _blurBalances = false;
  bool _lockHistoryEdit = false;
  String _lastPaymentMethod = 'Cash';
  double _upcomingFixedBills = 0.0;
  bool _backupReminderDismissed = false;
  double _savedBank = 0.0;
  int _streak = 0;
  String _lastCompletedDay = '';
  Set<String> _savedDays = {};
  Set<String> _overDays = {};
  List<Expense> _expenses = [];
  List<QuickLogShortcut> _quickLogs = [];
  QuickLogShortcut? _pendingQuickSuggest;
  Map<String, double> _dailySpendTotals = {};
  Map<String, double> _dailyTransferTotals = {};
  bool _initializing = false;

  static const double maxAmount = 1000000.0;
  static const avatars = ['😎', '🦊', '🐼', '🚀', '🦉', '🌟'];
  static const currencies = ['RM', 'USD', 'SGD', 'EUR'];
  static const sarcasmLevels = ['Gentle', 'Cheeky', 'Savage'];
  static const resetDays = ['Monday', 'Sunday', '1st of Month'];

  static String _normalizeSarcasm(String level) {
    if (level == 'Off') return 'Gentle';
    if (level == 'Mild') return 'Cheeky';
    if (sarcasmLevels.contains(level)) return level;
    return 'Cheeky';
  }

  static bool isValidAmount(double value) =>
      value.isFinite && value > 0 && value <= maxAmount;

  void _rebuildCaches() {
    final spend = <String, double>{};
    final transfers = <String, double>{};
    for (final e in _expenses) {
      final key = dayKey(e.createdAt);
      if (e.isSavingsTransfer) {
        transfers[key] = (transfers[key] ?? 0.0) + e.amount;
      } else {
        spend[key] = (spend[key] ?? 0.0) + e.amount;
      }
    }
    _dailySpendTotals = spend;
    _dailyTransferTotals = transfers;
  }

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
  bool get blurBalances => _blurBalances;
  bool get lockHistoryEdit => _lockHistoryEdit;
  String get lastPaymentMethod => _lastPaymentMethod;
  double get upcomingFixedBills => _upcomingFixedBills;
  bool get backupReminderDismissed => _backupReminderDismissed;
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

  double get spentToday => _dailySpendTotals[dayKey(DateTime.now())] ?? 0.0;

  double spentForDay(DateTime day) => _dailySpendTotals[dayKey(day)] ?? 0.0;

  double savedForDay(DateTime day) {
    final spent = spentForDay(day);
    final key = dayKey(day);
    final hasAny =
        spent > 0 || _savedDays.contains(key) || _overDays.contains(key);
    if (!hasAny) return 0.0;
    final diff = _dailyBudget - spent;
    return diff > 0 ? diff : 0.0;
  }

  double monthlyUsed(int year, int month) {
    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    var total = 0.0;
    for (final entry in _dailySpendTotals.entries) {
      if (entry.key.startsWith(prefix)) {
        total += entry.value;
      }
    }
    return total;
  }

  double monthlySaved(int year, int month) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    var total = 0.0;
    for (var d = 1; d <= daysInMonth; d++) {
      total += savedForDay(DateTime(year, month, d));
    }
    return total;
  }

  double get remainingToday => _dailyBudget - spentToday;
  double get effectiveRemaining => remainingToday - _upcomingFixedBills;

  List<double> get contextualQuickAmounts {
    final hour = DateTime.now().hour;
    final base = _dailyBudget > 0 ? _dailyBudget : 50.0;
    final factors = (hour >= 5 && hour <= 10)
        ? const [0.08, 0.12, 0.2, 0.3]
        : (hour >= 11 && hour <= 14)
            ? const [0.15, 0.25, 0.35, 0.5]
            : const [0.1, 0.2, 0.4, 0.6];
    final result = <double>[];
    for (final f in factors) {
      var val = (base * f).roundToDouble();
      if (val < 1.0) val = 1.0;
      while (result.contains(val)) {
        val += 1.0;
      }
      result.add(val);
    }
    return result;
  }

  BudgetPace get budgetPace {
    if (isOverBudget || effectiveRemaining < 0) return BudgetPace.over;
    final effectiveBudget = _dailyBudget - _upcomingFixedBills;
    if (effectiveBudget <= 0) return BudgetPace.tight;
    final now = DateTime.now();
    final elapsed = ((now.hour * 60 + now.minute) / 1440.0).clamp(0.05, 1.0);
    final spendRatio = spentToday / effectiveBudget;
    if (spendRatio >= 0.85 || spendRatio > elapsed + 0.18) {
      return BudgetPace.tight;
    }
    return BudgetPace.onTrack;
  }

  String get paceLabel => switch (budgetPace) {
        BudgetPace.onTrack => 'On Track',
        BudgetPace.tight => 'Tight',
        BudgetPace.over => 'Over',
      };

  DayHeat heatForDay(DateTime day) {
    final key = dayKey(day);
    final spent = spentForDay(day);
    final hasAny =
        spent > 0 || _savedDays.contains(key) || _overDays.contains(key);
    if (!hasAny) return DayHeat.none;
    if (_overDays.contains(key)) return DayHeat.over;
    if (_dailyBudget <= 0) return spent > 0 ? DayHeat.over : DayHeat.none;
    final leftRatio = (_dailyBudget - spent) / _dailyBudget;
    if (leftRatio < 0) return DayHeat.over;
    if (leftRatio >= 0.25) return DayHeat.saved;
    return DayHeat.closeCall;
  }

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
    if (_sarcasmLevel == 'Gentle') {
      if (isOverBudget) {
        return 'You are ${formatAmount(remainingToday)} over budget today.';
      }
      if (progressToday >= 0.8) return 'Getting close to your daily limit.';
      return 'Keep it up! You are on track.';
    }
    if (_sarcasmLevel == 'Cheeky') {
      if (isOverBudget) {
        return 'Slightly over today — tomorrow is a fresh start!';
      }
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
    if (_sarcasmLevel == 'Gentle') {
      if (isOverBudget) {
        return 'Over budget by ${formatAmount(overAmount)}. Reset fresh tomorrow.';
      }
      if (remainingToday > 0) {
        return '${formatAmount(remainingToday)} left today. Consider moving it to savings.';
      }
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

  String get endOfDayVerdict {
    final items = todayExpenses.where((e) => !e.isSavingsTransfer).toList();
    final qrCount = items.where((e) => e.paymentMethod == 'QR').length;
    final coffeeCount =
        items.where((e) => e.category == ExpenseCategory.coffee).length;
    final hasTransfer =
        todayExpenses.any((e) => e.isSavingsTransfer);

    if (_sarcasmLevel == 'Gentle') {
      if (isOverBudget) {
        return 'Finished ${formatAmount(overAmount)} over today. Tomorrow is a fresh reset.';
      }
      if (hasTransfer) {
        return 'Nice discipline — you moved money into savings today.';
      }
      if (_streak >= 3) {
        return 'Great consistency! You are on a $_streak-day streak.';
      }
      return 'Solid day with ${formatAmount(remainingToday)} left over.';
    }

    if (isOverBudget) {
      if (qrCount >= 2) {
        return 'That QR scanner worked overtime ($qrCount scans). ${formatAmount(overAmount)} over today.';
      }
      if (coffeeCount >= 2) {
        return '$coffeeCount coffee runs later: ${formatAmount(overAmount)} over. At least you are awake.';
      }
      return _sarcasmLevel == 'Savage'
          ? 'Wallet status: flatlined (${formatAmount(overAmount)} over). Tomorrow we pretend this never happened.'
          : 'Over by ${formatAmount(overAmount)} today — tomorrow is a redemption arc.';
    }

    if (qrCount >= 2) {
      return '$qrCount QR scans and STILL under budget? Respect.';
    }
    if (coffeeCount >= 1) {
      return 'Caffeine secured and ${formatAmount(remainingToday)} still left. Balanced.';
    }
    if (_streak >= 3) {
      return 'Streak at $_streak days and ${formatAmount(remainingToday)} left. Keep flexing.';
    }
    if (hasTransfer) {
      return 'Locked funds into savings and stayed under budget. Main character energy.';
    }
    return 'Under budget with ${formatAmount(remainingToday)} to spare.';
  }

  double get _transferredToday =>
      _dailyTransferTotals[dayKey(DateTime.now())] ?? 0.0;

  double get savedToday {
    if (!hasActivityToday || remainingToday <= 0) return 0.0;
    final raw = remainingToday - _transferredToday;
    return raw > 0 ? raw : 0.0;
  }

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
    final hasFood = _expenses.any((e) => e.category == ExpenseCategory.food);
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
        icon: '🛡️',
        name: 'Zero Overspend',
        desc: 'Finish a day >= 0',
        unlocked: _streak >= 1,
      ),
      AchievementBadge(
        icon: '🔥',
        name: '3-Day Streak',
        desc: 'On track 3 days in a row',
        unlocked: _streak >= 3,
      ),
      AchievementBadge(
        icon: '⚡',
        name: '7-Day Streak',
        desc: 'One full week on track',
        unlocked: _streak >= 7,
      ),
      AchievementBadge(
        icon: '👑',
        name: '30-Day Legend',
        desc: 'Whole month under budget',
        unlocked: _streak >= 30,
      ),
      AchievementBadge(
        icon: '☕',
        name: 'Coffee Pro',
        desc: 'Enjoy coffee inside budget',
        unlocked: hasCoffee && !isOverBudget,
      ),
      AchievementBadge(
        icon: '🍜',
        name: 'Foodie Smart',
        desc: 'Log food inside budget',
        unlocked: hasFood && !isOverBudget,
      ),
      AchievementBadge(
        icon: '📌',
        name: 'Shortcut Maker',
        desc: 'Pin a Quick Log shortcut',
        unlocked: _quickLogs.isNotEmpty,
      ),
      AchievementBadge(
        icon: '💰',
        name: '${formatAmount(50)} Banked',
        desc: 'Reach ${formatAmount(50)} total saved',
        unlocked: totalSaved >= 50,
      ),
      AchievementBadge(
        icon: '🥈',
        name: '${formatAmount(200)} Club',
        desc: 'Reach Silver Saver tier',
        unlocked: totalSaved >= 200,
      ),
      AchievementBadge(
        icon: '💎',
        name: '${formatAmount(1000)} Elite',
        desc: 'Reach Diamond Saver tier',
        unlocked: totalSaved >= 1000,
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
    if (_initialized || _initializing) return;
    _initializing = true;
    try {
      _onboarded = await _storage.loadOnboarded();
      _profileName = await _storage.loadProfileName();
      _profileAvatar = await _storage.loadProfileAvatar();
      _dailyBudget = await _storage.loadDailyBudget();
      _currency = await _storage.loadCurrency();
      _themeMode = await _storage.loadThemeMode();
      _sarcasmLevel = _normalizeSarcasm(await _storage.loadSarcasmLevel());
      _resetDay = await _storage.loadResetDay();
      _remindersEnabled = await _storage.loadRemindersEnabled();
      _advisoryEnabled = await _storage.loadAdvisoryEnabled();
      _rewardsEnabled = await _storage.loadRewardsEnabled();
      _blurBalances = await _storage.loadBlurBalances();
      _lockHistoryEdit = await _storage.loadLockHistoryEdit();
      _lastPaymentMethod = await _storage.loadLastPaymentMethod();
      _upcomingFixedBills = await _storage.loadUpcomingFixedBills();
      _backupReminderDismissed = await _storage.loadBackupReminderDismissed();
      _savedBank = await _storage.loadSavedBank();
      _streak = await _storage.loadStreak();
      _lastCompletedDay = await _storage.loadLastCompletedDay();
      _savedDays = await _storage.loadDaySet(true);
      _overDays = await _storage.loadDaySet(false);
      _expenses = await _storage.loadExpenses();
      _quickLogs = await _storage.loadQuickLogs();
      _rebuildCaches();
      await settleCompletedDays();
      _initialized = true;
      notifyListeners();
      await _syncWidget();
    } finally {
      _initializing = false;
    }
  }

  Future<void> completeOnboarding({
    required String name,
    required String avatar,
    required double budget,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || !isValidAmount(budget)) return;
    _profileName = cleanName;
    _profileAvatar = avatars.contains(avatar) ? avatar : avatars.first;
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
    if (!isValidAmount(amount)) return;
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
    _sarcasmLevel = _normalizeSarcasm(level);
    notifyListeners();
    await _storage.saveSarcasmLevel(_sarcasmLevel);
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

  Future<void> setBlurBalances(bool value) async {
    _blurBalances = value;
    notifyListeners();
    await _storage.saveBlurBalances(value);
    await _syncWidget();
  }

  Future<void> setLockHistoryEdit(bool value) async {
    _lockHistoryEdit = value;
    notifyListeners();
    await _storage.saveLockHistoryEdit(value);
  }

  Future<void> setLastPaymentMethod(String method) async {
    final clean = method.trim();
    if (clean.isEmpty) return;
    _lastPaymentMethod = clean;
    notifyListeners();
    await _storage.saveLastPaymentMethod(clean);
  }

  Future<void> setUpcomingFixedBills(double amount) async {
    if (!amount.isFinite || amount < 0 || amount > maxAmount) return;
    _upcomingFixedBills = amount;
    notifyListeners();
    await _storage.saveUpcomingFixedBills(amount);
    await _syncWidget();
  }

  Future<void> dismissBackupReminder() async {
    _backupReminderDismissed = true;
    notifyListeners();
    await _storage.saveBackupReminderDismissed(true);
  }

  Future<void> addExpense({
    required ExpenseCategory category,
    required double amount,
    String note = '',
    String paymentMethod = 'Cash',
    bool suggestQuickLog = false,
    DateTime? createdAt,
    bool isSavingsTransfer = false,
  }) async {
    if (!isValidAmount(amount)) return;
    final cleanNote = note.trim();
    final expense = Expense(
      id: _uuid.v4(),
      category: category,
      amount: amount,
      note: cleanNote,
      paymentMethod: paymentMethod,
      createdAt: createdAt ?? DateTime.now(),
      isSavingsTransfer: isSavingsTransfer,
    );
    _expenses = [expense, ..._expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _rebuildCaches();

    var paymentChanged = false;
    if (!isSavingsTransfer && paymentMethod.trim().isNotEmpty) {
      final cleanMethod = paymentMethod.trim();
      if (_lastPaymentMethod != cleanMethod) {
        _lastPaymentMethod = cleanMethod;
        paymentChanged = true;
      }
    }

    if (suggestQuickLog && !isSavingsTransfer) {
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
    if (paymentChanged) {
      await _storage.saveLastPaymentMethod(_lastPaymentMethod);
    }
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> acceptQuickSuggest() async {
    final s = _pendingQuickSuggest;
    if (s == null) return;
    _pendingQuickSuggest = null;
    final alreadyPinned = _quickLogs.any(
      (q) =>
          q.id == s.id ||
          (q.category == s.category &&
              q.amount == s.amount &&
              q.label == s.label),
    );
    if (alreadyPinned) {
      notifyListeners();
      return;
    }
    _quickLogs = [..._quickLogs, s];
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
    if (!isValidAmount(updated.amount)) return;
    final index = _expenses.indexWhere((e) => e.id == updated.id);
    if (index == -1) return;
    final previous = _expenses[index];
    var bankChanged = false;
    if (previous.isSavingsTransfer && updated.isSavingsTransfer) {
      final delta = updated.amount - previous.amount;
      if (delta != 0) {
        _savedBank = (_savedBank + delta).clamp(0.0, double.infinity);
        bankChanged = true;
      }
    } else if (previous.isSavingsTransfer && !updated.isSavingsTransfer) {
      _savedBank = (_savedBank - previous.amount).clamp(0.0, double.infinity);
      bankChanged = true;
    } else if (!previous.isSavingsTransfer && updated.isSavingsTransfer) {
      _savedBank += updated.amount;
      bankChanged = true;
    }

    _expenses = List.of(_expenses)..[index] = updated;
    _expenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _rebuildCaches();
    notifyListeners();
    if (bankChanged) {
      await _storage.saveSavedBank(_savedBank);
    }
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> deleteExpense(String id) async {
    final removedTransfers =
        _expenses.where((e) => e.id == id && e.isSavingsTransfer).toList();
    var bankChanged = false;
    if (removedTransfers.isNotEmpty) {
      final transferTotal =
          removedTransfers.fold(0.0, (sum, e) => sum + e.amount);
      _savedBank = (_savedBank - transferTotal).clamp(0.0, double.infinity);
      bankChanged = true;
    }
    _expenses = _expenses.where((e) => e.id != id).toList();
    _rebuildCaches();
    notifyListeners();
    if (bankChanged) {
      await _storage.saveSavedBank(_savedBank);
    }
    await _storage.saveExpenses(_expenses);
    await _syncWidget();
  }

  Future<void> transferToSavings(double amount) async {
    if (!isValidAmount(amount)) return;
    final transfer = Expense(
      id: _uuid.v4(),
      category: ExpenseCategory.other,
      amount: amount,
      note: 'Transferred to Savings',
      paymentMethod: 'Bank',
      createdAt: DateTime.now(),
      isSavingsTransfer: true,
    );
    _savedBank += amount;
    _expenses = [transfer, ..._expenses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _rebuildCaches();
    await _storage.saveSavedBank(_savedBank);
    await _storage.saveExpenses(_expenses);
    notifyListeners();
    await _syncWidget();
  }

  bool get canClaimMidnightReward {
    final now = DateTime.now();
    final today = dayKey(now);
    return _lastCompletedDay != today &&
        !_savedDays.contains(today) &&
        !_overDays.contains(today) &&
        now.hour == 0;
  }

  Future<void> settleCompletedDays() async {
    if (_dailySpendTotals.isEmpty) return;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final yesterday = todayDate.subtract(const Duration(days: 1));

    DateTime? parseKey(String key) {
      final parts = key.split('-');
      if (parts.length != 3) return null;
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y == null || m == null || d == null) return null;
      return DateTime(y, m, d);
    }

    DateTime? startDate;
    final parsedLast = parseKey(_lastCompletedDay);
    if (parsedLast != null) {
      startDate = parsedLast.add(const Duration(days: 1));
    } else {
      final sortedKeys = _dailySpendTotals.keys.toList()..sort();
      for (final k in sortedKeys) {
        final dt = parseKey(k);
        if (dt != null && dt.isBefore(todayDate)) {
          startDate = dt;
          break;
        }
      }
    }
    if (startDate == null || startDate.isAfter(yesterday)) return;

    var changed = false;
    var cursor = startDate;
    var iterations = 0;
    while (!cursor.isAfter(yesterday) && iterations < 366) {
      iterations++;
      final k = dayKey(cursor);
      final alreadySettled =
          _savedDays.contains(k) || _overDays.contains(k) || k == _lastCompletedDay;
      if (!alreadySettled && _dailySpendTotals.containsKey(k)) {
        final spent = _dailySpendTotals[k] ?? 0.0;
        final transferred = _dailyTransferTotals[k] ?? 0.0;
        if (spent <= _dailyBudget) {
          _streak += 1;
          final leftover = (_dailyBudget - spent - transferred);
          if (leftover > 0) _savedBank += leftover;
          _savedDays = {..._savedDays, k};
          _overDays.remove(k);
        } else {
          _streak = 0;
          _overDays = {..._overDays, k};
          _savedDays.remove(k);
        }
        _lastCompletedDay = k;
        changed = true;
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    if (changed) {
      await _storage.saveLastCompletedDay(_lastCompletedDay);
      await _storage.saveStreak(_streak);
      await _storage.saveSavedBank(_savedBank);
      await _storage.saveDaySet(true, _savedDays);
      await _storage.saveDaySet(false, _overDays);
    }
  }

  Future<bool> finishDayForToday() async {
    final now = DateTime.now();
    final today = dayKey(now);
    if (_lastCompletedDay == today ||
        _savedDays.contains(today) ||
        _overDays.contains(today)) {
      return _savedDays.contains(today) || remainingToday >= 0;
    }
    _lastCompletedDay = today;
    final success = remainingToday >= 0;
    if (success) {
      _streak += 1;
      final leftover = remainingToday - (_dailyTransferTotals[today] ?? 0.0);
      if (leftover > 0) {
        _savedBank += leftover;
      }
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
    final removedTransfers = _expenses
        .where((e) =>
            e.isSavingsTransfer &&
            e.createdAt.year == now.year &&
            e.createdAt.month == now.month &&
            e.createdAt.day == now.day)
        .fold(0.0, (sum, e) => sum + e.amount);
    if (removedTransfers > 0) {
      _savedBank = (_savedBank - removedTransfers).clamp(0.0, double.infinity);
    }
    _expenses = _expenses
        .where((e) =>
            e.createdAt.year != now.year ||
            e.createdAt.month != now.month ||
            e.createdAt.day != now.day)
        .toList();
    _rebuildCaches();
    notifyListeners();
    if (removedTransfers > 0) {
      await _storage.saveSavedBank(_savedBank);
    }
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
    _sarcasmLevel = 'Cheeky';
    _resetDay = 'Monday';
    _remindersEnabled = true;
    _advisoryEnabled = true;
    _rewardsEnabled = true;
    _blurBalances = false;
    _lockHistoryEdit = false;
    _lastPaymentMethod = 'Cash';
    _upcomingFixedBills = 0.0;
    _backupReminderDismissed = false;
    _savedBank = 0.0;
    _streak = 0;
    _lastCompletedDay = '';
    _savedDays = {};
    _overDays = {};
    _expenses = [];
    _quickLogs = [];
    _pendingQuickSuggest = null;
    _rebuildCaches();
    notifyListeners();
    await _syncWidget();
  }

  String exportJson() {
    return jsonEncode({
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'onboarded': _onboarded,
      'profileName': _profileName,
      'profileAvatar': _profileAvatar,
      'dailyBudget': _dailyBudget,
      'currency': _currency,
      'themeMode': _themeMode.name,
      'sarcasmLevel': _sarcasmLevel,
      'resetDay': _resetDay,
      'remindersEnabled': _remindersEnabled,
      'advisoryEnabled': _advisoryEnabled,
      'rewardsEnabled': _rewardsEnabled,
      'blurBalances': _blurBalances,
      'lockHistoryEdit': _lockHistoryEdit,
      'lastPaymentMethod': _lastPaymentMethod,
      'upcomingFixedBills': _upcomingFixedBills,
      'backupReminderDismissed': _backupReminderDismissed,
      'savedBank': _savedBank,
      'streak': _streak,
      'lastCompletedDay': _lastCompletedDay,
      'savedDays': _savedDays.toList(),
      'overDays': _overDays.toList(),
      'expenses': _expenses.map((e) => e.toJson()).toList(),
      'quickLogs': _quickLogs.map((q) => q.toJson()).toList(),
    });
  }

  Future<bool> importJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      final rawBudget = (decoded['dailyBudget'] as num?)?.toDouble() ?? 50.0;
      if (!isValidAmount(rawBudget)) return false;

      final rawSavedBank = (decoded['savedBank'] as num?)?.toDouble() ?? 0.0;
      final safeSavedBank =
          (rawSavedBank.isFinite && rawSavedBank >= 0) ? rawSavedBank : 0.0;

      final rawStreak = (decoded['streak'] as num?)?.toInt() ?? 0;
      final safeStreak = rawStreak >= 0 ? rawStreak : 0;

      final rawCurrency = decoded['currency'] as String? ?? _currency;
      final safeCurrency =
          currencies.contains(rawCurrency) ? rawCurrency : 'RM';

      final rawAvatar = decoded['profileAvatar'] as String? ?? _profileAvatar;
      final safeAvatar = avatars.contains(rawAvatar) ? rawAvatar : avatars.first;

      final rawSarcasm = decoded['sarcasmLevel'] as String? ?? _sarcasmLevel;
      final safeSarcasm = _normalizeSarcasm(rawSarcasm);

      final rawBills =
          (decoded['upcomingFixedBills'] as num?)?.toDouble() ?? 0.0;
      final safeBills =
          (rawBills.isFinite && rawBills >= 0 && rawBills <= maxAmount)
              ? rawBills
              : 0.0;

      final rawPayment =
          (decoded['lastPaymentMethod'] as String?)?.trim() ?? 'Cash';
      final safePayment = rawPayment.isEmpty ? 'Cash' : rawPayment;

      final rawResetDay = decoded['resetDay'] as String? ?? _resetDay;
      final safeResetDay =
          resetDays.contains(rawResetDay) ? rawResetDay : 'Monday';

      final rawTheme = decoded['themeMode'] as String? ?? _themeMode.name;
      final safeTheme = switch (rawTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

      final importedExpenses = <Expense>[];
      final seenExpenseIds = <String>{};
      final rawExpenses = decoded['expenses'];
      if (rawExpenses is List<dynamic>) {
        for (final item in rawExpenses) {
          if (item is! Map) continue;
          try {
            final e = Expense.fromJson(Map<String, dynamic>.from(item));
            if (isValidAmount(e.amount) && seenExpenseIds.add(e.id)) {
              importedExpenses.add(e);
            }
          } catch (_) {}
        }
      }
      importedExpenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final importedQuickLogs = <QuickLogShortcut>[];
      final seenQuickIds = <String>{};
      final rawQuickLogs = decoded['quickLogs'];
      if (rawQuickLogs is List<dynamic>) {
        for (final item in rawQuickLogs) {
          if (item is! Map) continue;
          try {
            final q = QuickLogShortcut.fromJson(Map<String, dynamic>.from(item));
            if (isValidAmount(q.amount) && seenQuickIds.add(q.id)) {
              importedQuickLogs.add(q);
            }
          } catch (_) {}
        }
      }

      final importedSavedDays = <String>{};
      if (decoded['savedDays'] is List<dynamic>) {
        for (final d in decoded['savedDays'] as List<dynamic>) {
          if (d is String && d.isNotEmpty) importedSavedDays.add(d);
        }
      }

      final importedOverDays = <String>{};
      if (decoded['overDays'] is List<dynamic>) {
        for (final d in decoded['overDays'] as List<dynamic>) {
          if (d is String && d.isNotEmpty) importedOverDays.add(d);
        }
      }

      _onboarded = decoded['onboarded'] as bool? ?? true;
      _profileName = (decoded['profileName'] as String? ?? '').trim();
      _profileAvatar = safeAvatar;
      _dailyBudget = rawBudget;
      _currency = safeCurrency;
      _themeMode = safeTheme;
      _sarcasmLevel = safeSarcasm;
      _resetDay = safeResetDay;
      _remindersEnabled = decoded['remindersEnabled'] as bool? ?? true;
      _advisoryEnabled = decoded['advisoryEnabled'] as bool? ?? true;
      _rewardsEnabled = decoded['rewardsEnabled'] as bool? ?? true;
      _blurBalances = decoded['blurBalances'] as bool? ?? false;
      _lockHistoryEdit = decoded['lockHistoryEdit'] as bool? ?? false;
      _lastPaymentMethod = safePayment;
      _upcomingFixedBills = safeBills;
      _backupReminderDismissed =
          decoded['backupReminderDismissed'] as bool? ?? false;
      _savedBank = safeSavedBank;
      _streak = safeStreak;
      _lastCompletedDay = decoded['lastCompletedDay'] as String? ?? '';
      _savedDays = importedSavedDays;
      _overDays = importedOverDays;
      _expenses = importedExpenses;
      _quickLogs = importedQuickLogs;
      _pendingQuickSuggest = null;
      _rebuildCaches();

      await _storage.saveOnboarded(_onboarded);
      await _storage.saveProfileName(_profileName);
      await _storage.saveProfileAvatar(_profileAvatar);
      await _storage.saveDailyBudget(_dailyBudget);
      await _storage.saveCurrency(_currency);
      await _storage.saveThemeMode(_themeMode);
      await _storage.saveSarcasmLevel(_sarcasmLevel);
      await _storage.saveResetDay(_resetDay);
      await _storage.saveRemindersEnabled(_remindersEnabled);
      await _storage.saveAdvisoryEnabled(_advisoryEnabled);
      await _storage.saveRewardsEnabled(_rewardsEnabled);
      await _storage.saveBlurBalances(_blurBalances);
      await _storage.saveLockHistoryEdit(_lockHistoryEdit);
      await _storage.saveLastPaymentMethod(_lastPaymentMethod);
      await _storage.saveUpcomingFixedBills(_upcomingFixedBills);
      await _storage.saveBackupReminderDismissed(_backupReminderDismissed);
      await _storage.saveSavedBank(_savedBank);
      await _storage.saveStreak(_streak);
      await _storage.saveLastCompletedDay(_lastCompletedDay);
      await _storage.saveDaySet(true, _savedDays);
      await _storage.saveDaySet(false, _overDays);
      await _storage.saveExpenses(_expenses);
      await _storage.saveQuickLogs(_quickLogs);

      notifyListeners();
      await _syncWidget();
      return true;
    } catch (_) {
      return false;
    }
  }

  String exportEncryptedBackup(String passphrase) {
    return BackupService.encryptJson(exportJson(), passphrase);
  }

  Future<bool> importEncryptedBackup(String envelope, String passphrase) async {
    try {
      final plainJson = BackupService.decryptJson(envelope, passphrase);
      return await importJson(plainJson);
    } catch (_) {
      return false;
    }
  }

  String exportCsv() => BackupService.toCsv(_expenses, _currency);

  Future<void> loadSampleWeek() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final b = _dailyBudget > 0 ? _dailyBudget : 50.0;

    DateTime at(int daysAgo, int hour, int minute) {
      final d = today.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    final fixtures = <Expense>[
      // 6 days ago: comfortably under budget (saved)
      Expense(
        id: 'sample-6-1',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.24).toStringAsFixed(2)),
        createdAt: at(6, 12, 30),
        note: 'Nasi lemak',
        paymentMethod: 'QR',
      ),
      Expense(
        id: 'sample-6-2',
        category: ExpenseCategory.coffee,
        amount: double.parse((b * 0.16).toStringAsFixed(2)),
        createdAt: at(6, 15, 10),
        note: 'Iced kopi',
        paymentMethod: 'Cash',
      ),
      // 5 days ago: close-call (~10% left)
      Expense(
        id: 'sample-5-1',
        category: ExpenseCategory.groceries,
        amount: double.parse((b * 0.62).toStringAsFixed(2)),
        createdAt: at(5, 18, 20),
        note: 'Mini mart run',
        paymentMethod: 'Card',
      ),
      Expense(
        id: 'sample-5-2',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.28).toStringAsFixed(2)),
        createdAt: at(5, 20, 5),
        note: 'Mamak dinner',
        paymentMethod: 'QR',
      ),
      // 4 days ago: exact zero left
      Expense(
        id: 'sample-4-1',
        category: ExpenseCategory.fuel,
        amount: double.parse((b * 0.6).toStringAsFixed(2)),
        createdAt: at(4, 9, 15),
        note: 'Petrol top-up',
        paymentMethod: 'Card',
      ),
      Expense(
        id: 'sample-4-2',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.4).toStringAsFixed(2)),
        createdAt: at(4, 13, 0),
        note: 'Chicken rice set',
        paymentMethod: 'eWallet',
      ),
      // 3 days ago: overspent
      Expense(
        id: 'sample-3-1',
        category: ExpenseCategory.shopping,
        amount: double.parse((b * 0.96).toStringAsFixed(2)),
        createdAt: at(3, 14, 45),
        note: 'Weekend impulse buy',
        paymentMethod: 'Card',
      ),
      Expense(
        id: 'sample-3-2',
        category: ExpenseCategory.coffee,
        amount: double.parse((b * 0.3).toStringAsFixed(2)),
        createdAt: at(3, 16, 20),
        note: 'Iced latte',
        paymentMethod: 'QR',
      ),
      // 2 days ago: under budget (saved) + savings transfer
      Expense(
        id: 'sample-2-1',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.36).toStringAsFixed(2)),
        createdAt: at(2, 12, 15),
        note: 'Mixed rice',
        paymentMethod: 'QR',
      ),
      Expense(
        id: 'sample-2-2',
        category: ExpenseCategory.other,
        amount: double.parse((b * 0.3).toStringAsFixed(2)),
        createdAt: at(2, 21, 0),
        note: 'Transferred to Savings',
        paymentMethod: 'Bank',
        isSavingsTransfer: true,
      ),
      // 1 day ago: under budget (saved)
      Expense(
        id: 'sample-1-1',
        category: ExpenseCategory.transport,
        amount: double.parse((b * 0.14).toStringAsFixed(2)),
        createdAt: at(1, 8, 40),
        note: 'MRT pass',
        paymentMethod: 'eWallet',
      ),
      Expense(
        id: 'sample-1-2',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.32).toStringAsFixed(2)),
        createdAt: at(1, 13, 25),
        note: 'Cafe lunch',
        paymentMethod: 'QR',
      ),
      // Today: 2 QR scans + coffee
      Expense(
        id: 'sample-0-1',
        category: ExpenseCategory.coffee,
        amount: double.parse((b * 0.16).toStringAsFixed(2)),
        createdAt: DateTime(now.year, now.month, now.day, 8, 30),
        note: 'Morning latte',
        paymentMethod: 'QR',
      ),
      Expense(
        id: 'sample-0-2',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.24).toStringAsFixed(2)),
        createdAt: DateTime(now.year, now.month, now.day, 12, 45),
        note: 'Lunch bowl',
        paymentMethod: 'QR',
      ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final sampleQuickLogs = <QuickLogShortcut>[
      QuickLogShortcut(
        id: 'sample-ql-1',
        category: ExpenseCategory.coffee,
        amount: double.parse((b * 0.16).toStringAsFixed(0)),
        label: 'Iced Latte',
      ),
      QuickLogShortcut(
        id: 'sample-ql-2',
        category: ExpenseCategory.food,
        amount: double.parse((b * 0.24).toStringAsFixed(0)),
        label: 'Lunch',
      ),
      QuickLogShortcut(
        id: 'sample-ql-3',
        category: ExpenseCategory.transport,
        amount: double.parse((b * 0.1).toStringAsFixed(0)),
        label: 'MRT',
      ),
    ];

    final newSavedDays = <String>{
      dayKey(today.subtract(const Duration(days: 6))),
      dayKey(today.subtract(const Duration(days: 5))),
      dayKey(today.subtract(const Duration(days: 4))),
      dayKey(today.subtract(const Duration(days: 2))),
      dayKey(today.subtract(const Duration(days: 1))),
    };
    final newOverDays = <String>{
      dayKey(today.subtract(const Duration(days: 3))),
    };

    _expenses = fixtures;
    _quickLogs = sampleQuickLogs;
    _savedDays = newSavedDays;
    _overDays = newOverDays;
    _streak = 2;
    _savedBank = double.parse((b * 1.45).toStringAsFixed(2));
    _lastCompletedDay = dayKey(today.subtract(const Duration(days: 1)));
    _pendingQuickSuggest = null;
    _rebuildCaches();

    await _storage.saveExpenses(_expenses);
    await _storage.saveQuickLogs(_quickLogs);
    await _storage.saveDaySet(true, _savedDays);
    await _storage.saveDaySet(false, _overDays);
    await _storage.saveStreak(_streak);
    await _storage.saveSavedBank(_savedBank);
    await _storage.saveLastCompletedDay(_lastCompletedDay);

    notifyListeners();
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
      paceLabel: paceLabel,
      streak: _streak,
      moodEmoji: moodEmoji,
      blurBalances: _blurBalances,
    );
  }
}
