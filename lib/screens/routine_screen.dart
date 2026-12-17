import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../models.dart';
import '../services/routine_pdf.dart';
import '../theme.dart';
import '../widgets/add_subject_sheet.dart';
import '../widgets/sticker.dart';

class RoutineScreen extends StatelessWidget {
  const RoutineScreen({super.key});

  static const _daysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _daysLong = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    // Group classes by weekday, preserving list order = position.
    final byDay = <int, List<ClassItem>>{
      for (var i = 1; i <= 7; i++) i: state.classesForWeekday(i),
    };
    final teacherById = <String, String>{
      for (final c in state.routine)
        c.id: state.findSubject(c.subject)?.teacher ?? '',
    };
    final maxN = byDay.values
        .fold<int>(0, (a, b) => a > b.length ? a : b.length);
    final hasAny = maxN > 0;

    return StickerScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ROUTINE', style: AppText.screenTitle),
                      const SizedBox(height: 2),
                      Text(
                        'Your weekly class plan',
                        style: AppText.body(12.5,
                            color: AppColors.secondary),
                      ),
                    ],
                  ),
                ),
                StickerPill(
                  label: '${state.routine.length} CLASSES',
                  tone: StickerTone.yellow,
                  icon: Icons.event_note_rounded,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!hasAny)
              _EmptyRoutine(
                onAdd: () => _editClass(context, state, null),
              )
            else
              _RoutineTable(
                byDay: byDay,
                teacherById: teacherById,
                onCellTap: (c) => _classMenu(context, state, c),
                onDayAdd: (w) =>
                    _editClass(context, state, null, weekday: w),
                onReorder: (w, o, n) =>
                    state.reorderClassesForDay(w, o, n),
              ),
            const SizedBox(height: 16),
            _ExportPdfButton(
              enabled: hasAny,
              onTap: () => _exportPdf(context, state),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _classMenu(
      BuildContext context, AppState state, ClassItem c) async {
    final action = await showModalBottomSheet<_CellAction>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CellActionsSheet(item: c),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _CellAction.edit:
        await _editClass(context, state, c);
        break;
      case _CellAction.delete:
        await _confirmDelete(context, state, c);
        break;
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, AppState state, ClassItem c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete class?'),
        content: Text(
            'Remove ${c.subject} from ${_daysLong[c.weekday - 1]} and clear its attendance records?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await state.deleteClass(c.id);
  }

  Future<void> _editClass(
      BuildContext context, AppState state, ClassItem? existing,
      {int? weekday}) async {
    final defaultDay =
        existing?.weekday ?? weekday ?? DateTime.now().weekday;
    final result = await showModalBottomSheet<List<ClassItem>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ClassEditor(
        initial: existing,
        defaultWeekday: defaultDay,
        lockWeekday: existing == null && weekday != null,
      ),
    );
    if (result == null || result.isEmpty) return;
    if (existing == null) {
      for (final c in result) {
        await state.addClass(c);
      }
      if (!context.mounted) return;
      final n = result.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1300),
          content: Text(n == 1
              ? 'Added 1 class'
              : 'Added $n classes to ${_daysLong[result.first.weekday - 1]}'),
        ),
      );
    } else {
      await state.updateClass(result.first);
    }
  }

  Future<void> _exportPdf(BuildContext context, AppState state) async {
    if (state.routine.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 4),
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Generating routine PDF…'),
          ],
        ),
      ),
    );
    try {
      final bytes = await RoutinePdf.build(
        state.routine,
        subjects: state.subjects,
      );
      final dir = await getApplicationDocumentsDirectory();
      final fname =
          'class_routine_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
      final file = File('${dir.path}${Platform.pathSeparator}$fname');
      await file.writeAsBytes(bytes, flush: true);
      try {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/pdf')],
          subject: 'Class routine',
          text: 'My class routine from BunkSafe.',
        );
      } catch (_) {
        await Printing.sharePdf(bytes: bytes, filename: fname);
      }
      if (!context.mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(content: Text('Generated $fname')),
      );
    } catch (e) {
      try {
        final bytes = await RoutinePdf.build(
          state.routine,
          subjects: state.subjects,
        );
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'class_routine.pdf',
        );
        if (!context.mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          const SnackBar(content: Text('Shared class routine.')),
        );
      } catch (e2) {
        if (!context.mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(content: Text('Could not export routine: $e2')),
        );
      }
    }
  }
}

class _RoutineTable extends StatelessWidget {
  final Map<int, List<ClassItem>> byDay;
  final Map<String, String> teacherById;
  final void Function(ClassItem) onCellTap;
  final void Function(int weekday) onDayAdd;
  final void Function(int weekday, int oldIndex, int newIndex) onReorder;

  const _RoutineTable({
    required this.byDay,
    required this.teacherById,
    required this.onCellTap,
    required this.onDayAdd,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var w = 1; w <= 7; w++)
          _DayRow(
            weekday: w,
            label: RoutineScreen._daysShort[w - 1],
            classes: byDay[w] ?? const [],
            teacherById: teacherById,
            onCellTap: onCellTap,
            onDayAdd: () => onDayAdd(w),
            onReorder: (o, n) => onReorder(w, o, n),
          ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  final int weekday;
  final String label;
  final List<ClassItem> classes;
  final Map<String, String> teacherById;
  final void Function(ClassItem) onCellTap;
  final VoidCallback onDayAdd;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _DayRow({
    required this.weekday,
    required this.label,
    required this.classes,
    required this.teacherById,
    required this.onCellTap,
    required this.onDayAdd,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final isWeekend = weekday >= 6;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: AppText.display(
                    20,
                    color: isWeekend ? AppColors.yellow : AppColors.cream,
                  ),
                ),
                Text(
                  '${classes.length} cls',
                  style: AppText.body(11, color: AppColors.secondary),
                ),
              ],
            ),
          ),
          Container(width: 1.5, height: 44, color: AppColors.hairline),
          const SizedBox(width: 6),
          Expanded(
            child: SizedBox(
              height: 64,
              child: classes.isEmpty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'No classes',
                        style: AppText.body(12, color: AppColors.secondary),
                      ),
                    )
                  : ReorderableListView.builder(
                      scrollDirection: Axis.horizontal,
                      buildDefaultDragHandles: false,
                      padding: EdgeInsets.zero,
                      itemCount: classes.length,
                      onReorderItem: onReorder,
                      proxyDecorator: (child, index, animation) {
                        return AnimatedBuilder(
                          animation: animation,
                          builder: (context, child) {
                            final t =
                                Curves.easeOut.transform(animation.value);
                            return Transform.rotate(
                              angle: .04 * t,
                              child: Transform.scale(
                                scale: 1 + .05 * t,
                                child: Material(
                                  color: Colors.transparent,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: child,
                        );
                      },
                      itemBuilder: (context, i) {
                        final c = classes[i];
                        return ReorderableDelayedDragStartListener(
                          key: ValueKey('${weekday}_${c.id}'),
                          index: i,
                          child: _RoutineClassChip(
                            item: c,
                            position: i + 1,
                            teacher: (teacherById[c.id] ?? '').trim(),
                            onTap: () => onCellTap(c),
                          ),
                        );
                      },
                    ),
            ),
          ),
          StickerIconButton(
            icon: Icons.add_rounded,
            tone: StickerTone.lime,
            tooltip: 'Add class on ${RoutineScreen._daysLong[weekday - 1]}',
            onTap: onDayAdd,
          ),
        ],
      ),
    );
  }
}

class _RoutineClassChip extends StatelessWidget {
  final ClassItem item;
  final int position;
  final String teacher;
  final VoidCallback onTap;

  const _RoutineClassChip({
    required this.item,
    required this.position,
    required this.teacher,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.outline,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
            child: LayoutBuilder(
              builder: (context, constraints) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.ink,
                              shape: BoxShape.circle,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$position',
                                style: AppText.body(
                                  11,
                                  weight: FontWeight.w800,
                                  color: AppColors.lime,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.drag_indicator_rounded,
                            size: 12,
                            color: AppColors.ink.withValues(alpha: .4),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          12,
                          weight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      if (teacher.isNotEmpty)
                        Text(
                          teacher,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            11,
                            color: AppColors.ink.withValues(alpha: .6),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRoutine extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyRoutine({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const StickerEmpty(
          icon: Icons.calendar_view_week_rounded,
          title: 'No classes yet',
          message: 'Build your weekly routine in a few taps.',
        ),
        StickerButton(
          label: 'ADD FIRST CLASS',
          icon: Icons.add_rounded,
          tone: StickerTone.lime,
          expanded: true,
          onTap: onAdd,
        ),
      ],
    );
  }
}

class _ExportPdfButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;
  const _ExportPdfButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return StickerButton(
      label: 'EXPORT ROUTINE PDF',
      icon: Icons.picture_as_pdf_rounded,
      tone: StickerTone.cream,
      expanded: true,
      onTap: enabled ? onTap : null,
    );
  }
}

enum _CellAction { edit, delete }

class _CellActionsSheet extends StatelessWidget {
  final ClassItem item;
  const _CellActionsSheet({required this.item});

  @override
  Widget build(BuildContext context) {
    return StickerSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          SheetHeader(
            title: item.subject,
            subtitle: RoutineScreen._daysLong[item.weekday - 1],
            icon: Icons.menu_book_rounded,
            tone: StickerTone.lime,
          ),
          const SizedBox(height: 12),
          _ActionTile(
            icon: Icons.edit_rounded,
            label: 'Edit',
            description: 'Change the subject or day.',
            color: AppColors.lime,
            onTap: () => Navigator.pop(context, _CellAction.edit),
          ),
          _ActionTile(
            icon: Icons.delete_rounded,
            label: 'Delete',
            description: 'Remove this class and its attendance records.',
            color: AppColors.orange,
            onTap: () => Navigator.pop(context, _CellAction.delete),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StickerActionTile(
      icon: icon,
      label: label,
      description: description,
      accent: color,
      onTap: onTap,
    );
  }
}

class _ClassEditor extends StatefulWidget {
  final ClassItem? initial;
  final int defaultWeekday;
  final bool lockWeekday;
  const _ClassEditor({
    this.initial,
    required this.defaultWeekday,
    this.lockWeekday = false,
  });

  @override
  State<_ClassEditor> createState() => _ClassEditorState();
}

class _ClassEditorState extends State<_ClassEditor> {
  // Ordered list of selected subject names. In add mode users can pick many;
  // in edit mode this is always 0 or 1 long.
  final List<String> _selected = [];
  late int _weekday;
  String? _error;

  bool get _isEdit => widget.initial != null;
  bool get _isMulti => !_isEdit;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _selected.add(widget.initial!.subject);
    }
    _weekday = widget.initial?.weekday ?? widget.defaultWeekday;
  }

  static const _days = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

  int _selectionIndex(String name) {
    final lower = name.toLowerCase();
    return _selected.indexWhere((s) => s.toLowerCase() == lower);
  }

  void _toggle(String name) {
    final idx = _selectionIndex(name);
    setState(() {
      _error = null;
      if (idx >= 0) {
        _selected.removeAt(idx);
        return;
      }
      if (_isEdit) _selected.clear();
      _selected.add(name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final subjects = [...state.subjects];
    // Ensure currently-selected subjects appear even if removed from list.
    for (final sel in _selected) {
      if (!subjects.any(
          (s) => s.name.toLowerCase() == sel.toLowerCase())) {
        subjects.insert(
          0,
          Subject(
            name: sel,
            colorValue: state.colorForSubject(sel).toARGB32(),
          ),
        );
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: AppColors.outline, width: 2)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.outline, width: 2),
                    ),
                    child: Icon(
                      _isEdit ? Icons.edit_rounded : Icons.add_rounded,
                      color: AppColors.ink,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (_isEdit ? 'Edit class' : 'Add classes')
                              .toUpperCase(),
                          style: AppText.display(22),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isMulti
                              ? 'Tap subjects in the order they happen.'
                              : 'Change the subject or day.',
                          style: AppText.body(12,
                              color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (widget.lockWeekday)
                Row(
                  children: [
                    StickerPill(
                      label:
                          RoutineScreen._daysLong[_weekday - 1].toUpperCase(),
                      tone: StickerTone.yellow,
                      icon: Icons.event_rounded,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pick subjects in the order they happen.',
                        style: AppText.body(11,
                            color: AppColors.secondary),
                      ),
                    ),
                  ],
                )
              else ...[
                Text(
                  'DAY',
                  style: AppText.body(
                    11,
                    weight: FontWeight.w800,
                    letterSpacing: .6,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(7, (i) {
                    final w = i + 1;
                    return ChoiceChip(
                      label: Text(_days[i]),
                      selected: _weekday == w,
                      onSelected: (_) => setState(() => _weekday = w),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    (_isMulti ? 'Subjects' : 'Subject').toUpperCase(),
                    style: AppText.body(
                      11,
                      weight: FontWeight.w800,
                      letterSpacing: .6,
                      color: AppColors.secondary,
                    ),
                  ),
                  if (_isMulti && _selected.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    StickerPill(
                      label: '${_selected.length} PICKED',
                      tone: StickerTone.yellow,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (subjects.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_rounded, size: 18, color: cs.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'No subjects yet — add one first.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _addSubjectDialog(context),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...subjects.map((s) {
                      final idx = _selectionIndex(s.name);
                      return _SubjectPickChip(
                        name: s.name,
                        subjectColor: s.color,
                        orderNumber: idx >= 0 ? idx + 1 : null,
                        showNumber: _isMulti,
                        onTap: () => _toggle(s.name),
                      );
                    }),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text('New'),
                      onPressed: () => _addSubjectDialog(context),
                    ),
                  ],
                ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: TextStyle(
                    color: cs.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StickerButton(
                      label: 'CANCEL',
                      tone: StickerTone.cream,
                      expanded: true,
                      onTap: () => Navigator.of(context).pop(null),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: StickerButton(
                      label: _isEdit
                          ? 'SAVE CHANGES'
                          : (_selected.length <= 1
                              ? 'ADD CLASS'
                              : 'ADD ${_selected.length} CLASSES'),
                      icon: Icons.check_rounded,
                      tone: StickerTone.lime,
                      expanded: true,
                      onTap: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addSubjectDialog(BuildContext context) async {
    final added = await showAddSubjectSheet(context);
    if (added == null || !mounted) return;
    setState(() {
      if (_selectionIndex(added) < 0) {
        if (_isEdit) _selected.clear();
        _selected.add(added);
      }
    });
  }

  void _save() {
    if (_selected.isEmpty) {
      setState(() => _error = _isEdit
          ? 'Pick a subject first.'
          : 'Pick at least one subject.');
      return;
    }
    final existing = widget.initial;
    final baseTs = DateTime.now().microsecondsSinceEpoch;
    final out = <ClassItem>[];
    for (var i = 0; i < _selected.length; i++) {
      final name = _selected[i].trim();
      final id = existing != null ? existing.id : '${baseTs + i}';
      final start = existing?.start ?? const TimeOfDay(hour: 0, minute: 0);
      final end = existing?.end ?? const TimeOfDay(hour: 0, minute: 0);
      final colorValue =
          existing?.colorValue ?? const Color(0xFF118AB2).toARGB32();
      out.add(ClassItem(
        id: id,
        subject: name,
        start: start,
        end: end,
        weekday: _weekday,
        colorValue: colorValue,
      ));
    }
    Navigator.pop(context, out);
  }
}

/// Subject chip used in the class editor. When [showNumber] is true and
/// [orderNumber] is non-null, displays a numeric badge indicating the
/// selection order — supports the multi-select "pick in order" UX.
class _SubjectPickChip extends StatelessWidget {
  final String name;
  final Color subjectColor;
  final int? orderNumber;
  final bool showNumber;
  final VoidCallback onTap;
  const _SubjectPickChip({
    required this.name,
    required this.subjectColor,
    required this.orderNumber,
    required this.showNumber,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = orderNumber != null;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(
          AppColors.lime.withValues(alpha: .14),
        ),
        child: AnimatedContainer(
          duration: AppMotion.of(context),
          padding: const EdgeInsets.fromLTRB(5, 5, 11, 5),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : AppColors.ink,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.outline, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Leading(
                selected: selected,
                showNumber: showNumber,
                orderNumber: orderNumber,
                subjectColor: subjectColor,
              ),
              const SizedBox(width: 7),
              Text(
                name,
                style: AppText.body(
                  13,
                  weight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.ink : AppColors.cream,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Leading extends StatelessWidget {
  final bool selected;
  final bool showNumber;
  final int? orderNumber;
  final Color subjectColor;
  const _Leading({
    required this.selected,
    required this.showNumber,
    required this.orderNumber,
    required this.subjectColor,
  });

  @override
  Widget build(BuildContext context) {
    if (selected && showNumber && orderNumber != null) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.ink,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$orderNumber',
          style: AppText.body(
            12,
            weight: FontWeight.w800,
            color: AppColors.lime,
          ),
        ),
      );
    }
    if (selected) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.ink,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          color: AppColors.lime,
          size: 14,
        ),
      );
    }
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      child: Container(
        width: 12,
        height: 12,
        decoration: const BoxDecoration(
          color: AppColors.lime,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
