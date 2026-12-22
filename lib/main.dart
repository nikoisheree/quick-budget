import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'screens/awards_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'state/budget_controller.dart';
import 'widgets/add_expense_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuickBudgetApp());
}

class QuickBudgetApp extends StatefulWidget {
  const QuickBudgetApp({super.key});

  @override
  State<QuickBudgetApp> createState() => _QuickBudgetAppState();
}

class _QuickBudgetAppState extends State<QuickBudgetApp> {
  final BudgetController _controller = BudgetController();
  static const _fallbackSeed = Color(0xFF0B6E4F);

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return DynamicColorBuilder(
          builder: (lightDynamic, darkDynamic) {
            final lightScheme = lightDynamic ??
                ColorScheme.fromSeed(
                  seedColor: _fallbackSeed,
                  brightness: Brightness.light,
                );
            final darkScheme = darkDynamic ??
                ColorScheme.fromSeed(
                  seedColor: _fallbackSeed,
                  brightness: Brightness.dark,
                );

            return MaterialApp(
              title: 'Quick Budget',
              debugShowCheckedModeBanner: false,
              themeMode: _controller.themeMode,
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: lightScheme,
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                colorScheme: darkScheme,
              ),
              home: _MainShell(controller: _controller),
            );
          },
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({required this.controller});

  final BudgetController controller;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _listenToWidgetLaunches();
  }

  void _listenToWidgetLaunches() {
    try {
      HomeWidget.initiallyLaunchedFromHomeWidget()
          .then(_handleWidgetUri)
          .catchError((_) {});
      HomeWidget.widgetClicked.listen(
        _handleWidgetUri,
        onError: (_) {},
      );
    } catch (_) {
      // Safe no-op on non-Android platforms or during tests.
    }
  }

  void _handleWidgetUri(Uri? uri) {
    if (uri == null || !mounted || !widget.controller.onboarded) return;
    if (uri.host == 'add') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showAddExpenseSheet(
          context: context,
          controller: widget.controller,
        );
      });
    }
  }

  Future<void> _showEditBudgetDialog() async {
    final textController = TextEditingController(
      text: widget.controller.dailyBudget.toStringAsFixed(
        widget.controller.dailyBudget.truncateToDouble() ==
                widget.controller.dailyBudget
            ? 0
            : 2,
      ),
    );
    final presets = [30.0, 50.0, 80.0, 100.0];

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Daily Budget'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: textController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                prefixText: '${widget.controller.currency} ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presets.map((amount) {
                return ActionChip(
                  label: Text(
                    '${widget.controller.currency}${amount.toStringAsFixed(0)}',
                  ),
                  onPressed: () {
                    textController.text = amount.toStringAsFixed(0);
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(textController.text.trim());
              if (value != null && value > 0) {
                widget.controller.setDailyBudget(value);
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textController.dispose();
  }

  void _cycleThemeMode() {
    final current = widget.controller.themeMode;
    final next = switch (current) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    widget.controller.setThemeMode(next);
  }

  IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    if (!controller.initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!controller.onboarded) {
      return OnboardingScreen(
        controller: controller,
        onFinished: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) showQuickStartGuide(context);
          });
        },
      );
    }

    final titles = ['Quick Budget', 'History', 'Awards', 'Settings'];
    final body = switch (_selectedIndex) {
      0 => HomeScreen(
          controller: controller,
          onEditBudget: _showEditBudgetDialog,
        ),
      1 => HistoryScreen(controller: controller),
      2 => AwardsScreen(controller: controller),
      _ => SettingsScreen(
          controller: controller,
          onEditBudget: _showEditBudgetDialog,
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (_selectedIndex == 0) ...[
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.shield_outlined, size: 14),
                label: const Text('Private', style: TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                onPressed: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          '🛡️ 100% on-device • No ads • Data never leaves your phone',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                },
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Switch theme (${controller.themeMode.name})',
            onPressed: _cycleThemeMode,
            icon: Icon(_themeIcon(controller.themeMode)),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: body,
        ),
      ),
      floatingActionButton: _selectedIndex == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showAddExpenseSheet(
                context: context,
                controller: controller,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events_rounded),
            label: 'Awards',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
