import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'add_subject_sheet.dart';
import 'sticker.dart';

/// Bottom-sheet for adding an ad-hoc extra class on a specific date.
/// Returns the new ExtraClass added, or null if cancelled.
Future<ExtraClass?> showAddExtraClassSheet(
  BuildContext context, {
  required DateTime date,
}) async {
  return showModalBottomSheet<ExtraClass?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddExtraSheet(date: date),
  );
}

class _AddExtraSheet extends StatefulWidget {
  final DateTime date;
  const _AddExtraSheet({required this.date});

  @override
  State<_AddExtraSheet> createState() => _AddExtraSheetState();
}

class _AddExtraSheetState extends State<_AddExtraSheet> {
  String? _subject;
  String? _error;
  bool _busy = false;

  Future<void> _save(AppState state) async {
    if (_busy) return;
    if (_subject == null || _subject!.trim().isEmpty) {
      setState(() => _error = 'Pick a subject first.');
      return;
    }
    setState(() => _busy = true);
    final colorValue = state.colorForSubject(_subject!.trim()).toARGB32();
    final extra = ExtraClass(
      id: 'x_${DateTime.now().microsecondsSinceEpoch}',
      subject: _subject!.trim(),
      start: const TimeOfDay(hour: 0, minute: 0),
      end: const TimeOfDay(hour: 0, minute: 0),
      date: DateTime(widget.date.year, widget.date.month, widget.date.day),
      colorValue: colorValue,
    );
    await state.addExtraClass(extra);
    if (!mounted) return;
    Navigator.of(context).pop(extra);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final subjects = state.subjects;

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
              const SheetHeader(
                title: 'Extra class',
                subtitle: 'Add a one-off lecture for this day.',
                icon: Icons.add_alarm_rounded,
                tone: StickerTone.orange,
              ),
              const SizedBox(height: 14),
              Text(
                'SUBJECT',
                style: AppText.body(
                  11,
                  weight: FontWeight.w800,
                  letterSpacing: .6,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 8),
              if (subjects.isEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.outline, width: 2),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_rounded,
                          size: 16, color: AppColors.lime),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'No subjects yet — add one first.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final added = await showAddSubjectSheet(context);
                          if (added != null) {
                            setState(() => _subject = added);
                          }
                        },
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...subjects.map((s) {
                      final sel = (_subject ?? '').toLowerCase() ==
                          s.name.toLowerCase();
                      return ChoiceChip(
                        avatar: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: s.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: Text(s.name),
                        selected: sel,
                        onSelected: (_) => setState(() {
                          _subject = s.name;
                          _error = null;
                        }),
                      );
                    }),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text('New'),
                      onPressed: () async {
                        final added = await showAddSubjectSheet(context);
                        if (added != null) {
                          setState(() => _subject = added);
                        }
                      },
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: AppText.body(
                    12,
                    weight: FontWeight.w600,
                    color: AppColors.orange,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StickerButton(
                      label: 'CANCEL',
                      tone: StickerTone.cream,
                      expanded: true,
                      onTap: _busy
                          ? null
                          : () => Navigator.of(context).pop(null),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: StickerButton(
                      label: _busy ? 'ADDING…' : 'ADD CLASS',
                      icon: Icons.check_rounded,
                      tone: StickerTone.orange,
                      expanded: true,
                      onTap: _busy ? null : () => _save(state),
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
}
