import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/csv_intake.dart';
import '../theme.dart';
import 'calendar_screen.dart';
import 'routine_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'today_screen.dart';
import 'tour_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _index = 0;
  int _direction = 1;
  late final AnimationController _tabTransition;

  static const _screens = <Widget>[
    TodayScreen(),
    RoutineScreen(),
    CalendarScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  static const _items = <_NavItem>[
    _NavItem(Icons.wb_sunny_rounded, 'Today'),
    _NavItem(Icons.event_note_rounded, 'Routine'),
    _NavItem(Icons.calendar_month_rounded, 'Calendar'),
    _NavItem(Icons.leaderboard_rounded, 'Stats'),
    _NavItem(Icons.settings_rounded, 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabTransition = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      value: 1,
    );
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _importIncomingCsv());
    CsvIntake.onReceived(_importIncomingCsv);
  }

  /// A CSV opened from the file manager or shared into BunkSafe is merged
  /// into the attendance records as soon as the file arrives.
  Future<void> _importIncomingCsv() async {
    final path = await CsvIntake.takeIncoming();
    if (path == null || !mounted) return;
    try {
      final text = File(path).readAsStringSync();
      if (!mounted) return;
      final (applied, skipped) =
          await context.read<AppState>().importAttendanceCsv(text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skipped == 0
                ? 'Imported $applied mark${applied == 1 ? "" : "s"} from CSV.'
                : 'Imported $applied · skipped $skipped row${skipped == 1 ? "" : "s"}.',
          ),
        ),
      );
    } catch (_) {
      // Unreadable file: ignore quietly; Settings → Import still works.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // A new day may have started while the app was in the background.
      context.read<AppState>().refreshReminder();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabTransition.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _direction = i > _index ? 1 : -1;
      _index = i;
    });
    if (!AppMotion.reduced(context)) {
      _tabTransition.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tourSeen = context.watch<AppState>().tourSeen;
    if (!tourSeen) {
      return AppTour(
        onFinish: () => context.read<AppState>().completeTour(),
      );
    }

    final fade = CurvedAnimation(
      parent: _tabTransition,
      curve: Curves.easeOutCubic,
    );
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: AnimatedBuilder(
        animation: fade,
        // The IndexedStack is the child so its element tree (and every
        // screen's state) survives the transition.
        child: IndexedStack(index: _index, children: _screens),
        builder: (context, child) {
          final t = fade.value;
          // Slide only: an Opacity here would force a full-screen offscreen
          // layer on every frame of the tab change.
          return Transform.translate(
            offset: Offset((1 - t) * 28 * _direction, 0),
            child: child,
          );
        },
      ),
      bottomNavigationBar: _FloatingTabBar(
        index: _index,
        items: _items,
        onChanged: _select,
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

/// Floating 5-tab sticker pill. Active tab is a lime pill with ink content.
class _FloatingTabBar extends StatelessWidget {
  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onChanged;

  const _FloatingTabBar({
    required this.index,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context, AppMotion.med);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              height: 60,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.glassSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.outline, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.outline,
                    offset: Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                children: List.generate(items.length, (i) {
                  final active = i == index;
                  final it = items[i];
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: active,
                      label: '${it.label} tab',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => onChanged(i),
                        splashFactory: NoSplash.splashFactory,
                        overlayColor:
                            const WidgetStatePropertyAll(Colors.transparent),
                        hoverColor: Colors.transparent,
                        focusColor: Colors.transparent,
                        child: AnimatedContainer(
                          duration: motion,
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color:
                                active ? AppColors.lime : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: active ? 1.15 : 1,
                                duration: motion,
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  it.icon,
                                  size: 18,
                                  color: active
                                      ? AppColors.ink
                                      : AppColors.secondary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                it.label,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: AppText.tab.copyWith(
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: active
                                      ? AppColors.ink
                                      : AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
