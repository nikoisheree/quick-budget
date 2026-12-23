import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/budget_controller.dart';
import 'onboarding_screen.dart';
import 'widget_preview_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onEditBudget,
  });

  final BudgetController controller;
  final VoidCallback onEditBudget;

  void _cycleList(
    BuildContext context, {
    required String current,
    required List<String> options,
    required Future<void> Function(String) onChanged,
  }) {
    final next = options[(options.indexOf(current) + 1) % options.length];
    onChanged(next);
  }

  Future<void> _editFixedBills(BuildContext context) async {
    final tc = TextEditingController(
      text: controller.upcomingFixedBills == 0
          ? ''
          : controller.upcomingFixedBills.toStringAsFixed(
              controller.upcomingFixedBills.truncateToDouble() ==
                      controller.upcomingFixedBills
                  ? 0
                  : 2,
            ),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upcoming Fixed Bills'),
        content: TextField(
          controller: tc,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: InputDecoration(
            prefixText: '${controller.currency} ',
            hintText: '0',
            helperText: 'Subtracted from effective remaining & pace',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final raw = tc.text.trim();
              final val = raw.isEmpty ? 0.0 : double.tryParse(raw);
              if (val != null && val.isFinite && val >= 0) {
                controller.setUpcomingFixedBills(val);
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    tc.dispose();
  }

  Future<void> _exportEncryptedBackup(BuildContext context) async {
    final passCtrl = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Encrypt Backup'),
        content: TextField(
          controller: passCtrl,
          autofocus: true,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Passphrase',
            helperText: 'Used locally to encrypt your JSON backup',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(passCtrl.text),
            child: const Text('Encrypt & Copy'),
          ),
        ],
      ),
    );
    passCtrl.dispose();
    if (pass == null || pass.trim().isEmpty || !context.mounted) return;
    final envelope = controller.exportEncryptedBackup(pass);
    await Clipboard.setData(ClipboardData(text: envelope));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('🔒 Encrypted backup copied to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _importEncryptedBackup(BuildContext context) async {
    final dataCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Encrypted Backup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dataCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Backup Payload',
                  hintText: 'Paste encrypted backup text',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Passphrase'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    final payload = dataCtrl.text.trim();
    final pass = passCtrl.text;
    dataCtrl.dispose();
    passCtrl.dispose();
    if (ok != true || payload.isEmpty || pass.trim().isEmpty || !context.mounted) {
      return;
    }
    final success = await controller.importEncryptedBackup(payload, pass);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? '✅ Backup restored!'
                : '❌ Wrong passphrase or invalid backup payload',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _editName(BuildContext context) async {
    final tc = TextEditingController(text: controller.profileName);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: tc,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Your Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final val = tc.text.trim();
              if (val.isNotEmpty) {
                controller.setProfile(name: val);
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    tc.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget sectionTitle(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
          child: Text(
            text,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
        );

    Widget tile({
      required IconData icon,
      required Color color,
      required String title,
      required String subtitle,
      Widget? trailing,
      VoidCallback? onTap,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withAlpha(38),
                child: Icon(icon, color: color, size: 22),
              ),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(subtitle),
              trailing: trailing,
              onTap: onTap,
            ),
          ),
        );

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
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label:
                      'Profile avatar ${controller.profileAvatar}. Tap to change.',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final list = BudgetController.avatars;
                      final idx = list.indexOf(controller.profileAvatar);
                      controller.setProfile(
                        avatar: list[(idx + 1) % list.length],
                      );
                    },
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: colors.surface.withAlpha(180),
                      child: Text(
                        controller.profileAvatar,
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.profileName.isEmpty
                            ? 'Guest'
                            : controller.profileName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        'Daily budget: ${controller.formatAmount(controller.dailyBudget)} • On-device',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onPrimaryContainer.withAlpha(200),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _editName(context),
                  child: const Text('Edit'),
                ),
              ],
            ),
          ),
        ),
        if (!controller.backupReminderDismissed)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Card(
              elevation: 0,
              color: colors.secondaryContainer.withAlpha(160),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.backup_rounded,
                      color: colors.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pre-update tip: copy an encrypted backup before reinstalling or updating.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _exportEncryptedBackup(context),
                      child: const Text('Backup'),
                    ),
                    IconButton(
                      tooltip: 'Dismiss reminder',
                      onPressed: controller.dismissBackupReminder,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        sectionTitle('Budget & Currency'),
        tile(
          icon: Icons.payments_rounded,
          color: const Color(0xFF0B6E4F),
          title: 'Daily Budget Limit',
          subtitle: 'Tap to change your daily target',
          trailing: Text(
            controller.blurBalances
                ? '••••'
                : controller.formatAmount(controller.dailyBudget),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          onTap: onEditBudget,
        ),
        tile(
          icon: Icons.receipt_rounded,
          color: const Color(0xFF5E35B1),
          title: 'Upcoming Fixed Bills',
          subtitle: 'Reserve bills when computing pace',
          trailing: Text(
            controller.blurBalances
                ? '••••'
                : controller.formatAmount(controller.upcomingFixedBills),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          onTap: () => _editFixedBills(context),
        ),
        tile(
          icon: Icons.currency_exchange_rounded,
          color: const Color(0xFF1E88E5),
          title: 'Currency',
          subtitle: 'Display symbol for amounts',
          trailing: Chip(label: Text(controller.currency)),
          onTap: () => _cycleList(
            context,
            current: controller.currency,
            options: BudgetController.currencies,
            onChanged: controller.setCurrency,
          ),
        ),
        tile(
          icon: Icons.calendar_today_rounded,
          color: const Color(0xFF00897B),
          title: 'Weekly Reset Day',
          subtitle: 'When savings stats roll over',
          trailing: Text(
            controller.resetDay,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
          onTap: () => _cycleList(
            context,
            current: controller.resetDay,
            options: BudgetController.resetDays,
            onChanged: controller.setResetDay,
          ),
        ),
        sectionTitle('Appearance & Tone'),
        tile(
          icon: Icons.brightness_6_rounded,
          color: const Color(0xFF6750A4),
          title: 'Theme Mode',
          subtitle: 'Current: ${controller.themeMode.name}',
          trailing: Chip(label: Text(controller.themeMode.name.toUpperCase())),
          onTap: () {
            final next = switch (controller.themeMode) {
              ThemeMode.system => ThemeMode.light,
              ThemeMode.light => ThemeMode.dark,
              ThemeMode.dark => ThemeMode.system,
            };
            controller.setThemeMode(next);
          },
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            elevation: 0,
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFEF6C00).withAlpha(38),
                        child: const Icon(
                          Icons.sentiment_very_satisfied_rounded,
                          color: Color(0xFFEF6C00),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sarcasm Level',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Tone for mood tips & daily verdicts',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: BudgetController.sarcasmLevels
                          .map((level) => ButtonSegment<String>(
                                value: level,
                                label: Text(level),
                              ))
                          .toList(),
                      selected: {
                        BudgetController.sarcasmLevels
                                .contains(controller.sarcasmLevel)
                            ? controller.sarcasmLevel
                            : BudgetController.sarcasmLevels.first,
                      },
                      onSelectionChanged: (selection) {
                        controller.setSarcasmLevel(selection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        tile(
          icon: Icons.visibility_off_rounded,
          color: const Color(0xFF00897B),
          title: 'Blur Balances',
          subtitle: 'Mask amounts & hide app-switcher preview',
          trailing: Switch(
            value: controller.blurBalances,
            onChanged: controller.setBlurBalances,
          ),
        ),
        tile(
          icon: Icons.lock_outline_rounded,
          color: const Color(0xFF1E88E5),
          title: 'Confirm Before Editing History',
          subtitle: 'Prompt before opening past or today entries',
          trailing: Switch(
            value: controller.lockHistoryEdit,
            onChanged: controller.setLockHistoryEdit,
          ),
        ),
        sectionTitle('Notifications'),
        tile(
          icon: Icons.alarm_rounded,
          color: const Color(0xFFEF6C00),
          title: 'Daily Reminder',
          subtitle: 'Nudge if nothing is logged',
          trailing: Switch(
            value: controller.remindersEnabled,
            onChanged: controller.setRemindersEnabled,
          ),
        ),
        tile(
          icon: Icons.schedule_rounded,
          color: const Color(0xFF8E24AA),
          title: 'End-of-Day Reset',
          subtitle: 'Rewards unlock automatically at 00:00',
          trailing: Text(
            '00:00',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
        ),
        sectionTitle('Add-Ons & Features'),
        tile(
          icon: Icons.widgets_rounded,
          color: const Color(0xFF0B6E4F),
          title: 'Home Screen Widget',
          subtitle: 'Preview & resize 2×2 or 4×2 Pixel widget',
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WidgetPreviewScreen(controller: controller),
              ),
            );
          },
        ),
        tile(
          icon: Icons.menu_book_rounded,
          color: const Color(0xFF1E88E5),
          title: 'Quick Start Guide',
          subtitle: 'Replay the 4-step app guideline anytime',
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showQuickStartGuide(context),
        ),
        tile(
          icon: Icons.lightbulb_outline_rounded,
          color: const Color(0xFF00897B),
          title: 'Savings Advisory',
          subtitle: 'Daily tip to transfer leftover budget',
          trailing: Switch(
            value: controller.advisoryEnabled,
            onChanged: controller.setAdvisoryEnabled,
          ),
        ),
        tile(
          icon: Icons.emoji_events_rounded,
          color: const Color(0xFFE91E63),
          title: 'Achievement Popups',
          subtitle: 'End-of-day reward card & XP',
          trailing: Switch(
            value: controller.rewardsEnabled,
            onChanged: controller.setRewardsEnabled,
          ),
        ),
        sectionTitle('Privacy & Data'),
        tile(
          icon: Icons.shield_outlined,
          color: const Color(0xFF0B6E4F),
          title: 'On-Device Storage',
          subtitle: 'No ads, no cloud, data stays on Pixel',
          trailing: Text(
            'Active',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
        ),
        tile(
          icon: Icons.enhanced_encryption_rounded,
          color: const Color(0xFF6750A4),
          title: 'Encrypted Backup (Export)',
          subtitle: 'Encrypt local JSON with a passphrase',
          onTap: () => _exportEncryptedBackup(context),
        ),
        tile(
          icon: Icons.restore_rounded,
          color: const Color(0xFF1E88E5),
          title: 'Encrypted Backup (Import)',
          subtitle: 'Restore from a passphrase-locked payload',
          onTap: () => _importEncryptedBackup(context),
        ),
        tile(
          icon: Icons.table_chart_rounded,
          color: const Color(0xFF00897B),
          title: 'Export CSV (Copy)',
          subtitle: 'Copy spreadsheet-ready expense history',
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: controller.exportCsv()));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('📊 CSV copied to clipboard'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        ),
        tile(
          icon: Icons.science_rounded,
          color: const Color(0xFFEF6C00),
          title: 'Load Sample Week',
          subtitle: 'Load 7-day sandbox data to preview features',
          onTap: () async {
            await controller.loadSampleWeek();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('🧪 Sample 7-day week loaded!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        ),
        tile(
          icon: Icons.download_rounded,
          color: const Color(0xFF8E24AA),
          title: 'Copy Backup (JSON)',
          subtitle: 'Copy your saved data to clipboard',
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: controller.exportJson()));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('📋 Backup JSON copied to clipboard'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        tile(
          icon: Icons.cleaning_services_rounded,
          color: colors.error,
          title: "Clear Today's Expenses",
          subtitle: 'Start today fresh at ${controller.formatAmount(controller.dailyBudget)}',
          onTap: () async {
            if (controller.todayExpenses.isEmpty) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Nothing to clear today!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              return;
            }
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text("Clear Today's Expenses?"),
                content: const Text(
                  "This removes all expenses logged today so you can start fresh.",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            );
            if (ok != true) return;
            await controller.clearTodayExpenses();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('🧹 Today cleared!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        ),
        tile(
          icon: Icons.restart_alt_rounded,
          color: colors.error,
          title: 'Reset All Data',
          subtitle: 'Return to fresh first-download state',
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Reset All Data?'),
                content: const Text(
                  'This clears your profile, expenses, streak, and badges back to zero.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await controller.resetAllData();
            }
          },
        ),
        const SizedBox(height: 12),
        Text(
          'Quick Budget v1.0.0 • Created by Niko',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
        ),
      ),
    );
  }
}
