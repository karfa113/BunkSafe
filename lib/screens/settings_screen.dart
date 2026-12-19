import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../services/csv_intake.dart';
import '../theme.dart';
import '../widgets/sticker.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return StickerScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SETTINGS', style: AppText.screenTitle),
                    const SizedBox(height: 2),
                    Text(
                      'Tune BunkSafe to your term',
                      style:
                          AppText.body(12.5, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
              const StickerPill(
                label: 'v2.2.0',
                tone: StickerTone.cream,
                icon: Icons.sell_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionTitle('Attendance target'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Minimum %',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  _NumberInput(
                    value: state.threshold,
                    min: 50,
                    max: 100,
                    suffix: '%',
                    hint: '75',
                    onChanged: (v) => state.setThreshold(v),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'When your overall attendance is below this, the app will warn you before marking absent.',
                    style: AppText.body(11, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Extra-curricular activities'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ECA credits',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  _NumberInput(
                    value: state.ecaCount.toDouble(),
                    min: 0,
                    max: 100,
                    suffix: 'credits',
                    hint: '0',
                    integer: true,
                    onChanged: (v) => state.setEcaCount(v.round()),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Each ECA adds one attended class without increasing classes held.',
                    style: AppText.body(11, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Reminders'),
          StickerPanel(
            padding: const EdgeInsets.fromLTRB(14, 6, 10, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_rounded,
                        size: 18, color: AppColors.yellow),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily reminder',
                            style: AppText.body(13,
                                weight: FontWeight.w700),
                          ),
                          Text(
                            'Only when classes are still unmarked.',
                            style: AppText.body(11,
                                color: AppColors.secondary),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: state.remindersEnabled,
                      onChanged: (v) => state.setRemindersEnabled(v),
                    ),
                  ],
                ),
                if (state.remindersEnabled) ...[
                  const SizedBox(height: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _pickReminderTime(context, state),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              size: 16, color: AppColors.lime),
                          const SizedBox(width: 8),
                          Text('Remind me at', style: AppText.body(12)),
                          const Spacer(),
                          StickerPill(
                            label: state.reminderTime.format(context),
                            tone: StickerTone.yellow,
                            icon: Icons.edit_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_download_rounded,
                      color: AppColors.lime, size: 20),
                  title: const Text('Export attendance CSV'),
                  subtitle: const Text(
                      'Share your marks as a spreadsheet-ready file.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => _exportCsv(context, state),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.file_upload_rounded,
                      color: AppColors.yellow, size: 20),
                  title: const Text('Import attendance CSV'),
                  subtitle: const Text('Restore marks from a CSV export.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => _importCsv(context, state),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_rounded,
                      color: AppColors.lime, size: 20),
                  title: const Text('Get attendance report'),
                  subtitle: const Text(
                      'Generate a PDF with overall and per-subject attendance.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => _exportAttendanceReportPdf(context, state),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded,
                      color: AppColors.orange, size: 20),
                  title: const Text('Clear all attendance'),
                  subtitle: const Text(
                      'Keeps routine; removes all marked entries.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => _clearAttendance(context, state),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded,
                      color: AppColors.orange, size: 20),
                  title: const Text('Factory reset'),
                  subtitle: const Text(
                      'Erase routine, subjects, marks, and settings.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => _factoryReset(context, state),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.explore_rounded,
                      color: AppColors.cream, size: 20),
                  title: const Text('Replay app tour'),
                  subtitle: const Text('See the welcome tour again.'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 16),
                  onTap: () => state.replayTour(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle('APK updates'),
          const _ApkUpdatesPanel(),
          const SizedBox(height: 12),
          _SectionTitle('About'),
          StickerPanel(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outline, width: 2),
                  ),
                  child: Text(
                    'B',
                    style: AppText.display(24, color: AppColors.cream),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('BUNKSAFE', style: AppText.display(22)),
                      const SizedBox(height: 2),
                      Text(
                        'v2.2.0 · Developed by M. Karfa',
                        style: AppText.body(12,
                            color: AppColors.secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionTitle("What's new in 2.2.0"),
          StickerPanel(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NewsRow(
                  icon: Icons.visibility_off_rounded,
                  text: 'Exclude subjects from your overall attendance',
                ),
                _NewsRow(
                  icon: Icons.notifications_active_rounded,
                  text: 'Daily reminder at your own time - 6 PM by default',
                ),
                _NewsRow(
                  icon: Icons.flag_rounded,
                  text: 'Warning when a subject drops below its target',
                ),
                _NewsRow(
                  icon: Icons.explore_rounded,
                  text: 'Guided welcome tour on first launch',
                ),
                _NewsRow(
                  icon: Icons.swap_vert_rounded,
                  text: 'Drag to reorder your weekly routine',
                ),
                _NewsRow(
                  icon: Icons.event_available_rounded,
                  text: 'Select any set of dates and mark them at once',
                ),
                _NewsRow(
                  icon: Icons.description_rounded,
                  text: 'CSV export, import and direct file opening',
                ),
                _NewsRow(
                  icon: Icons.speed_rounded,
                  text: 'Smoother scrolling and lighter screens',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickReminderTime(
      BuildContext context, AppState state) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: state.reminderTime,
      helpText: 'Reminder time',
    );
    if (picked == null) return;
    await state.setReminderTime(picked);
  }

  Future<void> _exportCsv(BuildContext context, AppState state) async {
    final csv = state.exportAttendanceCsv();
    if (csv.trim().split('\n').length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to export yet.')),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fname =
          'attendance_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
      final file = File('${dir.path}${Platform.pathSeparator}$fname');
      await file.writeAsString(csv, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject: 'BunkSafe attendance CSV',
        text: 'Attendance CSV from BunkSafe.',
      );
      messenger.showSnackBar(SnackBar(content: Text('Exported $fname')));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Could not share the file - CSV copied to clipboard instead.'),
        ),
      );
    }
  }

  Future<void> _importCsv(BuildContext context, AppState state) async {
    final messenger = ScaffoldMessenger.of(context);

    // Android: system file picker through the native channel.
    if (defaultTargetPlatform == TargetPlatform.android) {
      final path = await CsvIntake.pickCsv();
      if (path == null || !context.mounted) return;
      try {
        final text = File(path).readAsStringSync();
        final (applied, skipped) = await state.importAttendanceCsv(text);
        messenger.showSnackBar(_csvSnack(applied, skipped));
      } catch (_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not read that CSV file.')),
        );
      }
      return;
    }

    // Other platforms: paste the CSV text instead.
    final result = await showModalBottomSheet<(int, int)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CsvImportSheet(state: state),
    );
    if (result == null || !context.mounted) return;
    final (applied, skipped) = result;
    messenger.showSnackBar(_csvSnack(applied, skipped));
  }

  SnackBar _csvSnack(int applied, int skipped) => SnackBar(
        duration: const Duration(seconds: 4),
        content: Text(
          applied == 0
              ? 'Nothing imported. Check the file format and that the subjects exist in your routine.'
              : skipped == 0
                  ? 'Imported $applied mark${applied == 1 ? "" : "s"}.'
                  : 'Imported $applied · skipped $skipped row${skipped == 1 ? "" : "s"}.',
        ),
      );

  Future<void> _clearAttendance(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all attendance?'),
        content: const Text(
            'This will remove every present/absent/off mark you have made. Routine will remain intact.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await state.clearAttendance();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Attendance cleared.')),
    );
  }

  Future<void> _factoryReset(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Factory reset?'),
        content: const Text(
            'This will permanently erase your routine, subjects, extras, every attendance mark, and your settings (threshold and theme). This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF476F),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase everything'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you absolutely sure?'),
        content: const Text(
            'Every routine entry, subject, extra class, attendance mark, and setting will be wiped. There is no undo.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep my data')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF476F),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, erase'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await state.factoryReset();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Factory reset complete.')),
    );
  }

  Future<void> _exportAttendanceReportPdf(
      BuildContext context, AppState state) async {
    final subjects = state.uniqueSubjects();
    final (overallPresent, overallTotal) = state.overallStats();
    final overallPct = state.overallPercent();
    final threshold = state.threshold;

    if (overallTotal == 0 && subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to report yet.')),
      );
      return;
    }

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
            Text('Generating attendance report…'),
          ],
        ),
      ),
    );

    final perSubject = <_SubjectReportRow>[];
    for (final s in subjects) {
      final (p, t) = state.statsForSubject(s);
      final pct = t == 0 ? 0.0 : (p / t) * 100.0;
      perSubject.add(_SubjectReportRow(
        name: s,
        attended: p,
        held: t,
        percent: pct,
      ));
    }
    perSubject.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final doc = pw.Document();
    final generatedAt = DateFormat('d MMM y, h:mm a').format(DateTime.now());
    final belowTarget = overallPct < threshold;

    PdfColor goodColor = const PdfColor.fromInt(0xFF06D6A0);
    PdfColor badColor = const PdfColor.fromInt(0xFFEF476F);
    PdfColor mutedColor = const PdfColor.fromInt(0xFF6B6B7A);
    PdfColor accentColor = const PdfColor.fromInt(0xFF6750A4);

    PdfColor pctColor(double pct, bool unmarked) {
      if (unmarked) return mutedColor;
      return pct >= threshold ? goodColor : badColor;
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 28),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox.shrink()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text(
                  'BunkSafe — Attendance Report',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: mutedColor,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
        footer: (ctx) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated $generatedAt',
                style: pw.TextStyle(fontSize: 9, color: mutedColor),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: pw.TextStyle(fontSize: 9, color: mutedColor),
              ),
            ],
          ),
        ),
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: accentColor,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Attendance Report',
                        style: pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'BunkSafe • $generatedAt',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(20),
                  ),
                  child: pw.Text(
                    '${overallPct.toStringAsFixed(1)}%',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: belowTarget ? badColor : goodColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Overall',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: mutedColor,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: (belowTarget ? badColor : goodColor),
                width: 1.2,
              ),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              children: [
                _kv('Classes held', '$overallTotal'),
                _kv('Attended', '$overallPresent'),
                _kv('Missed', '${overallTotal - overallPresent}'),
                _kv('Target', '${threshold.toStringAsFixed(0)}%'),
                _kv(
                  'Status',
                  belowTarget ? 'Below target' : 'On track',
                  color: belowTarget ? badColor : goodColor,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Per-subject breakdown',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: mutedColor,
              letterSpacing: 0.6,
            ),
          ),
          pw.SizedBox(height: 6),
          if (perSubject.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: mutedColor, width: 0.6),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Text(
                'No subjects yet.',
                style: pw.TextStyle(color: mutedColor, fontSize: 11),
              ),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(
                color: const PdfColor.fromInt(0xFFE0E0E6),
                width: 0.6,
              ),
              columnWidths: const {
                0: pw.FlexColumnWidth(3.2),
                1: pw.FlexColumnWidth(1.4),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xFFF1ECFA),
                  ),
                  children: [
                    _th('Subject'),
                    _th('Held', align: pw.TextAlign.center),
                    _th('Attended', align: pw.TextAlign.center),
                    _th('Percent', align: pw.TextAlign.right),
                  ],
                ),
                ...perSubject.map((r) {
                  final unmarked = r.held == 0;
                  return pw.TableRow(
                    children: [
                      _td(r.name),
                      _td('${r.held}', align: pw.TextAlign.center),
                      _td('${r.attended}', align: pw.TextAlign.center),
                      _td(
                        unmarked ? '—' : '${r.percent.toStringAsFixed(1)}%',
                        align: pw.TextAlign.right,
                        color: pctColor(r.percent, unmarked),
                        bold: true,
                      ),
                    ],
                  );
                }),
              ],
            ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF5F2FB),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              'Note: "Held" counts only Present + Absent marks (Off days are excluded). '
              'ECA credits, if any, are reflected only in the overall figure.',
              style: pw.TextStyle(fontSize: 9, color: mutedColor),
            ),
          ),
        ],
      ),
    );

    final bytes = await doc.save();

    try {
      final dir = await getApplicationDocumentsDirectory();
      final fname =
          'attendance_report_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
      final file = File('${dir.path}${Platform.pathSeparator}$fname');
      await file.writeAsBytes(bytes, flush: true);

      try {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/pdf')],
          subject: 'Attendance report',
          text: 'Attendance report from BunkSafe.',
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
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'attendance_report.pdf',
        );
        if (!context.mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          const SnackBar(content: Text('Shared attendance report.')),
        );
      } catch (e2) {
        if (!context.mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(content: Text('Could not create report: $e2')),
        );
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return SectionHeading(text);
  }
}

/// Compact numeric input used for the attendance target and ECA credits.
/// Applies the value on submit or when focus leaves, clamped to [min, max].
class _NumberInput extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final String suffix;
  final String hint;
  final bool integer;
  final ValueChanged<double> onChanged;

  const _NumberInput({
    required this.value,
    required this.min,
    required this.max,
    required this.suffix,
    required this.hint,
    required this.onChanged,
    this.integer = false,
  });

  @override
  State<_NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<_NumberInput> {
  late final TextEditingController _ctl;
  late final FocusNode _focus;

  String _fmt(double v) =>
      widget.integer ? v.round().toString() : v.toStringAsFixed(0);

  @override
  void initState() {
    super.initState();
    _ctl = TextEditingController(text: _fmt(widget.value));
    _focus = FocusNode()
      ..addListener(() {
        if (!_focus.hasFocus) _commit();
      });
  }

  @override
  void didUpdateWidget(covariant _NumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && widget.value != oldWidget.value) {
      _ctl.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final parsed = double.tryParse(_ctl.text.trim());
    final clamped =
        (parsed ?? widget.value).clamp(widget.min, widget.max).toDouble();
    _ctl.text = _fmt(clamped);
    if (clamped != widget.value) widget.onChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctl,
      focusNode: _focus,
      keyboardType: const TextInputType.numberWithOptions(decimal: false),
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(3),
      ],
      onSubmitted: (_) => _commit(),
      style: AppText.body(18, weight: FontWeight.w800),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixText: widget.suffix,
        suffixStyle: AppText.body(
          12,
          weight: FontWeight.w700,
          color: AppColors.secondary,
        ),
        isDense: true,
      ),
    );
  }
}

// Attendance target and ECA credits are edited with _NumberInput.

class _CsvImportSheet extends StatefulWidget {
  final AppState state;
  const _CsvImportSheet({required this.state});

  @override
  State<_CsvImportSheet> createState() => _CsvImportSheetState();
}

class _CsvImportSheetState extends State<_CsvImportSheet> {
  final _ctl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || !mounted) return;
    setState(() => _ctl.text = text);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final text = _ctl.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    final result = await widget.state.importAttendanceCsv(text);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: StickerSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SheetHeader(
              title: 'Import CSV',
              subtitle: 'Paste the CSV you exported from BunkSafe.',
              icon: Icons.file_upload_rounded,
              tone: StickerTone.yellow,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ctl,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.3,
              ),
              decoration: const InputDecoration(
                hintText: 'date,subject,class_id,status',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _paste,
                  icon: const Icon(Icons.content_paste_rounded, size: 14),
                  label: const Text('Paste'),
                ),
                const Spacer(),
                StickerButton(
                  label: _busy ? 'IMPORTING…' : 'IMPORT',
                  icon: Icons.file_download_rounded,
                  tone: StickerTone.lime,
                  onTap: _busy ? null : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _NewsRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.lime),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppText.body(12))),
        ],
      ),
    );
  }
}

/// Email form for APK update notifications. There is no backend, so it
/// composes a mailto: message to [kContactEmail] (or copies the address when
/// no mail app is available).
class _ApkUpdatesPanel extends StatefulWidget {
  const _ApkUpdatesPanel();

  @override
  State<_ApkUpdatesPanel> createState() => _ApkUpdatesPanelState();
}

class _ApkUpdatesPanelState extends State<_ApkUpdatesPanel> {
  final _ctl = TextEditingController();
  String? _error;
  String? _status;
  bool _sending = false;

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Paste a dedicated form endpoint (e.g. your own Formspree form) to enable
  /// the signup. Empty on purpose so no personal endpoint is baked in.
  static const _formEndpoint = 'https://formspree.io/f/xvkrbanv';

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _ctl.text.trim();
    if (!_emailRe.hasMatch(email)) {
      setState(() {
        _error = 'Enter a valid email address.';
        _status = null;
      });
      return;
    }
    if (_formEndpoint.isEmpty) {
      setState(() {
        _error = null;
        _status = 'Update signup is not connected yet.';
      });
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
      _status = null;
    });
    final ok = await _postEmail(email);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) {
        _status = 'You are on the list - thanks!';
        _ctl.clear();
      } else {
        _error = 'Could not send right now. Try again later.';
      }
    });
  }

  /// Posts the address to the configured form endpoint.
  Future<bool> _postEmail(String email) async {
    final client = HttpClient();
    try {
      final request = await client
          .postUrl(Uri.parse(_formEndpoint))
          .timeout(const Duration(seconds: 10));
      request.headers.contentType = ContentType.json;
      request.headers.set('Accept', 'application/json');
      request.write(jsonEncode({
        'email': email,
        '_subject': 'BunkSafe APK updates',
        'source': 'BunkSafe Android app',
      }));
      final response =
          await request.close().timeout(const Duration(seconds: 10));
      await response.drain<void>();
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StickerPanel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outline, width: 2),
                ),
                child: const Icon(
                  Icons.mail_rounded,
                  size: 14,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Want the latest APK in your mail?',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Leave your email and we will send you a note when a new build is out.',
            style: AppText.body(11, color: AppColors.secondary),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctl,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            style: AppText.body(15),
            decoration: InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: const Icon(Icons.mail_rounded, size: 16),
              errorText: _error,
            ),
          ),
          const SizedBox(height: 4),
          StickerButton(
            label: _sending ? 'SENDING…' : 'NOTIFY ME',
            icon: Icons.send_rounded,
            tone: StickerTone.lime,
            expanded: true,
            onTap: _sending ? null : _submit,
          ),
          if (_status != null) ...[
            const SizedBox(height: 2),
            Text(
              _status!,
              style: AppText.body(11, color: AppColors.lime),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubjectReportRow {
  final String name;
  final int attended;
  final int held;
  final double percent;
  const _SubjectReportRow({
    required this.name,
    required this.attended,
    required this.held,
    required this.percent,
  });
}

pw.Widget _kv(String label, String value, {PdfColor? color}) {
  final muted = const PdfColor.fromInt(0xFF6B6B7A);
  return pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 8,
            color: muted,
            letterSpacing: 0.6,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: color ?? PdfColors.black,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _th(String text, {pw.TextAlign align = pw.TextAlign.left}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: const PdfColor.fromInt(0xFF6750A4),
      ),
    ),
  );
}

pw.Widget _td(
  String text, {
  pw.TextAlign align = pw.TextAlign.left,
  PdfColor? color,
  bool bold = false,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 10,
        color: color ?? PdfColors.black,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );
}

