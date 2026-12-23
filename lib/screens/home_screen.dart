import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../state/budget_controller.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/budget_card.dart';
import '../widgets/quick_log_popup.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onEditBudget,
  });

  static final _timeFormat = DateFormat('h:mm a');

  final BudgetController controller;
  final VoidCallback onEditBudget;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final todayItems = controller.todayExpenses;
    final quickLogs = controller.quickLogs;
    final suggest = controller.pendingQuickSuggest;
    final remaining = controller.remainingToday;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
        BudgetCard(
          controller: controller,
          onEditBudget: onEditBudget,
        ),
        if (controller.advisoryEnabled) ...[
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Text(
                    controller.overAmount > 50
                        ? '🤡'
                        : controller.isOverBudget
                            ? '🙃'
                            : remaining > 0
                                ? '💡'
                                : '😅',
                    style: const TextStyle(fontSize: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      controller.advisoryText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (remaining > 0) ...[
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        controller.transferToSavings(remaining);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '🏦 Saved ${_mask(controller.formatAmount(remaining))}!',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        'Save ${_mask(controller.formatAmount(remaining))}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (suggest != null) ...[
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: colors.primaryContainer.withAlpha(110),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.primary),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(suggest.category.icon, color: suggest.category.color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pin "${suggest.label} ${_mask(controller.formatAmount(suggest.amount))}" to Quick Log?',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: controller.acceptQuickSuggest,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('Pin'),
                  ),
                  IconButton(
                    tooltip: 'Dismiss',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: controller.dismissQuickSuggest,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Flexible(
              child: Text(
                'Quick Log',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                quickLogs.isEmpty ? 'Personalized' : '1-tap instant add',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (quickLogs.isEmpty)
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No Quick Log shortcuts yet.\nTap + Add below and we\'ll suggest shortcuts for you!',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 112,
            ),
            itemCount: quickLogs.length,
            itemBuilder: (context, index) {
              final q = quickLogs[index];
              return _ScaleBounce(
                child: Stack(
                  children: [
                    Material(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          showQuickLogPopup(
                            context: context,
                            controller: controller,
                            shortcut: q,
                          );
                        },
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      q.category.color.withAlpha(40),
                                  child: Icon(
                                    q.category.icon,
                                    color: q.category.color,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  q.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _mask(controller.formatAmount(q.amount)),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        tooltip: 'Remove shortcut',
                        visualDensity: VisualDensity.compact,
                        iconSize: 16,
                        icon: Icon(Icons.close_rounded, color: colors.outline),
                        onPressed: () => controller.removeQuickLog(q.id),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Flexible(
              child: Text(
                "Today's Expenses",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                '${todayItems.length} item${todayItems.length == 1 ? '' : 's'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (todayItems.isEmpty)
          Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.savings_outlined, size: 38, color: colors.primary),
                  const SizedBox(height: 8),
                  Text(
                    'No spending yet today!',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap + Add below to log your first expense.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...todayItems.map((expense) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey('home_${expense.id}'),
                direction: DismissDirection.startToEnd,
                background: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, color: colors.onPrimaryContainer),
                      const SizedBox(width: 8),
                      Text(
                        'Edit',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                confirmDismiss: (_) => _confirmAndEdit(context, expense),
                child: Card(
                  elevation: 0,
                  color: colors.surfaceContainerLow,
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
                      expense.note.isEmpty ? expense.category.label : expense.note,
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
                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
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
      ),
    );
  }
}

class _ScaleBounce extends StatefulWidget {
  const _ScaleBounce({required this.child});

  final Widget child;

  @override
  State<_ScaleBounce> createState() => _ScaleBounceState();
}

class _ScaleBounceState extends State<_ScaleBounce> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
