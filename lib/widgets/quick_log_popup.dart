import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../state/budget_controller.dart';

Future<void> showQuickLogPopup({
  required BuildContext context,
  required BudgetController controller,
  required QuickLogShortcut shortcut,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _QuickLogPopup(
      controller: controller,
      shortcut: shortcut,
    ),
  );
}

class _QuickLogPopup extends StatefulWidget {
  const _QuickLogPopup({
    required this.controller,
    required this.shortcut,
  });

  final BudgetController controller;
  final QuickLogShortcut shortcut;

  @override
  State<_QuickLogPopup> createState() => _QuickLogPopupState();
}

class _QuickLogPopupState extends State<_QuickLogPopup> {
  static const _methods = ['Cash', 'eWallet', 'Card', 'QR'];
  late final TextEditingController _amountController;
  late String _paymentMethod;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final initial = widget.shortcut.amount;
    _amountController = TextEditingController(
      text: initial.truncateToDouble() == initial
          ? initial.toStringAsFixed(0)
          : initial.toStringAsFixed(2),
    );
    final last = widget.controller.lastPaymentMethod;
    _paymentMethod = _methods.contains(last) ? last : 'Cash';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _adjust(double delta) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final next = (current + delta).clamp(0.0, 1000000.0);
    setState(() {
      _amountController.text = next.truncateToDouble() == next
          ? next.toStringAsFixed(0)
          : next.toStringAsFixed(2);
      _amountError = null;
    });
  }

  Future<void> _log() async {
    final parsed = double.tryParse(_amountController.text.trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(() => _amountError = 'Enter a price above 0');
      return;
    }
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    final controller = widget.controller;
    final shortcut = widget.shortcut;
    final beforeIds = controller.todayExpenses.map((e) => e.id).toSet();

    await controller.addExpense(
      category: shortcut.category,
      amount: parsed,
      note: shortcut.label,
      paymentMethod: _paymentMethod,
    );

    final added = controller.todayExpenses
        .where((e) => !beforeIds.contains(e.id))
        .toList();
    final addedId = added.isNotEmpty ? added.first.id : null;

    if (mounted) {
      Navigator.of(context).pop();
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(
            'Logged ${controller.blurBalances ? '••••' : controller.formatAmount(parsed)} ${shortcut.label}',
          ),
          behavior: SnackBarBehavior.floating,
          action: addedId == null
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  onPressed: () => controller.deleteExpense(addedId),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final quickPresets = widget.controller.contextualQuickAmounts;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: widget.shortcut.category.color.withAlpha(40),
                  child: Icon(
                    widget.shortcut.category.icon,
                    color: widget.shortcut.category.color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.shortcut.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Enter price • ${widget.shortcut.category.label}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Decrease by 5',
                  onPressed: () => _adjust(-5),
                  icon: const Text('-5', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Enter price',
                      prefixText: '${widget.controller.currency} ',
                      errorText: _amountError,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onChanged: (_) {
                      if (_amountError != null) {
                        setState(() => _amountError = null);
                      }
                    },
                    onSubmitted: (_) => _log(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Increase by 5',
                  onPressed: () => _adjust(5),
                  icon: const Text('+5', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ActionChip(
                  label: const Text('-1'),
                  onPressed: () => _adjust(-1),
                ),
                ActionChip(
                  label: const Text('+1'),
                  onPressed: () => _adjust(1),
                ),
                ActionChip(
                  label: const Text('+10'),
                  onPressed: () => _adjust(10),
                ),
              ],
            ),
            if (quickPresets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Smart presets for now',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: quickPresets.map((value) {
                  return ActionChip(
                    label: Text(
                      '${widget.controller.currency}${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2)}',
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _amountController.text =
                            value.truncateToDouble() == value
                                ? value.toStringAsFixed(0)
                                : value.toStringAsFixed(2);
                        _amountError = null;
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Payment?',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _methods.map((method) {
                return ChoiceChip(
                  label: Text(method),
                  selected: _paymentMethod == method,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _paymentMethod = method);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _log,
              icon: const Icon(Icons.bolt_rounded),
              label: const Text('Log'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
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
