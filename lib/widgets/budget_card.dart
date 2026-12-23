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

    final startColor = isOver
        ? colors.errorContainer.withAlpha(220)
        : colors.primaryContainer;
    final endColor = isOver
        ? colors.errorContainer.withAlpha(140)
        : colors.secondaryContainer.withAlpha(170);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: (isOver ? colors.error : colors.primary).withAlpha(45),
        ),
        boxShadow: [
          BoxShadow(
            color: (isOver ? colors.error : colors.primary).withAlpha(24),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    isOver ? 'Over budget today' : 'Left today',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isOver
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: TextButton.icon(
                    onPressed: onEditBudget,
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: Text(
                      'Budget: ${controller.formatAmount(controller.dailyBudget)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: isOver
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                    ),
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
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: anim,
                        curve: Curves.easeOutBack,
                      ),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text(
                      controller.moodEmoji,
                      key: ValueKey(controller.moodEmoji),
                      style: const TextStyle(fontSize: 42),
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
                      child: Container(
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
                Flexible(
                  child: Text(
                    'Spent: ${controller.formatAmount(controller.spentToday)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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
                      color: theme.brightness == Brightness.dark
                          ? const Color(0xFFFFB74D)
                          : const Color(0xFFC75100),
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
