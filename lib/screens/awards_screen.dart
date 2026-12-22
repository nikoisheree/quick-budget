import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/budget_controller.dart';

class AwardsScreen extends StatelessWidget {
  const AwardsScreen({super.key, required this.controller});

  final BudgetController controller;

  void _showDuoDialog(
    BuildContext context, {
    required String icon,
    required String title,
    required String desc,
    required String xp,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: colors.primary, width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Text(icon, style: const TextStyle(fontSize: 44)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEF6C00).withAlpha(40),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                xp,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFC75100),
                ),
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'AWESOME',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onMidnightButtonTap(BuildContext context) async {
    if (controller.canClaimMidnightReward) {
      final success = await controller.finishDayForToday();
      if (!context.mounted || !controller.rewardsEnabled) return;
      _showDuoDialog(
        context,
        icon: success ? '🏆' : '😭',
        title: success ? 'Day Complete!' : 'Day Ended Over Budget',
        desc: success
            ? 'Streak extended to 🔥 ${controller.streak} days!'
            : 'Tomorrow is a fresh chance to redeem yourself!',
        xp: success
            ? '+${(controller.remainingToday * 2).round().clamp(25, 999)} XP'
            : '+0 XP',
      );
      return;
    }

    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final diff = nextMidnight.difference(now);
    final hrs = diff.inHours;
    final mins = diff.inMinutes % 60;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('⏳ Unlocks at 00:00 (${hrs}h ${mins}m left)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tier = controller.currentTier;
    final badges = controller.badges;
    final now = DateTime.now();
    final monthLabel = DateFormat('MMMM yyyy').format(now);
    final firstDay = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday = 0
    final nextText = controller.totalSaved >= 1000
        ? 'Max tier reached!'
        : '${controller.formatAmount(tier.max - controller.totalSaved)} more to next tier';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer.withAlpha(180),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Savings Tier',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF6C00).withAlpha(40),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '🔥 ${controller.streak}-day streak',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC75100),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _showDuoDialog(
                    context,
                    icon: tier.emoji,
                    title: tier.name,
                    desc:
                        '${controller.formatAmount(controller.totalSaved)} total saved toward your goal!',
                    xp: '${controller.xp} XP',
                  ),
                  child: Text(tier.emoji, style: const TextStyle(fontSize: 58)),
                ),
                const SizedBox(height: 4),
                Text(
                  tier.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${controller.formatAmount(controller.totalSaved)} total saved (${controller.formatAmount(controller.savedToday)} today) • ${controller.xp} XP\n$nextText',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer.withAlpha(210),
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: controller.tierProgress,
                    minHeight: 12,
                    backgroundColor: colors.surface.withAlpha(180),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () => _onMidnightButtonTap(context),
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(
                    controller.canClaimMidnightReward
                        ? 'Claim 00:00 Rewards'
                        : 'Unlocks at 00:00 (New Day)',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          color: colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      monthLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${controller.unlockedBadgeCount}/${badges.length} badges',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      .map(
                        (d) => Expanded(
                          child: Text(
                            d,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 6),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemCount: leadingBlanks + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < leadingBlanks) {
                      return const SizedBox.shrink();
                    }
                    final day = index - leadingBlanks + 1;
                    final dt = DateTime(now.year, now.month, day);
                    final key = BudgetController.dayKey(dt);
                    final isToday = day == now.day;
                    final isSaved = controller.savedDays.contains(key) ||
                        (isToday &&
                            controller.hasActivityToday &&
                            !controller.isOverBudget);
                    final isOver = controller.overDays.contains(key) ||
                        (isToday && controller.isOverBudget);

                    final bg = isOver
                        ? colors.errorContainer
                        : isSaved
                            ? colors.primaryContainer
                            : colors.surface;
                    final fg = isOver
                        ? colors.error
                        : isSaved
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant;

                    return Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday
                            ? Border.all(color: colors.primary, width: 2)
                            : null,
                      ),
                      child: Text(
                        '$day',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
          ),
          itemCount: badges.length,
          itemBuilder: (context, index) {
            final b = badges[index];
            return Opacity(
              opacity: b.unlocked ? 1.0 : 0.45,
              child: Card(
                elevation: 0,
                color: colors.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: b.unlocked ? colors.primary : colors.outlineVariant,
                    width: b.unlocked ? 1.6 : 1.0,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: b.unlocked
                      ? () => _showDuoDialog(
                            context,
                            icon: b.icon,
                            title: b.name,
                            desc: b.desc,
                            xp: '+50 XP',
                          )
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(b.icon, style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 4),
                        Text(
                          b.name,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.desc,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
