import 'package:flutter/material.dart';

import '../state/budget_controller.dart';

class BudgetCard extends StatelessWidget {
  const BudgetCard({
    super.key,
    required this.controller,
    required this.onEditBudget,
  });

  final BudgetController controller;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = controller.progressToday;
    final remaining = controller.remainingToday;
    final isOver = controller.isOverBudget;

    final Color barColor = isOver
        ? colors.error
        : progress >= 0.8
            ? const Color(0xFFEF6C00)
            : colors.primary;

    return Card(
      elevation: 0,
      color: isOver
          ? colors.errorContainer.withAlpha(180)
          : colors.primaryContainer.withAlpha(180),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  isOver ? 'Over budget today' : 'Left today',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isOver
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onEditBudget,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text(
                    'Budget: ${controller.formatAmount(controller.dailyBudget)}',
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: isOver
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: remaining),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Text(
                        controller.formatAmount(value),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          color: isOver
                              ? colors.error
                              : colors.onPrimaryContainer,
                        ),
                      );
                    },
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(controller.moodMessage),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: Text(
                      controller.moodEmoji,
                      key: ValueKey(controller.moodEmoji),
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 14,
                width: double.infinity,
                color: colors.surface.withAlpha(190),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: progress),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: value.clamp(0.0, 1.0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Spent: ${controller.formatAmount(controller.spentToday)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF6C00).withAlpha(38),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '🔥 ${controller.streak}-day streak',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFC75100),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
