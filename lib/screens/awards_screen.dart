import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../state/budget_controller.dart';
import '../widgets/summary_card_dialog.dart';

class AwardsScreen extends StatefulWidget {
  const AwardsScreen({super.key, required this.controller});

  final BudgetController controller;

  @override
  State<AwardsScreen> createState() => _AwardsScreenState();
}

class _AwardsScreenState extends State<AwardsScreen> {
  static final _monthFormat = DateFormat('MMMM yyyy');
  static final _dayFormat = DateFormat('d MMM');

  late DateTime _viewMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _viewMonth = DateTime(now.year, now.month, 1);
  }

  BudgetController get controller => widget.controller;

  String _mask(String text) => controller.blurBalances ? '••••' : text;

  void _shiftMonth(int delta) {
    setState(() {
      _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta, 1);
    });
  }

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
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: theme.brightness == Brightness.dark
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFFC75100),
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
    final monthLabel = _monthFormat.format(_viewMonth);
    final firstDay = DateTime(_viewMonth.year, _viewMonth.month, 1);
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday = 0
    final mUsed = controller.monthlyUsed(_viewMonth.year, _viewMonth.month);
    final mSaved = controller.monthlySaved(_viewMonth.year, _viewMonth.month);
    final nextText = controller.totalSaved >= 1000
        ? 'Max tier reached!'
        : '${_mask(controller.formatAmount(tier.max - controller.totalSaved))} more to next tier';
    final isSavage = controller.sarcasmLevel == 'Savage';
    final isDark = theme.brightness == Brightness.dark;
    final closeBg = isDark
        ? const Color(0xFF4E3410)
        : const Color(0xFFFFECB3);
    final closeFg = isDark
        ? const Color(0xFFFFCC80)
        : const Color(0xFF8D4E00);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer.withAlpha(180),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: isSavage
                ? BorderSide(
                    color: isDark
                        ? const Color(0xFFFF8A65)
                        : const Color(0xFFD84315),
                    width: 1.5,
                  )
                : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Savings Tier',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimaryContainer,
                        ),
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
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFFFFB74D)
                              : const Color(0xFFC75100),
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
                        '${_mask(controller.formatAmount(controller.totalSaved))} total saved toward your goal!',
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
                  '${_mask(controller.formatAmount(controller.totalSaved))} total saved (${_mask(controller.formatAmount(controller.savedToday))} today) • ${controller.xp} XP\n$nextText',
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _onMidnightButtonTap(context),
                      icon: const Icon(Icons.schedule_rounded, size: 18),
                      label: Text(
                        controller.canClaimMidnightReward
                            ? 'Claim 00:00 Rewards'
                            : 'Unlocks at 00:00 (New Day)',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showSummaryCardDialog(
                        context: context,
                        controller: controller,
                      ),
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: const Text('Summary Card'),
                    ),
                  ],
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
                    IconButton(
                      tooltip: 'Previous month',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => _shiftMonth(-1),
                    ),
                    Expanded(
                      child: Text(
                        monthLabel,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: () => _shiftMonth(1),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withAlpha(150),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Saved this month',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              _mask(controller.formatAmount(mSaved)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Used this month',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              _mask(controller.formatAmount(mUsed)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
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
                    final dt = DateTime(_viewMonth.year, _viewMonth.month, day);
                    final isToday = dt.year == now.year &&
                        dt.month == now.month &&
                        dt.day == now.day;
                    final daySpent = controller.spentForDay(dt);
                    final daySaved = controller.savedForDay(dt);
                    final heat = controller.heatForDay(dt);
                    final bg = switch (heat) {
                      DayHeat.over => colors.errorContainer,
                      DayHeat.closeCall => closeBg,
                      DayHeat.saved => colors.primaryContainer,
                      DayHeat.none => colors.surface,
                    };
                    final fg = switch (heat) {
                      DayHeat.over => colors.error,
                      DayHeat.closeCall => closeFg,
                      DayHeat.saved => colors.onPrimaryContainer,
                      DayHeat.none => colors.onSurfaceVariant,
                    };

                    final heatSemantic = switch (heat) {
                      DayHeat.over => 'over budget',
                      DayHeat.closeCall => 'close call',
                      DayHeat.saved => 'saved under budget',
                      DayHeat.none => 'no spending logged',
                    };

                    return Semantics(
                      button: true,
                      label:
                          '${_dayFormat.format(dt)}${isToday ? ', today' : ''}, $heatSemantic',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          final label = _dayFormat.format(dt);
                          final msg = heat == DayHeat.none
                              ? '$label: No spending logged yet'
                              : heat == DayHeat.over
                                  ? '$label: Used ${_mask(controller.formatAmount(daySpent))} (Over by ${_mask(controller.formatAmount(daySpent - controller.dailyBudget))})'
                                  : '$label: Used ${_mask(controller.formatAmount(daySpent))} • Saved ${_mask(controller.formatAmount(daySaved))}';
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10),
                            border: isToday
                                ? Border.all(color: colors.primary, width: 2)
                                : null,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$day',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                  height: 1.0,
                                ),
                              ),
                              if (heat != DayHeat.none) ...[
                                const SizedBox(height: 2),
                                switch (heat) {
                                  DayHeat.saved => Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: fg,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  DayHeat.closeCall => Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: fg,
                                          width: 1.2,
                                        ),
                                      ),
                                    ),
                                  DayHeat.over => Text(
                                      '×',
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        color: fg,
                                        height: 0.9,
                                      ),
                                    ),
                                  DayHeat.none => const SizedBox.shrink(),
                                },
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _legendDot(theme, colors.primaryContainer, 'Saved'),
                    _legendDot(theme, closeBg, 'Close call'),
                    _legendDot(theme, colors.errorContainer, 'Over'),
                  ],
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
            mainAxisExtent: 136,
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
        ),
      ),
    );
  }

  Widget _legendDot(ThemeData theme, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 0.8,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
