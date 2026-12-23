import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../state/budget_controller.dart';
import '../widgets/add_expense_sheet.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.controller});

  static final _dayDateFormat = DateFormat('EEE, d MMM yyyy');
  static final _timeFormat = DateFormat('h:mm a');

  final BudgetController controller;

  String _mask(String text) => controller.blurBalances ? '••••' : text;

  Future<bool> _confirmAndEdit(BuildContext context, Expense expense) async {
    if (controller.lockHistoryEdit) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Expense?'),
          content: const Text(
            'History edit confirmation is turned on in Settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Edit'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return false;
    }
    if (!context.mounted) return false;
    await showAddExpenseSheet(
      context: context,
      controller: controller,
      existingExpense: expense,
    );
    return false;
  }

  String _dayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) return 'Today';
    if (day == yesterday) return 'Yesterday';
    return _dayDateFormat.format(day);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = controller.groupedExpenses;
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    if (days.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 56,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                'No history yet',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your saved expenses will appear here so you can edit or delete any mistake.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: days.length,
          itemBuilder: (context, index) {
        final day = days[index];
        final items = grouped[day]!;
        final dayTotal = items.fold(0.0, (sum, e) => sum + e.amount);

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        _dayLabel(day),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        _mask(controller.formatAmount(dayTotal)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...items.map((expense) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Dismissible(
                    key: ValueKey('hist_${expense.id}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) => _confirmAndEdit(context, expense),
                    child: Card(
                      elevation: 0,
                      color: theme.colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: expense.category.color.withAlpha(40),
                          child: Icon(
                            expense.category.icon,
                            color: expense.category.color,
                          ),
                        ),
                        title: Text(
                          expense.note.isEmpty
                              ? expense.category.label
                              : expense.note,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${expense.category.label} • ${expense.paymentMethod} • ${_timeFormat.format(expense.createdAt)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _mask(controller.formatAmount(expense.amount)),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                              ),
                              onPressed: () {
                                final deleted = expense;
                                controller.deleteExpense(deleted.id);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      duration: const Duration(seconds: 3),
                                      content: Text(
                                        'Deleted ${_mask(controller.formatAmount(deleted.amount))} ${deleted.note.isEmpty ? deleted.category.label : deleted.note}',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                      action: SnackBarAction(
                                        label: 'Undo',
                                        onPressed: () {
                                          controller.addExpense(
                                            category: deleted.category,
                                            amount: deleted.amount,
                                            note: deleted.note,
                                            paymentMethod: deleted.paymentMethod,
                                            createdAt: deleted.createdAt,
                                          );
                                        },
                                      ),
                                    ),
                                  );
                              },
                            ),
                          ],
                        ),
                        onTap: () => _confirmAndEdit(context, expense),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
        ),
      ),
    );
  }
}
