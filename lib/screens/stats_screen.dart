import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/add_subject_sheet.dart';
import '../widgets/attendance_summary.dart';
import '../widgets/sticker.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _searchCtl = TextEditingController();
  String _query = '';
  bool _grid = false;

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final routineSubjects = state.uniqueSubjects();
    final savedSubjects = state.subjects;
    final overall = state.overallPercent();
    final (oPresent, oTotal) = state.overallStats();

    // Merge saved subjects with routine/extras-derived ones not yet saved.
    final displayed = <String>[
      ...savedSubjects.map((s) => s.name),
      ...routineSubjects.where((s) => !savedSubjects
          .any((x) => x.name.toLowerCase() == s.toLowerCase())),
    ];
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? displayed
        : displayed.where((s) => s.toLowerCase().contains(q)).toList();

    return StickerScaffold(
      topAction: StickerIconButton(
        icon: Icons.add_rounded,
        tone: StickerTone.lime,
        tooltip: 'Add subject',
        onTap: () => _addSubjectDialog(context),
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
                    Text('STATS', style: AppText.screenTitle),
                    const SizedBox(height: 2),
                    Text(
                      'Attendance by subject',
                      style:
                          AppText.body(12.5, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              StickerPill(
                label: '${displayed.length} SUBJECTS',
                tone: StickerTone.yellow,
                icon: Icons.menu_book_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          StickerSearchField(
            controller: _searchCtl,
            hint: 'Search subjects',
            onChanged: (v) => setState(() => _query = v),
            trailing: _ViewToggle(
              grid: _grid,
              onChanged: (g) => setState(() => _grid = g),
            ),
          ),
          const SizedBox(height: 12),
          AttendanceSummaryCard(
            percent: overall,
            present: oPresent,
            total: oTotal,
            threshold: state.threshold,
            safeBunk: state.safeBunkCount(),
            toReach: state.classesToReachThreshold(),
            showFraction: true,
          ),
          const SizedBox(height: 6),
          SectionHeading(
            'Subjects',
            icon: Icons.menu_book_rounded,
            trailing: Text(
              '${filtered.length}',
              style: AppText.body(12,
                  weight: FontWeight.w700, color: AppColors.secondary),
            ),
          ),
          if (filtered.isEmpty)
            StickerEmpty(
              icon: q.isEmpty
                  ? Icons.bookmark_add_rounded
                  : Icons.search_off_rounded,
              title: q.isEmpty ? 'No subjects' : 'No matches',
              message: q.isEmpty
                  ? 'Tap + to add a subject.'
                  : 'Nothing matches "$_query".',
            )
          else if (_grid)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: filtered.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 194,
              ),
              itemBuilder: (_, i) {
                final s = filtered[i];
                return _SubjectGridCard(
                  subject: s,
                  accent: _accentFor(state, s),
                  percent: state.subjectPercent(s),
                  present: state.statsForSubject(s).$1,
                  total: state.statsForSubject(s).$2,
                  threshold: state.effectiveThreshold(s),
                  onTap: () => _openSubjectActions(context, state, s),
                );
              },
            )
          else
            ...filtered.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SubjectRow(
                  subject: s,
                  accent: _accentFor(state, s),
                  percent: state.subjectPercent(s),
                  present: state.statsForSubject(s).$1,
                  total: state.statsForSubject(s).$2,
                  threshold: state.effectiveThreshold(s),
                  onTap: () => _openSubjectActions(context, state, s),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _accentFor(AppState state, String subject) {
    final (_, total) = state.statsForSubject(subject);
    if (total == 0) return AppColors.yellow;
    return state.subjectPercent(subject) >= state.effectiveThreshold(subject)
        ? AppColors.lime
        : AppColors.orange;
  }

  Future<void> _addSubjectDialog(BuildContext context) async {
    final added = await showAddSubjectSheet(context);
    if (added == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added "$added"')),
    );
  }

  Future<void> _openSubjectActions(
      BuildContext context, AppState state, String subject) async {
    final action = await showModalBottomSheet<_SubjectAction>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SubjectActionsSheet(subject: subject),
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case _SubjectAction.rename:
        await _editSubject(context, state, subject);
        break;
      case _SubjectAction.delete:
        await _confirmDeleteSubject(context, state, subject);
        break;
    }
  }

  Future<void> _editSubject(
      BuildContext context, AppState state, String subject) async {
    final existing = state.findSubject(subject);
    if (existing == null) {
      final added = await showAddSubjectSheet(context);
      if (added == null || !context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "$added"')),
      );
      return;
    }
    final saved = await showAddSubjectSheet(context, edit: existing);
    if (saved == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Updated "$saved"')),
    );
  }

  Future<void> _confirmDeleteSubject(
      BuildContext context, AppState state, String name) async {
    final inUse = state.routine
            .any((c) => c.subject.toLowerCase() == name.toLowerCase()) ||
        state.extras
            .any((e) => e.subject.toLowerCase() == name.toLowerCase());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove "$name"?'),
        content: Text(inUse
            ? 'This subject is used by classes in your routine or extras. Removing it will ALSO DELETE all those classes and their associated attendance records.'
            : 'Remove "$name" from your subject list?'),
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
    if (ok == true) {
      await state.deleteSubject(name);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "$name"')),
      );
    }
  }
}

/// Small grid/list segmented toggle used as the search field trailing.
class _ViewToggle extends StatelessWidget {
  final bool grid;
  final ValueChanged<bool> onChanged;
  const _ViewToggle({required this.grid, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToggleIcon(
          icon: Icons.grid_view_rounded,
          active: grid,
          onTap: () => onChanged(true),
        ),
        const SizedBox(width: 4),
        _ToggleIcon(
          icon: Icons.view_list_rounded,
          active: !grid,
          onTap: () => onChanged(false),
        ),
      ],
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _ToggleIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        splashFactory: NoSplash.splashFactory,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: active ? AppColors.lime : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 14,
            color: active ? AppColors.ink : AppColors.secondary,
          ),
        ),
      ),
    );
  }
}

enum _SubjectAction { rename, delete }

class _SubjectActionsSheet extends StatelessWidget {
  final String subject;
  const _SubjectActionsSheet({required this.subject});

  @override
  Widget build(BuildContext context) {
    return StickerSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          SheetHeader(
            title: subject,
            subtitle: 'Choose what to do.',
            icon: Icons.menu_book_rounded,
          ),
          const SizedBox(height: 12),
          StickerActionTile(
            icon: Icons.edit_rounded,
            label: 'Edit',
            description: 'Change the name, color or teacher.',
            accent: AppColors.lime,
            onTap: () => Navigator.pop(context, _SubjectAction.rename),
          ),
          StickerActionTile(
            icon: Icons.delete_rounded,
            label: 'Delete',
            description: 'Remove this subject from the saved list.',
            accent: AppColors.orange,
            onTap: () => Navigator.pop(context, _SubjectAction.delete),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Overall card
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Subject cards
// ---------------------------------------------------------------------------

class _SubjectGridCard extends StatelessWidget {
  final String subject;
  final Color accent;
  final double percent;
  final int present;
  final int total;
  final double threshold;
  final VoidCallback onTap;

  const _SubjectGridCard({
    required this.subject,
    required this.accent,
    required this.percent,
    required this.present,
    required this.total,
    required this.threshold,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = accent == AppColors.orange ? AppColors.cream : AppColors.ink;
    return Semantics(
      button: true,
      label: subject,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outline, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Container(
                    color: accent,
                    padding: const EdgeInsets.all(8),
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.auto_stories_rounded,
                            size: 32,
                            color: fg,
                          ),
                        ),
                        Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.panel,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: AppColors.outline, width: 1.5),
                            ),
                            child: Text(
                              total == 0
                                  ? '--'
                                  : '${percent.toStringAsFixed(0)}%',
                              style: AppText.body(11,
                                  weight: FontWeight.w800,
                                  color: AppColors.cream),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(13, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          total == 0
                              ? 'No marks · target ${threshold.toStringAsFixed(0)}%'
                              : '$present/$total · target ${threshold.toStringAsFixed(0)}%',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(11,
                              color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  final String subject;
  final Color accent;
  final double percent;
  final int present;
  final int total;
  final double threshold;
  final VoidCallback onTap;

  const _SubjectRow({
    required this.subject,
    required this.accent,
    required this.percent,
    required this.present,
    required this.total,
    required this.threshold,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = accent == AppColors.orange ? AppColors.cream : AppColors.ink;
    return Semantics(
      button: true,
      label: subject,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outline, width: 2),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: AppColors.outline, width: 2),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 20,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(13, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          total == 0
                              ? 'No marks · target ${threshold.toStringAsFixed(0)}%'
                              : '$present/$total · target ${threshold.toStringAsFixed(0)}%',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(11,
                              color: AppColors.secondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  StickerPill(
                    label:
                        total == 0 ? '--' : '${percent.toStringAsFixed(0)}%',
                    tone: total == 0
                        ? StickerTone.yellow
                        : percent >= threshold
                            ? StickerTone.lime
                            : StickerTone.orange,
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.more_horiz_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
