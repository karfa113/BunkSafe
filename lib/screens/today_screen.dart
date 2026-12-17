import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/add_extra_class_sheet.dart';
import '../widgets/attendance_summary.dart';
import '../widgets/class_card.dart';
import '../widgets/sticker.dart';

class TodayScreen extends StatelessWidget {
  final DateTime? date;
  const TodayScreen({super.key, this.date});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final selected = date != null
        ? DateUtils.dateOnly(date!)
        : DateUtils.dateOnly(DateTime.now());
    final isToday = DateUtils.isSameDay(selected, DateTime.now());
    final holiday = state.holidayFor(selected);
    // On a holiday, classes / extras are hidden so the holiday sticker stands
    // alone. Short-circuit so nothing downstream re-introduces them.
    final classes = holiday != null
        ? const <ClassItem>[]
        : state.classesForWeekday(selected.weekday);
    final extras = holiday != null
        ? const <ExtraClass>[]
        : state.extrasForDate(selected);
    final hasAny = classes.isNotEmpty || extras.isNotEmpty;

    return StickerScaffold(
      topAction: StickerIconButton(
        icon: Icons.note_add_rounded,
        tone: StickerTone.orange,
        tooltip: isToday ? 'Add extra class' : 'Add extra class on this day',
        onTap: () => _addExtra(context, selected),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: _DayHeader(date: selected, isToday: isToday),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: AttendanceSummaryCard(
                percent: state.overallPercent(),
                present: state.overallStats().$1,
                total: state.overallStats().$2,
                threshold: state.threshold,
                safeBunk: state.safeBunkCount(),
                toReach: state.classesToReachThreshold(),
              ),
            ),
          ),
          if (holiday != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 110),
                child: Center(child: _HolidaySticker(holiday: holiday)),
              ),
            )
          else if (!hasAny)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: 100),
                child: StickerEmpty(
                  icon: Icons.celebration_rounded,
                  title: 'No classes',
                  message:
                      'Nothing scheduled for this day. Add a weekly class from Routine, or tap + to add an extra.',
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              sliver: SliverToBoxAdapter(
                child: SectionHeading(
                  'Scheduled',
                  accent: AppColors.lime,
                  icon: Icons.event_available_rounded,
                  trailing: classes.isEmpty
                      ? null
                      : StickerIconButton(
                          icon: Icons.bolt_rounded,
                          tone: StickerTone.lime,
                          tooltip: 'Bulk mark',
                          onTap: () => _bulkSheet(
                            context,
                            state,
                            selected,
                            classes,
                            extras,
                          ),
                        ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              sliver: SliverList.separated(
                itemCount: classes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final c = classes[i];
                  final subject = state.findSubject(c.subject);
                  return _swipeable(
                    context: context,
                    state: state,
                    date: selected,
                    classItem: c,
                    keyPrefix: 'sched',
                    child: ClassCard(
                      item: c,
                      status: state.statusFor(selected, c.id),
                      teacher: subject?.teacher,
                      showTime: false,
                      subjectPercent:
                          state.statsForSubject(c.subject).$2 == 0
                              ? null
                              : state.subjectPercent(c.subject),
                      subjectTarget: state.effectiveThreshold(c.subject),
                      onSet: (s) => _onSet(context, state, selected, c, s),
                    ),
                  );
                },
              ),
            ),
            if (extras.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                sliver: SliverToBoxAdapter(
                  child: SectionHeading(
                    'Extra',
                    accent: AppColors.yellow,
                    icon: Icons.more_time_rounded,
                    trailing: classes.isEmpty
                        ? StickerIconButton(
                            icon: Icons.bolt_rounded,
                            tone: StickerTone.lime,
                            tooltip: 'Bulk mark',
                            onTap: () => _bulkSheet(
                              context,
                              state,
                              selected,
                              classes,
                              extras,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                sliver: SliverList.separated(
                  itemCount: extras.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final e = extras[i];
                    final subject = state.findSubject(e.subject);
                    final c = ClassItem(
                      id: e.id,
                      subject: e.subject,
                      start: e.start,
                      end: e.end,
                      weekday: selected.weekday,
                      colorValue: e.colorValue,
                    );
                    return _swipeable(
                      context: context,
                      state: state,
                      date: selected,
                      classItem: c,
                      keyPrefix: 'extra',
                      child: ClassCard(
                        item: c,
                        status: state.statusFor(selected, e.id),
                        isExtra: true,
                        teacher: subject?.teacher,
                        showTime: false,
                        subjectPercent:
                            state.statsForSubject(e.subject).$2 == 0
                                ? null
                                : state.subjectPercent(e.subject),
                        subjectTarget:
                            state.effectiveThreshold(e.subject),
                        onSet: (s) => _onSet(context, state, selected, c, s),
                        onLongPress: () =>
                            _confirmDeleteExtra(context, state, e),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SliverToBoxAdapter(child: _SwipeHint()),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ],
      ),
    );
  }

  Widget _swipeable({
    required BuildContext context,
    required AppState state,
    required DateTime date,
    required ClassItem classItem,
    required String keyPrefix,
    required Widget child,
  }) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return _SwipeToMark(
      key: ValueKey('${keyPrefix}_${dateStr}_${classItem.id}'),
      onPresent: () =>
          _onSet(context, state, date, classItem, AttendanceStatus.present),
      onAbsent: () =>
          _onSet(context, state, date, classItem, AttendanceStatus.absent),
      child: child,
    );
  }

  Future<void> _bulkSheet(
    BuildContext context,
    AppState state,
    DateTime day,
    List<ClassItem> classes,
    List<ExtraClass> extras,
  ) async {
    final ids = <String>{
      ...classes.map((c) => c.id),
      ...extras.map((e) => e.id),
    };
    if (ids.isEmpty) return;
    final selected = await showModalBottomSheet<AttendanceStatus>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _BulkMarkSheet(count: ids.length),
    );
    if (selected == null || !context.mounted) return;
    await state.setStatusForAll(day, ids, selected);
    if (!context.mounted) return;
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    final label = selected == AttendanceStatus.none
        ? 'Cleared ${ids.length} mark${ids.length == 1 ? "" : "s"}'
        : 'Marked ${ids.length} as ${selected.label}';
    m.showSnackBar(SnackBar(content: Text(label)));
  }

  Future<void> _addExtra(BuildContext context, DateTime date) async {
    final extra = await showAddExtraClassSheet(context, date: date);
    if (extra == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added extra: ${extra.subject}')),
    );
  }

  Future<void> _confirmDeleteExtra(
      BuildContext context, AppState state, ExtraClass e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove extra class?'),
        content: Text('${e.subject} and its attendance mark will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await state.deleteExtraClass(e.id);
  }

  Future<void> _onSet(BuildContext context, AppState state, DateTime date,
      ClassItem c, AttendanceStatus s) async {
    await state.setStatus(date, c.id, s);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(content: Text('${c.subject}: ${s.label}')),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _DayHeader extends StatelessWidget {
  final DateTime date;
  final bool isToday;
  const _DayHeader({required this.date, required this.isToday});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                DateFormat('EEEE').format(date).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.screenTitle,
              ),
            ),
            const SizedBox(width: 8),
            StickerPill(
              label: isToday
                  ? 'TODAY'
                  : DateFormat('EEE').format(date).toUpperCase(),
              tone: isToday ? StickerTone.yellow : StickerTone.cream,
              icon: isToday ? Icons.star_rounded : Icons.push_pin_rounded,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          DateFormat('d MMMM y').format(date),
          style: AppText.body(12.5, color: AppColors.secondary),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Attendance summary
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Holiday
// ---------------------------------------------------------------------------

class _HolidaySticker extends StatelessWidget {
  final Holiday holiday;
  const _HolidaySticker({required this.holiday});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM y');
    final sameDay = holiday.start.year == holiday.end.year &&
        holiday.start.month == holiday.end.month &&
        holiday.start.day == holiday.end.day;
    final range = sameDay
        ? fmt.format(holiday.start)
        : '${fmt.format(holiday.start)}  →  ${fmt.format(holiday.end)}';

    return StickerPanel(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.yellow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.outline,
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: const Icon(
              Icons.beach_access_rounded,
              size: 32,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'HOLIDAY',
            style: AppText.display(28),
          ),
          const SizedBox(height: 4),
          Text(
            holiday.label.isEmpty ? 'No classes today' : holiday.label,
            textAlign: TextAlign.center,
            style: AppText.body(14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            range,
            textAlign: TextAlign.center,
            style: AppText.body(12, color: AppColors.secondary),
          ),
          const SizedBox(height: 12),
          const StickerPill(
            label: 'SKIPPED FROM STATS',
            tone: StickerTone.yellow,
            icon: Icons.auto_awesome_rounded,
          ),
          const SizedBox(height: 8),
          Text(
            'Holiday days are not counted as held or unmarked.',
            textAlign: TextAlign.center,
            style: AppText.body(11, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bulk mark sheet
// ---------------------------------------------------------------------------

class _BulkMarkSheet extends StatelessWidget {
  final int count;
  const _BulkMarkSheet({required this.count});

  @override
  Widget build(BuildContext context) {
    return StickerSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MARK ALL', style: AppText.display(24)),
                    const SizedBox(height: 2),
                    Text(
                      'Tap a sticker to apply it to every class.',
                      style: AppText.body(11, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StickerPill(
                label: '$count',
                tone: StickerTone.yellow,
                icon: Icons.event_note_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BulkTile(
                  icon: Icons.check_rounded,
                  label: 'Present',
                  hint: 'Attended',
                  tone: StickerTone.lime,
                  onTap: () =>
                      Navigator.pop(context, AttendanceStatus.present),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BulkTile(
                  icon: Icons.close_rounded,
                  label: 'Absent',
                  hint: 'Missed',
                  tone: StickerTone.orange,
                  onTap: () =>
                      Navigator.pop(context, AttendanceStatus.absent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _BulkTile(
                  icon: Icons.beach_access_rounded,
                  label: 'Off',
                  hint: 'Excused',
                  tone: StickerTone.yellow,
                  onTap: () => Navigator.pop(context, AttendanceStatus.off),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BulkTile(
                  icon: Icons.refresh_rounded,
                  label: 'Clear',
                  hint: 'No marks',
                  tone: StickerTone.cream,
                  onTap: () => Navigator.pop(context, AttendanceStatus.none),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chunky square sticker used by the bulk-mark sheet.
class _BulkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final StickerTone tone;
  final VoidCallback onTap;

  const _BulkTile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = switch (tone) {
      StickerTone.lime => AppColors.lime,
      StickerTone.orange => AppColors.orange,
      StickerTone.yellow => AppColors.yellow,
      _ => AppColors.cream,
    };
    final fg =
        tone == StickerTone.orange ? AppColors.cream : AppColors.ink;
    final iconBg =
        tone == StickerTone.orange ? AppColors.cream : AppColors.ink;
    final iconFg = tone == StickerTone.orange ? AppColors.orange : bg;

    return Semantics(
      button: true,
      label: '$label all',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashFactory: NoSplash.splashFactory,
        overlayColor:
            WidgetStatePropertyAll(AppColors.outline.withValues(alpha: .12)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.outline,
                offset: Offset(0, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 13, color: iconFg),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(12,
                    weight: FontWeight.w700, color: fg),
              ),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(11,
                    color: fg.withValues(alpha: .68)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Swipe to mark
// ---------------------------------------------------------------------------

class _SwipeHint extends StatelessWidget {
  const _SwipeHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.swipe_rounded,
            size: 13,
            color: AppColors.secondary,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Swipe right for Present, left for Absent',
              textAlign: TextAlign.center,
              style: AppText.body(12, color: AppColors.secondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeToMark extends StatefulWidget {
  const _SwipeToMark({
    super.key,
    required this.child,
    required this.onPresent,
    required this.onAbsent,
  });

  final Widget child;
  final Future<void> Function() onPresent;
  final Future<void> Function() onAbsent;

  @override
  State<_SwipeToMark> createState() => _SwipeToMarkState();
}

class _SwipeToMarkState extends State<_SwipeToMark>
    with SingleTickerProviderStateMixin {
  static const double _maxFrac = .3;
  static const double _triggerFrac = .3;

  double _dx = 0;
  AnimationController? _ctrl;
  Animation<double>? _anim;

  // Created lazily on first drag so idle cards carry no ticker at all.
  AnimationController _ensureCtrl() {
    final existing = _ctrl;
    if (existing != null) return existing;
    return _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(() {
        if (_anim != null && mounted) {
          setState(() => _dx = _anim!.value);
        }
      });
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  void _settle({VoidCallback? then}) {
    final ctrl = _ensureCtrl();
    ctrl.stop();
    _anim = Tween<double>(begin: _dx, end: 0).animate(
      CurvedAnimation(parent: ctrl, curve: Curves.easeOut),
    );
    ctrl.forward(from: 0).whenComplete(() {
      if (then != null) then();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxDx = width * _maxFrac;
        final triggered = _dx.abs() >= width * _triggerFrac;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _ctrl?.stop(),
          onHorizontalDragUpdate: (d) {
            setState(() {
              _dx = (_dx + d.delta.dx).clamp(-maxDx, maxDx);
            });
          },
          onHorizontalDragEnd: (_) {
            if (triggered) {
              final goRight = _dx > 0;
              _settle(then: () {
                if (goRight) {
                  widget.onPresent();
                } else {
                  widget.onAbsent();
                }
              });
            } else {
              _settle();
            }
          },
          onHorizontalDragCancel: () => _settle(),
          child: _dx == 0
              ? widget.child
              : Stack(
                  children: [
                    Positioned.fill(
                      child: _swipeBg(
                        color: _dx > 0
                            ? AppColors.lime
                            : AppColors.orange,
                        icon: _dx > 0
                            ? Icons.check_rounded
                            : Icons.close_rounded,
                        label: _dx > 0 ? 'PRESENT' : 'ABSENT',
                        alignLeft: _dx > 0,
                        triggered: _dx.abs() >= width * _triggerFrac,
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(_dx, 0),
                      child: widget.child,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

Widget _swipeBg({
  required Color color,
  required IconData icon,
  required String label,
  required bool alignLeft,
  required bool triggered,
}) {
  final fg = color == AppColors.orange ? AppColors.cream : AppColors.ink;
  return Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.outline, width: 2),
    ),
    alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (alignLeft) ...[
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: AppText.body(
            13,
            weight: FontWeight.w800,
            color: fg,
            letterSpacing: .6,
          ),
        ),
        if (!alignLeft) ...[
          const SizedBox(width: 6),
          Icon(icon, color: fg, size: 20),
        ],
      ],
    ),
  );
}
