import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../state/budget_controller.dart';

Future<void> showAddExpenseSheet({
  required BuildContext context,
  required BudgetController controller,
  ExpenseCategory initialCategory = ExpenseCategory.food,
  Expense? existingExpense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _AddExpenseSheet(
      controller: controller,
      initialCategory: existingExpense?.category ?? initialCategory,
      existingExpense: existingExpense,
    ),
  );
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({
    required this.controller,
    required this.initialCategory,
    this.existingExpense,
  });

  final BudgetController controller;
  final ExpenseCategory initialCategory;
  final Expense? existingExpense;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  static const _baseMethods = ['Cash', 'eWallet', 'Card', 'QR'];
  late ExpenseCategory _category;
  late String _paymentMethod;
  late List<String> _methods;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  String? _amountError;

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _paymentMethod = widget.existingExpense?.paymentMethod ?? 'Cash';
    _methods = _baseMethods.contains(_paymentMethod)
        ? List.of(_baseMethods)
        : [..._baseMethods, _paymentMethod];
    final existing = widget.existingExpense;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.amount.truncateToDouble() == existing.amount
              ? existing.amount.toStringAsFixed(0)
              : existing.amount.toStringAsFixed(2)),
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = double.tryParse(_amountController.text.trim());
    if (parsed == null || parsed <= 0) {
      setState(() {
        _amountError = 'Please enter an amount greater than 0';
      });
      return;
    }
    setState(() => _amountError = null);

    if (_isEditing) {
      await widget.controller.updateExpense(
        widget.existingExpense!.copyWith(
          category: _category,
          amount: parsed,
          paymentMethod: _paymentMethod,
          note: _noteController.text.trim(),
        ),
      );
    } else {
      await widget.controller.addExpense(
        category: _category,
        amount: parsed,
        paymentMethod: _paymentMethod,
        note: _noteController.text.trim(),
        suggestQuickLog: true,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Edit Expense' : 'Add Detailed Expense',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ExpenseCategory.values.map((category) {
                final selected = category == _category;
                return ChoiceChip(
                  avatar: Icon(
                    category.icon,
                    size: 18,
                    color: selected
                        ? theme.colorScheme.onSecondaryContainer
                        : category.color,
                  ),
                  label: Text(category.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = category),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              autofocus: !_isEditing,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '${widget.controller.currency} ',
                errorText: _amountError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
              ),
              onChanged: (_) {
                if (_amountError != null) {
                  setState(() => _amountError = null);
                }
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _category.quickAmounts.map((value) {
                final label =
                    '${widget.controller.currency}${value.toStringAsFixed(0)}';
                return ActionChip(
                  label: Text(label),
                  onPressed: () {
                    setState(() {
                      _amountController.text = value.toStringAsFixed(0);
                      _amountError = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: _methods.map((method) {
                return ChoiceChip(
                  label: Text(method),
                  selected: _paymentMethod == method,
                  onSelected: (_) => setState(() => _paymentMethod = method),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g., Nasi lemak, iced latte...',
                prefixIcon: const Icon(Icons.edit_note_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _save,
              icon: Icon(_isEditing ? Icons.check_rounded : Icons.add_rounded),
              label: Text(_isEditing ? 'Save Changes' : 'Add Expense'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
