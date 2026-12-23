import 'dart:async';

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
  static const _privacyChannel = MethodChannel('com.example.quick_budget/privacy');
  static const _fallbackSeed = Color(0xFF0B6E4F);

  final BudgetController _controller = BudgetController();
  late ThemeMode _themeMode = _controller.themeMode;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleThemeModeChange);
    _initController();
  }

  Future<void> _initController() async {
    await _controller.init();
    if (_controller.blurBalances) {
      await _syncSecureFlag(true);
    }
  }

  Future<void> _syncSecureFlag(bool enabled) async {
    try {
      await _privacyChannel.invokeMethod<void>(
        'setSecureFlag',
        {'enabled': enabled},
      );
    } catch (_) {
      // Safe no-op on non-Android platforms or during tests.
    }
  }

  void _handleThemeModeChange() {
    if (!mounted) return;
    if (_controller.themeMode != _themeMode) {
      setState(() => _themeMode = _controller.themeMode);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleThemeModeChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          themeMode: _themeMode,
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeOutCubic,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
          ),
          home: _MainShell(
            controller: _controller,
            onSyncSecureFlag: _syncSecureFlag,
          ),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({
    required this.controller,
    required this.onSyncSecureFlag,
  });

  final BudgetController controller;
  final Future<void> Function(bool enabled) onSyncSecureFlag;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _selectedIndex = 0;
  bool _sawOnboarding = false;
  bool _pendingGuide = false;
  Uri? _pendingWidgetUri;
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    _listenToWidgetLaunches();
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    super.dispose();
  }

  void _listenToWidgetLaunches() {
    try {
      HomeWidget.initiallyLaunchedFromHomeWidget()
          .then(_handleWidgetUri)
          .catchError((_) {});
      _widgetClickSub = HomeWidget.widgetClicked.listen(
        _handleWidgetUri,
        onError: (_) {},
      );
    } catch (_) {
      // Safe no-op on non-Android platforms or during tests.
    }
  }

  bool _isQuickAddUri(Uri uri) => uri.scheme == 'quickbudget' && uri.host == 'add';

  void _handleWidgetUri(Uri? uri) {
    if (uri == null || !mounted || !_isQuickAddUri(uri)) return;
    if (!widget.controller.initialized) {
      _pendingWidgetUri = uri;
      return;
    }
    if (!widget.controller.onboarded) return;
    _openAddSheetPostFrame();
  }

  void _openAddSheetPostFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.controller.onboarded) return;
      showAddExpenseSheet(
        context: context,
        controller: widget.controller,
      );
    });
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

  Future<void> _toggleBlurBalances() async {
    final next = !widget.controller.blurBalances;
    await widget.controller.setBlurBalances(next);
    await widget.onSyncSecureFlag(next);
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

  String _themeTooltip(ThemeMode mode) => switch (mode) {
        ThemeMode.system => 'Theme: System (tap for Light)',
        ThemeMode.light => 'Theme: Light (tap for Dark)',
        ThemeMode.dark => 'Theme: Dark (tap for System)',
      };

  IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.initialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!controller.onboarded) {
          _sawOnboarding = true;
          _selectedIndex = 0;
          return OnboardingScreen(
            controller: controller,
            onFinished: () {
              _pendingGuide = true;
            },
          );
        }

        if (_sawOnboarding) {
          _sawOnboarding = false;
          _pendingGuide = true;
        }

        if (_pendingGuide) {
          _pendingGuide = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) showQuickStartGuide(context);
          });
        }

        if (_pendingWidgetUri != null) {
          final uri = _pendingWidgetUri!;
          _pendingWidgetUri = null;
          if (_isQuickAddUri(uri)) {
            _openAddSheetPostFrame();
          }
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
            title: Text(
              titles[_selectedIndex],
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                tooltip: controller.blurBalances
                    ? 'Show balances'
                    : 'Blur balances & hide app preview',
                onPressed: _toggleBlurBalances,
                icon: Icon(
                  controller.blurBalances
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                ),
              ),
              IconButton(
                tooltip: _themeTooltip(controller.themeMode),
                onPressed: _cycleThemeMode,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return RotationTransition(
                      turns: Tween<double>(begin: 0.75, end: 1.0)
                          .animate(animation),
                      child: ScaleTransition(scale: animation, child: child),
                    );
                  },
                  child: Icon(
                    _themeIcon(controller.themeMode),
                    key: ValueKey(controller.themeMode),
                  ),
                ),
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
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
      },
    );
  }
}
