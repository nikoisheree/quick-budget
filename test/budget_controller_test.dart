import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_budget/models/expense.dart';
import 'package:quick_budget/services/budget_storage.dart';
import 'package:quick_budget/state/budget_controller.dart';

class _FakeStorage extends BudgetStorage {
  double budget = 50.0;
  List<Expense> items = [];

  @override
  Future<double> loadDailyBudget() async => budget;

  @override
  Future<void> saveDailyBudget(double amount) async => budget = amount;

  @override
  Future<String> loadCurrency() async => 'RM';

  @override
  Future<ThemeMode> loadThemeMode() async => ThemeMode.system;

  @override
  Future<List<Expense>> loadExpenses() async => items;

  @override
  Future<void> saveExpenses(List<Expense> expenses) async => items = expenses;

  @override
  Future<void> syncWidget({
    required double dailyBudget,
    required double spentToday,
    required String currency,
  }) async {}
}

void main() {
  test('calculates remaining budget and supports add/edit/delete', () async {
    final controller = BudgetController(storage: _FakeStorage());
    await controller.init();

    expect(controller.dailyBudget, 50.0);
    expect(controller.remainingToday, 50.0);

    await controller.addExpense(
      category: ExpenseCategory.food,
      amount: 12.5,
      note: 'Lunch',
    );
    expect(controller.spentToday, 12.5);
    expect(controller.remainingToday, 37.5);
    expect(controller.progressToday, 0.25);

    final added = controller.expenses.first;
    await controller.updateExpense(added.copyWith(amount: 20.0));
    expect(controller.spentToday, 20.0);
    expect(controller.remainingToday, 30.0);

    await controller.deleteExpense(added.id);
    expect(controller.spentToday, 0.0);
    expect(controller.remainingToday, 50.0);
  });
}
