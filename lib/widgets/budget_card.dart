import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/budget_controller.dart';

class BudgetCard extends StatelessWidget {
  const BudgetCard({
    super.key,
    required this.controller,
    required this.onEditBudget,
  });

  final BudgetController controller;
  final VoidCallback onEditBudget;

  String _mask(String text) => controller.blurBalances ? '••••' : text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isSavage = controller.sarcasmLevel == 'Savage';
    final progress = controller.progressToday;
    final remaining = controller.remainingToday;
    final isOver = controller.isOverBudget;
    final pace = controller.budgetPace;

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

    final Color borderColor = isSavage
        ? (isDark ? const Color(0xFFFF8A65) : const Color(0xFFD84315))
            .withAlpha(isOver ? 160 : 120)
        : (isOver ? colors.error : colors.primary).withAlpha(45);

    final Color paceBg = switch (pace) {
      BudgetPace.onTrack => colors.primary.withAlpha(32),
      BudgetPace.tight => const Color(0xFFEF6C00).withAlpha(40),
      BudgetPace.over => colors.error.withAlpha(36),
    };
    final Color paceFg = switch (pace) {
      BudgetPace.onTrack => isDark ? colors.primary : colors.onPrimaryContainer,
      BudgetPace.tight =>
        isDark ? const Color(0xFFFFB74D) : const Color(0xFFC75100),
      BudgetPace.over => colors.error,
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: borderColor,
          width: isSavage ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (isSavage
                    ? const Color(0xFFD84315)
                    : (isOver ? colors.error : colors.primary))
                .withAlpha(24),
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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          isOver ? 'Over budget' : 'Left today',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isOver
                                ? colors.onErrorContainer
                                : colors.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: paceBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          controller.paceLabel,
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: paceFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onEditBudget,
                  icon: const Icon(Icons.edit_rounded, size: 15),
                  label: Text(
                    'Budget: ${_mask(controller.formatAmount(controller.dailyBudget))}',
                    maxLines: 1,
                    softWrap: false,
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    ),
                    child: controller.blurBalances
                        ? Text(
                            '••••',
                            key: const ValueKey('blurred'),
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: isOver
                                  ? colors.error
                                  : colors.onPrimaryContainer,
                            ),
                          )
                        : TweenAnimationBuilder<double>(
                            key: const ValueKey('visible'),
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
                ),
                Semantics(
                  button: true,
                  label: 'Daily mood ${controller.moodEmoji}. Tap for tip.',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(controller.moodMessage),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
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
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: barColor),
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedColor, _) {
                    return TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: value.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: animatedColor ?? barColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            if (controller.upcomingFixedBills > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Effective left (after ${_mask(controller.formatAmount(controller.upcomingFixedBills))} bills): ${_mask(controller.formatAmount(controller.effectiveRemaining))}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isOver
                      ? colors.onErrorContainer
                      : colors.onPrimaryContainer.withAlpha(215),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Spent: ${_mask(controller.formatAmount(controller.spentToday))}',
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
