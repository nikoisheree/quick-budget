import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../state/budget_controller.dart';

Future<void> showSummaryCardDialog({
  required BuildContext context,
  required BudgetController controller,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _SummaryCardDialog(controller: controller),
  );
}

class _SummaryCardDialog extends StatefulWidget {
  const _SummaryCardDialog({required this.controller});

  final BudgetController controller;

  @override
  State<_SummaryCardDialog> createState() => _SummaryCardDialogState();
}

class _SummaryCardDialogState extends State<_SummaryCardDialog> {
  static final _dateFormat = DateFormat('EEE, d MMM yyyy');
  late bool _blurred;

  @override
  void initState() {
    super.initState();
    _blurred = widget.controller.blurBalances;
  }

  String _mask(String text) => _blurred ? '••••' : text;

  String _buildShareText() {
    final c = widget.controller;
    final date = _dateFormat.format(DateTime.now());
    final remaining = _mask(c.formatAmount(c.remainingToday));
    final spent = _mask(c.formatAmount(c.spentToday));
    final budget = _mask(c.formatAmount(c.dailyBudget));
    return [
      'Quick Budget • $date',
      '${c.moodEmoji} Status: ${c.paceLabel}',
      'Left today: $remaining',
      'Spent: $spent / Budget: $budget',
      'Streak: ${c.streak}-day streak • ${c.xp} XP',
      c.endOfDayVerdict,
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final c = widget.controller;
    final isSavage = c.sarcasmLevel == 'Savage';
    final isDark = theme.brightness == Brightness.dark;
    final accentBorder = isSavage
        ? (isDark ? const Color(0xFFFF8A65) : const Color(0xFFD84315))
        : colors.primary;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: accentBorder, width: isSavage ? 2 : 1.2),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      title: Row(
        children: [
          Expanded(
            child: Text(
              'Daily Summary Card',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: _blurred ? 'Show amounts' : 'Blur amounts',
            onPressed: () => setState(() => _blurred = !_blurred),
            icon: Icon(
              _blurred ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c.isOverBudget
                    ? [
                        colors.errorContainer,
                        colors.errorContainer.withAlpha(170),
                      ]
                    : [
                        colors.primaryContainer,
                        colors.secondaryContainer.withAlpha(190),
                      ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Text(
                  _dateFormat.format(DateTime.now()),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.isOverBudget
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(c.moodEmoji, style: const TextStyle(fontSize: 42)),
                const SizedBox(height: 6),
                Text(
                  _mask(c.formatAmount(c.remainingToday)),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: c.isOverBudget
                        ? colors.error
                        : colors.onPrimaryContainer,
                  ),
                ),
                Text(
                  c.isOverBudget ? 'Over budget today' : 'Left today • ${c.paceLabel}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.isOverBudget
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _statBox(
                        theme,
                        'Spent',
                        _mask(c.formatAmount(c.spentToday)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statBox(
                        theme,
                        'Budget',
                        _mask(c.formatAmount(c.dailyBudget)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  c.endOfDayVerdict,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.isOverBudget
                        ? colors.onErrorContainer
                        : colors.onPrimaryContainer,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '🔥 ${c.streak}-day streak • ${c.xp} XP • ${c.currentTier.name}',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: _buildShareText()));
            if (mounted) {
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('📋 Summary card copied to clipboard'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy Text'),
        ),
      ],
    );
  }

  Widget _statBox(ThemeData theme, String label, String value) {
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface.withAlpha(185),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
