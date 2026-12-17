import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/sticker.dart';
import 'today_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool _selecting = false;
  final Set<String> _selected = <String>{};

  String _dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  bool _isSelected(DateTime d) => _selected.contains(_dayKey(d));

  void _toggleSelection(DateTime d, {bool enter = false}) {
    setState(() {
      if (enter) _selecting = true;
      final key = _dayKey(d);
      if (!_selected.add(key)) _selected.remove(key);
    });
  }

  void _toggleSelecting() {
    setState(() {
      _selecting = !_selecting;
      _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final monthStats = _monthStats(state, _month);

    return StickerScaffold(
      topAction: StickerIconButton(
        icon: _selecting
            ? Icons.close_rounded
            : Icons.library_add_check_rounded,
        tone: _selecting ? StickerTone.cream : StickerTone.lime,
        tooltip: _selecting ? 'Cancel selection' : 'Select dates to mark',
        onTap: _toggleSelecting,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CALENDAR', style: AppText.screenTitle),
                    const SizedBox(height: 2),
                    Text(
                      'Month at a glance',
                      style: AppText.body(12.5,
                          color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              StickerPill(
                label: '${monthStats.held} HELD',
                tone: StickerTone.yellow,
                icon: Icons.event_available_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MonthHeader(
            month: _month,
            onPrev: () => setState(() {
              _month = DateTime(_month.year, _month.month - 1);
            }),
            onNext: () => setState(() {
              _month = DateTime(_month.year, _month.month + 1);
            }),
          ),
          const SizedBox(height: 8),
          _MonthGrid(
            month: _month,
            state: state,
            selecting: _selecting,
            isSelected: _isSelected,
            onPick: (d) =>
                _selecting ? _toggleSelection(d) : _openDay(d),
            onLongPress: (d) => _toggleSelection(d, enter: true),
          ),
          if (_selecting) ...[
            const SizedBox(height: 10),
            _SelectionBar(
              count: _selected.length,
              onClear: () => setState(_selected.clear),
              onMark: () => _markSelected(context, state),
            ),
          ],
          const SizedBox(height: 14),
          _MonthProgress(
            stats: monthStats,
            monthLabel: DateFormat('MMMM y').format(_month),
          ),
          const SizedBox(height: 10),
          _DayLegend(),
        ],
      ),
    );
  }

  void _openDay(DateTime d) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TodayScreen(date: d)),
    );
  }

  Future<void> _markSelected(BuildContext context, AppState state) async {
    if (_selected.isEmpty) return;
    final dates = _selected.map((s) => DateTime.parse(s)).toList()..sort();
    final subtitle = dates.length == 1
        ? DateFormat('d MMM y').format(dates.first)
        : '${dates.length} selected days';
    final status = await showModalBottomSheet<AttendanceStatus>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _BulkStatusSheet(subtitle: subtitle),
    );
    if (status == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final (days, marks) = await state.bulkSetForDates(dates, status);
    if (!mounted) return;
    setState(() {
      _selecting = false;
      _selected.clear();
    });
    messenger.clearSnackBars();
    if (marks == 0) {
      messenger.showSnackBar(
        const SnackBar(
          duration: Duration(milliseconds: 1600),
          content: Text(
              'No routine classes on the selected dates (or they were holidays).'),
        ),
      );
    } else {
      final label = status == AttendanceStatus.none
          ? 'Cleared $marks mark${marks == 1 ? "" : "s"} across $days day${days == 1 ? "" : "s"}'
          : 'Marked $marks class${marks == 1 ? "" : "es"} as ${status.label} across $days day${days == 1 ? "" : "s"}';
      messenger.showSnackBar(SnackBar(content: Text(label)));
    }
  }

  _MonthStats _monthStats(AppState state, DateTime month) {
    final prefix = DateFormat('yyyy-MM').format(month);
    int p = 0, a = 0, o = 0;
    for (final e in state.records.entries) {
      final parts = e.key.split('|');
      if (parts.isEmpty) continue;
      if (!parts.first.startsWith(prefix)) continue;
      switch (e.value) {
        case AttendanceStatus.present:
          p++;
          break;
        case AttendanceStatus.absent:
          a++;
          break;
        case AttendanceStatus.off:
          o++;
          break;
        case AttendanceStatus.none:
          break;
      }
    }
    return _MonthStats(present: p, absent: a, off: o);
  }
}

class _MonthStats {
  final int present;
  final int absent;
  final int off;
  const _MonthStats({
    required this.present,
    required this.absent,
    required this.off,
  });

  int get held => present + absent;
}

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const _MonthHeader(
      {required this.month, required this.onPrev, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StickerIconButton(
          icon: Icons.chevron_left_rounded,
          tone: StickerTone.cream,
          tooltip: 'Previous month',
          onTap: onPrev,
        ),
        Expanded(
          child: Center(
            child: Column(
              children: [
                Text(
                  DateFormat('MMMM').format(month).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(28),
                ),
                Text(
                  DateFormat('y').format(month),
                  style: AppText.body(12.5, color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ),
        StickerIconButton(
          icon: Icons.chevron_right_rounded,
          tone: StickerTone.cream,
          tooltip: 'Next month',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _DayLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        StickerPill(label: 'PRESENT', tone: StickerTone.lime),
        StickerPill(label: 'ABSENT', tone: StickerTone.orange),
        StickerPill(label: 'OFF', tone: StickerTone.yellow),
        StickerPill(
          label: 'HOLIDAY',
          tone: StickerTone.cream,
          icon: Icons.beach_access_rounded,
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final AppState state;
  final void Function(DateTime) onPick;
  final void Function(DateTime) onLongPress;
  final bool selecting;
  final bool Function(DateTime) isSelected;

  const _MonthGrid({
    required this.month,
    required this.state,
    required this.onPick,
    required this.onLongPress,
    required this.selecting,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday - 1;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final totalCells = ((leading + daysInMonth) / 7).ceil() * 7;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: const [
              _Wd('Mon'),
              _Wd('Tue'),
              _Wd('Wed'),
              _Wd('Thu'),
              _Wd('Fri'),
              _Wd('Sat', weekend: true),
              _Wd('Sun', weekend: true),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (_, i) {
              final dayNum = i - leading + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }
              final d = DateTime(month.year, month.month, dayNum);
              final isToday = DateUtils.isSameDay(d, DateTime.now());
              final marks = _marksFor(d);
              final isHoliday = state.isHolidayDate(d);
              return _DayCell(
                day: dayNum,
                weekday: d.weekday,
                isToday: isToday,
                isHoliday: isHoliday,
                marks: marks,
                selecting: selecting,
                selected: isSelected(d),
                onTap: () => onPick(d),
                onLongPress: () => onLongPress(d),
              );
            },
          ),
        ],
      ),
    );
  }

  List<AttendanceStatus> _marksFor(DateTime d) {
    final key = DateFormat('yyyy-MM-dd').format(d);
    final out = <AttendanceStatus>[];
    for (final e in state.records.entries) {
      if (e.key.startsWith('$key|')) {
        out.add(e.value);
      }
    }
    return out;
  }
}

class _Wd extends StatelessWidget {
  final String d;
  final bool weekend;
  const _Wd(this.d, {this.weekend = false});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          d.toUpperCase(),
          style: AppText.body(
            11,
            weight: FontWeight.w800,
            letterSpacing: .8,
            color: weekend ? AppColors.yellow : AppColors.secondary,
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final int weekday;
  final bool isToday;
  final bool isHoliday;
  final bool selecting;
  final bool selected;
  final List<AttendanceStatus> marks;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _DayCell({
    required this.day,
    required this.weekday,
    required this.isToday,
    required this.isHoliday,
    required this.marks,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isWeekend = weekday >= 6;
    const holidayColor = Color(0xFFFAD524);

    final dots = <Color>[];
    for (final s in marks.toSet()) {
      switch (s) {
        case AttendanceStatus.present:
          dots.add(AppColors.lime);
          break;
        case AttendanceStatus.absent:
          dots.add(AppColors.orange);
          break;
        case AttendanceStatus.off:
          dots.add(AppColors.yellow);
          break;
        case AttendanceStatus.none:
          break;
      }
    }

    Color textColor = AppColors.cream;
    Color cellColor = AppColors.ink;
    Color? borderColor;
    if (selected) {
      cellColor = AppColors.yellow;
      textColor = AppColors.ink;
      borderColor = AppColors.outline;
    } else if (isToday) {
      cellColor = AppColors.lime;
      textColor = AppColors.ink;
    } else if (isHoliday) {
      cellColor = holidayColor.withValues(alpha: .16);
      borderColor = holidayColor;
    } else if (isWeekend) {
      textColor = AppColors.secondary;
    }

    return Semantics(
      button: true,
      selected: selected,
      label: selecting
          ? 'Day $day, ${selected ? "selected" : "tap to select"}'
          : 'Day $day',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        onLongPress: onLongPress,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(
          AppColors.lime.withValues(alpha: .12),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: cellColor,
            borderRadius: BorderRadius.circular(10),
            border: borderColor != null
                ? Border.all(color: borderColor, width: 1.5)
                : null,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: _cellContent(
                  textColor: textColor,
                  dots: dots,
                  dotColor: isToday || selected ? AppColors.ink : null,
                ),
              ),
              if (selected)
                const Positioned(
                  top: 3,
                  right: 3,
                  child: Icon(
                    Icons.check_rounded,
                    size: 9,
                    color: AppColors.ink,
                  ),
                )
              else if (isHoliday && !isToday)
                const Positioned(
                  top: 3,
                  right: 3,
                  child: Icon(
                    Icons.beach_access_rounded,
                    size: 8,
                    color: holidayColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cellContent({
    required Color textColor,
    required List<Color> dots,
    Color? dotColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Text(
            '$day',
            style: AppText.body(
              14,
              weight: isToday ? FontWeight.w800 : FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 6,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: dots
                  .take(3)
                  .map(
                    (c) => Container(
                      width: 4.5,
                      height: 4.5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.3),
                      decoration: BoxDecoration(
                        color: dotColor ?? c,
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _MonthProgress extends StatelessWidget {
  final _MonthStats stats;
  final String monthLabel;
  const _MonthProgress({required this.stats, required this.monthLabel});

  @override
  Widget build(BuildContext context) {
    final pct = stats.held == 0
        ? 0.0
        : (stats.present / stats.held) * 100.0;

    return StickerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monthLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(20),
                ),
              ),
              StickerPill(
                label: stats.held == 0 ? '--' : '${pct.toStringAsFixed(0)}%',
                tone: StickerTone.lime,
                icon: Icons.insights_rounded,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                stats.held == 0 ? '--' : '${pct.toStringAsFixed(0)}%',
                style: AppText.stat.copyWith(color: AppColors.lime),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'ATTENDANCE',
                  style: AppText.body(
                    11,
                    weight: FontWeight.w700,
                    letterSpacing: .6,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Present',
                  value: stats.present,
                  color: AppColors.lime,
                  icon: Icons.check_circle_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Absent',
                  value: stats.absent,
                  color: AppColors.orange,
                  icon: Icons.cancel_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Off',
                  value: stats.off,
                  color: AppColors.yellow,
                  icon: Icons.beach_access_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Held',
                  value: stats.held,
                  color: AppColors.cream,
                  icon: Icons.event_available_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color == AppColors.orange ? AppColors.cream : AppColors.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .5), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: fg, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: AppText.body(17, weight: FontWeight.w800),
                ),
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    11,
                    weight: FontWeight.w700,
                    letterSpacing: .3,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  final int count;
  final VoidCallback onClear;
  final VoidCallback onMark;

  const _SelectionBar({
    required this.count,
    required this.onClear,
    required this.onMark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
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
        children: [
          StickerPill(
            label: '$count DAY${count == 1 ? "" : "S"}',
            tone: StickerTone.yellow,
            icon: Icons.event_available_rounded,
          ),
          const Spacer(),
          StickerButton(
            label: 'CLEAR',
            small: true,
            tone: StickerTone.cream,
            onTap: count == 0 ? null : onClear,
          ),
          const SizedBox(width: 4),
          StickerButton(
            label: 'MARK',
            small: true,
            tone: StickerTone.lime,
            onTap: count == 0 ? null : onMark,
          ),
        ],
      ),
    );
  }
}

class _BulkStatusSheet extends StatelessWidget {
  final String subtitle;
  const _BulkStatusSheet({required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return StickerSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          SheetHeader(
            title: 'Mark selected',
            subtitle: subtitle,
            icon: Icons.library_add_check_rounded,
          ),
          const SizedBox(height: 12),
          Text(
            'Applies to every routine class on the selected dates. Holiday days are skipped.',
            style: AppText.body(11, color: AppColors.secondary),
          ),
          const SizedBox(height: 10),
          StickerActionTile(
            icon: Icons.check_rounded,
            label: 'Mark all Present',
            accent: AppColors.lime,
            onTap: () => Navigator.pop(context, AttendanceStatus.present),
          ),
          StickerActionTile(
            icon: Icons.close_rounded,
            label: 'Mark all Absent',
            accent: AppColors.orange,
            onTap: () => Navigator.pop(context, AttendanceStatus.absent),
          ),
          StickerActionTile(
            icon: Icons.beach_access_rounded,
            label: 'Mark all Off',
            accent: AppColors.yellow,
            onTap: () => Navigator.pop(context, AttendanceStatus.off),
          ),
          StickerActionTile(
            icon: Icons.refresh_rounded,
            label: 'Clear marks',
            accent: AppColors.cream,
            onTap: () => Navigator.pop(context, AttendanceStatus.none),
          ),
        ],
      ),
    );
  }
}
