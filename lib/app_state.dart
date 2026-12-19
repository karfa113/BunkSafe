import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models.dart';
import 'services/csv_io.dart';
import 'services/notification_service.dart';
import 'storage.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;

  List<ClassItem> _routine = [];
  Map<String, AttendanceStatus> _records = {};
  double _threshold = 75;
  List<Subject> _subjects = [];
  List<ExtraClass> _extras = [];
  List<Holiday> _holidays = [];
  Map<String, String> _importedSubjects = {};
  Set<String> _excludedSubjects = {};
  Set<String> _holidayDateCache = {};
  int _ecaCount = 0;
  bool _tourSeen = false;
  bool _remindersEnabled = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);
  Set<String> _warnedSubjects = {};

  AppState(this.storage) {
    _routine = storage.loadRoutine();
    _records = storage.loadAttendance();
    _threshold = storage.loadThreshold();
    _subjects = storage.loadSubjects();
    _extras = storage.loadExtras();
    _holidays = storage.loadHolidays();
    _importedSubjects = storage.loadImportedSubjects();
    _excludedSubjects = storage.loadExcludedSubjects();
    _rebuildHolidayCache();
    _ecaCount = storage.loadEca();
    _tourSeen = storage.loadTourSeen();
    _remindersEnabled = storage.loadRemindersEnabled();
    final reminderMinutes = storage.loadReminderMinutes();
    _reminderTime = TimeOfDay(
      hour: reminderMinutes ~/ 60,
      minute: reminderMinutes % 60,
    );
    _warnedSubjects = storage.loadWarnedSubjects();
    // One-time migration: pull subjects from existing routine/extras into the
    // saved subjects list, so they survive class deletions.
    var migrated = false;
    void seed(String name) {
      final s = name.trim();
      if (s.isEmpty) return;
      if (_subjects.any((e) => e.name.toLowerCase() == s.toLowerCase())) return;
      _subjects.add(Subject(name: s, colorValue: _defaultColorFor(s)));
      migrated = true;
    }
    for (final c in _routine) {
      seed(c.subject);
    }
    for (final e in _extras) {
      seed(e.subject);
    }
    if (migrated) {
      storage.saveSubjects(_subjects);
    }
    // Fire-and-forget: arm today's reminder based on current state.
    _refreshTodayReminder();
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    // Re-arm the "classes left unmarked" reminder after any change.
    _refreshTodayReminder();
    // Warn once if a subject just dropped below its target.
    _refreshWarnings();
  }

  /// Re-evaluates today's reminder (called when the app returns to front).
  void refreshReminder() => _refreshTodayReminder();

  void _refreshTodayReminder() {
    NotificationService.instance.rescheduleReminder(
      enabled: _remindersEnabled,
      time: _reminderTime,
      unmarkedCount: unmarkedClassesToday(),
    );
  }

  /// Today's routine + extra classes that still have no mark.
  int unmarkedClassesToday() {
    final today = DateUtils.dateOnly(DateTime.now());
    if (holidayFor(today) != null) return 0;
    final ids = <String>{
      ...classesForWeekday(today.weekday).map((c) => c.id),
      ...extrasForDate(today).map((e) => e.id),
    };
    var count = 0;
    for (final id in ids) {
      if (statusFor(today, id) == AttendanceStatus.none) count++;
    }
    return count;
  }

  bool get remindersEnabled => _remindersEnabled;
  TimeOfDay get reminderTime => _reminderTime;

  /// True when a below-target warning is currently active for [subject].
  bool hasActiveWarning(String subject) =>
      _warnedSubjects.contains(subject.trim().toLowerCase());

  /// Warns once when a subject drops below its target, re-arms after it
  /// recovers, and clears the warning when nothing is below target anymore.
  void _refreshWarnings() {
    final below = <({String subject, double percent, double target})>[];
    final belowNames = <String>{};
    final seen = <String>{};
    for (final name in _trackedSubjectNames()) {
      final key = name.trim().toLowerCase();
      if (!seen.add(key)) continue;
      final (_, held) = statsForSubject(name);
      if (held == 0) continue;
      final pct = subjectPercent(name);
      final target = effectiveThreshold(name);
      if (pct >= target) continue;
      belowNames.add(key);
      if (!_warnedSubjects.contains(key)) {
        below.add((subject: name, percent: pct, target: target));
      }
    }

    final recovered = _warnedSubjects.difference(belowNames);
    if (recovered.isNotEmpty) _warnedSubjects.removeAll(recovered);
    if (below.isNotEmpty) {
      _warnedSubjects.addAll(below.map((b) => b.subject.toLowerCase()));
      NotificationService.instance.showAttendanceWarning(subjects: below);
    } else if (belowNames.isEmpty && recovered.isNotEmpty) {
      NotificationService.instance.cancelAttendanceWarning();
    }
    if (recovered.isNotEmpty || below.isNotEmpty) {
      storage.saveWarnedSubjects(_warnedSubjects);
    }
  }

  Set<String> _trackedSubjectNames() {
    final set = <String>{};
    void add(String name) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty) set.add(trimmed);
    }

    for (final s in _subjects) {
      add(s.name);
    }
    for (final c in _routine) {
      add(c.subject);
    }
    for (final e in _extras) {
      add(e.subject);
    }
    for (final s in _importedSubjects.values) {
      add(s);
    }
    return set;
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    if (_remindersEnabled == enabled) return;
    _remindersEnabled = enabled;
    await storage.saveRemindersEnabled(enabled);
    notifyListeners();
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderTime = time;
    await storage.saveReminderMinutes(time.hour * 60 + time.minute);
    notifyListeners();
  }

  List<ClassItem> get routine => List.unmodifiable(_routine);
  Map<String, AttendanceStatus> get records => Map.unmodifiable(_records);
  double get threshold => _threshold;
  List<ExtraClass> get extras => List.unmodifiable(_extras);
  List<Holiday> get holidays {
    final list = [..._holidays]..sort((a, b) => a.start.compareTo(b.start));
    return List.unmodifiable(list);
  }
  int get ecaCount => _ecaCount;
  bool get tourSeen => _tourSeen;

  Future<void> completeTour() async {
    if (_tourSeen) return;
    _tourSeen = true;
    await storage.saveTourSeen(true);
    notifyListeners();
  }

  Future<void> replayTour() async {
    _tourSeen = false;
    await storage.saveTourSeen(false);
    notifyListeners();
  }

  void _rebuildHolidayCache() {
    final set = <String>{};
    for (final h in _holidays) {
      var d = DateTime(h.start.year, h.start.month, h.start.day);
      final end = DateTime(h.end.year, h.end.month, h.end.day);
      while (!d.isAfter(end)) {
        set.add(DateFormat('yyyy-MM-dd').format(d));
        d = d.add(const Duration(days: 1));
      }
    }
    _holidayDateCache = set;
  }

  bool isHolidayDate(DateTime date) {
    return _holidayDateCache.contains(DateFormat('yyyy-MM-dd').format(date));
  }

  Holiday? holidayFor(DateTime date) {
    for (final h in _holidays) {
      if (h.contains(date)) return h;
    }
    return null;
  }

  Future<void> addHoliday({
    required DateTime start,
    required DateTime end,
    String label = '',
  }) async {
    final s = DateTime(start.year, start.month, start.day);
    final e0 = DateTime(end.year, end.month, end.day);
    final e = e0.isBefore(s) ? s : e0;
    _holidays.add(Holiday(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: s,
      end: e,
      label: label.trim(),
    ));
    _rebuildHolidayCache();
    await storage.saveHolidays(_holidays);
    notifyListeners();
  }

  Future<void> deleteHoliday(String id) async {
    _holidays.removeWhere((h) => h.id == id);
    _rebuildHolidayCache();
    await storage.saveHolidays(_holidays);
    notifyListeners();
  }

  List<Subject> get subjects {
    final list = [..._subjects]..sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(list);
  }

  Subject? findSubject(String name) {
    for (final s in _subjects) {
      if (s.name.toLowerCase() == name.toLowerCase()) return s;
    }
    return null;
  }

  /// Whether [name] counts toward the overall attendance figure.
  bool isSubjectIncluded(String name) =>
      !_excludedSubjects.contains(name.trim().toLowerCase());

  Future<void> setSubjectIncluded(String name, bool included) async {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return;
    final changed = included
        ? _excludedSubjects.remove(key)
        : _excludedSubjects.add(key);
    if (!changed) return;
    await storage.saveExcludedSubjects(_excludedSubjects);
    notifyListeners();
  }

  Color colorForSubject(String name) => kSubjectAccent;

  int _defaultColorFor(String name) => kSubjectAccent.toARGB32();

  // ------- Routine -------
  List<ClassItem> classesForWeekday(int weekday) {
    return _routine.where((c) => c.weekday == weekday).toList();
  }

  Future<void> addClass(ClassItem c) async {
    _routine.add(c);
    final s = c.subject.trim();
    if (s.isNotEmpty &&
        !_subjects.any((e) => e.name.toLowerCase() == s.toLowerCase())) {
      _subjects.add(Subject(name: s, colorValue: _defaultColorFor(s)));
      await storage.saveSubjects(_subjects);
    }
    await storage.saveRoutine(_routine);
    notifyListeners();
  }

  Future<void> updateClass(ClassItem c) async {
    final idx = _routine.indexWhere((x) => x.id == c.id);
    if (idx < 0) return;
    _routine[idx] = c;
    await storage.saveRoutine(_routine);
    notifyListeners();
  }

  Future<void> deleteClass(String id) async {
    _routine.removeWhere((x) => x.id == id);
    _records.removeWhere((k, _) => k.endsWith('|$id'));
    await storage.saveRoutine(_routine);
    await storage.saveAttendance(_records);
    notifyListeners();
  }

  /// Reorder a class within its weekday. `oldIndex` and `newIndex` are
  /// positions in the filtered list returned by [classesForWeekday], using the
  /// `ReorderableListView.onReorderItem` convention where `newIndex` is the
  /// final destination after the item is removed (no extra adjustment needed).
  Future<void> reorderClassesForDay(
    int weekday,
    int oldIndex,
    int newIndex,
  ) async {
    final dayClasses =
        _routine.where((c) => c.weekday == weekday).toList(growable: true);
    if (oldIndex < 0 || oldIndex >= dayClasses.length) return;
    if (newIndex < 0) newIndex = 0;
    if (newIndex >= dayClasses.length) newIndex = dayClasses.length - 1;
    if (newIndex == oldIndex) return;
    final moved = dayClasses.removeAt(oldIndex);
    dayClasses.insert(newIndex, moved);
    // Stitch the reordered weekday entries back into _routine in place, keeping
    // all other days' entries at their original positions.
    final iter = dayClasses.iterator;
    final next = <ClassItem>[];
    for (final c in _routine) {
      if (c.weekday == weekday) {
        iter.moveNext();
        next.add(iter.current);
      } else {
        next.add(c);
      }
    }
    _routine = next;
    await storage.saveRoutine(_routine);
    notifyListeners();
  }

  // ------- Attendance -------
  static String keyFor(DateTime date, String classId) {
    final d = DateFormat('yyyy-MM-dd').format(date);
    return '$d|$classId';
  }

  AttendanceStatus statusFor(DateTime date, String classId) {
    return _records[keyFor(date, classId)] ?? AttendanceStatus.none;
  }

  Future<void> setStatus(
      DateTime date, String classId, AttendanceStatus s) async {
    final k = keyFor(date, classId);
    if (s == AttendanceStatus.none) {
      _records.remove(k);
    } else {
      _records[k] = s;
    }
    await storage.saveAttendance(_records);
    _refreshTodayReminder();
    notifyListeners();
  }

  /// Bulk-mark every class id for the given date with the given status.
  Future<void> setStatusForAll(
    DateTime date,
    Iterable<String> classIds,
    AttendanceStatus s,
  ) async {
    for (final id in classIds) {
      final k = keyFor(date, id);
      if (s == AttendanceStatus.none) {
        _records.remove(k);
      } else {
        _records[k] = s;
      }
    }
    await storage.saveAttendance(_records);
    _refreshTodayReminder();
    notifyListeners();
  }

  /// Wipe every attendance mark in a single write. Routine, subjects, and
  /// settings are preserved.
  Future<void> clearAttendance() async {
    if (_records.isEmpty) return;
    _records = {};
    await storage.saveAttendance(_records);
    _refreshTodayReminder();
    notifyListeners();
  }

  /// Apply [status] to every routine class on each of [dates] (date parts
  /// only). Holiday dates are skipped. Returns `(daysProcessed, marks)`.
  Future<(int, int)> bulkSetForDates(
    Iterable<DateTime> dates,
    AttendanceStatus status,
  ) async {
    int days = 0;
    int marks = 0;
    final seen = <String>{};
    for (final raw in dates) {
      final d = DateTime(raw.year, raw.month, raw.day);
      final key = DateFormat('yyyy-MM-dd').format(d);
      if (!seen.add(key)) continue;
      if (isHolidayDate(d)) continue;
      final ids = _routine
          .where((c) => c.weekday == d.weekday)
          .map((c) => c.id)
          .toList();
      if (ids.isEmpty) continue;
      for (final id in ids) {
        final k = keyFor(d, id);
        if (status == AttendanceStatus.none) {
          _records.remove(k);
        } else {
          _records[k] = status;
        }
      }
      days++;
      marks += ids.length;
    }
    if (marks > 0) {
      await storage.saveAttendance(_records);
      _refreshTodayReminder();
      notifyListeners();
    }
    return (days, marks);
  }

  // ------- CSV export / import -------

  /// Attendance marks as spreadsheet-friendly CSV:
  /// `date,subject,class_id,status`.
  String exportAttendanceCsv() {
    final subjectsById = _allClassSubjects();
    final entries = _records.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final buffer = StringBuffer('date,subject,class_id,status\n');
    for (final entry in entries) {
      final parts = entry.key.split('|');
      if (parts.length < 2) continue;
      final date = parts.first;
      final id = parts.sublist(1).join('|');
      buffer.writeln([
        csvEscape(date),
        csvEscape(subjectsById[id] ?? ''),
        csvEscape(id),
        csvEscape(entry.value.code),
      ].join(','));
    }
    return buffer.toString();
  }

  /// Merges marks from a CSV. Accepts the canonical export format as well as
  /// spreadsheet variants: BOM, `;`/tab delimiters, reordered or missing
  /// columns, several date formats and word statuses.
  ///
  /// Rows are matched to a class by `class_id` when it still exists, otherwise
  /// by subject + weekday (routine) or subject + date (extra class). Returns
  /// `(applied, skipped)`.
  Future<(int, int)> importAttendanceCsv(String text) async {
    final lines = stripBom(text)
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return (0, 0);

    final delimiter = detectDelimiter(lines.first);
    final header = parseCsvLine(lines.first, delimiter: delimiter)
        .map((c) => c.trim().toLowerCase())
        .toList();

    var dateCol = 0;
    var subjectCol = 1;
    var idCol = 2;
    var statusCol = 3;
    var start = 0;
    var sawId = false;
    for (var i = 0; i < header.length; i++) {
      switch (header[i]) {
        case 'date':
          dateCol = i;
          start = 1;
        case 'subject':
          subjectCol = i;
          start = 1;
        case 'class_id':
        case 'classid':
        case 'id':
          idCol = i;
          sawId = true;
          start = 1;
        case 'status':
          statusCol = i;
          start = 1;
      }
    }
    if (start == 0 && parseCsvLine(lines.first, delimiter: delimiter).length <= 3) {
      // Bare `date,subject,status` file.
      idCol = -1;
      statusCol = 2;
    }
    if (!sawId && idCol == statusCol) idCol = -1;

    final classById = _allClassSubjects();
    final routineBySubjectDay = <String, List<String>>{};
    for (final c in _routine) {
      routineBySubjectDay
          .putIfAbsent('${c.subject.toLowerCase()}|${c.weekday}', () => [])
          .add(c.id);
    }

    var applied = 0;
    var skipped = 0;
    var importedChanged = false;
    var subjectsChanged = false;
    for (var i = start; i < lines.length; i++) {
      final cells = parseCsvLine(lines[i], delimiter: delimiter);
      String cell(int col) =>
          (col >= 0 && col < cells.length) ? cells[col] : '';

      final date = parseCsvDate(cell(dateCol));
      final status = _statusFromCsv(cell(statusCol));
      final rawId = cell(idCol).trim();
      final subject = cell(subjectCol).trim();
      if (date == null || status == null) {
        skipped++;
        continue;
      }

      String? id;
      if (rawId.isNotEmpty && classById.containsKey(rawId)) {
        id = rawId;
      } else if (subject.isNotEmpty) {
        final routineIds =
            routineBySubjectDay['${subject.toLowerCase()}|${date.weekday}'];
        if (routineIds != null && routineIds.length == 1) {
          id = routineIds.first;
        } else {
          final extras = _extras
              .where((e) =>
                  e.subject.toLowerCase() == subject.toLowerCase() &&
                  DateUtils.isSameDay(e.date, date))
              .toList();
          if (extras.length == 1) {
            id = extras.first.id;
          } else if (rawId.isNotEmpty) {
            // Restore history even when the class no longer exists.
            id = rawId;
            if (_importedSubjects[rawId] != subject) {
              _importedSubjects[rawId] = subject;
              importedChanged = true;
            }
          } else {
            final synthetic =
                'imp_${subject.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}';
            id = synthetic;
            if (_importedSubjects[synthetic] != subject) {
              _importedSubjects[synthetic] = subject;
              importedChanged = true;
            }
          }
        }
      }
      if (id == null) {
        skipped++;
        continue;
      }

      final key = keyFor(date, id);
      if (status == AttendanceStatus.none) {
        _records.remove(key);
      } else {
        _records[key] = status;
      }
      applied++;

      // Make sure the subject exists in the saved list too, so the routine
      // editor and other pickers recognize subjects that only came from a CSV.
      if (subject.isNotEmpty &&
          !_subjects.any(
              (s) => s.name.toLowerCase() == subject.toLowerCase())) {
        _subjects.add(Subject(
          name: subject,
          colorValue: _defaultColorFor(subject),
        ));
        subjectsChanged = true;
      }
    }

    if (subjectsChanged) {
      await storage.saveSubjects(_subjects);
    }
    if (importedChanged) {
      await storage.saveImportedSubjects(_importedSubjects);
    }
    if (applied > 0) {
      await storage.saveAttendance(_records);
      _refreshTodayReminder();
      notifyListeners();
    }
    return (applied, skipped);
  }

  AttendanceStatus? _statusFromCsv(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'p':
      case 'present':
      case 'attended':
        return AttendanceStatus.present;
      case 'a':
      case 'absent':
      case 'missed':
        return AttendanceStatus.absent;
      case 'o':
      case 'off':
      case 'excused':
        return AttendanceStatus.off;
      case '':
      case '-':
      case 'none':
      case 'unmarked':
        return AttendanceStatus.none;
    }
    return null;
  }

  // ------- Stats -------
  Map<String, String> _allClassSubjects() {
    final map = <String, String>{..._importedSubjects};
    for (final c in _routine) {
      map[c.id] = c.subject;
    }
    for (final e in _extras) {
      map[e.id] = e.subject;
    }
    return map;
  }

  (int, int) statsForSubject(String subject) {
    int p = 0;
    int t = 0;
    final subjects = _allClassSubjects();
    final ids = subjects.entries
        .where((e) => e.value.toLowerCase() == subject.toLowerCase())
        .map((e) => e.key)
        .toSet();
    for (final entry in _records.entries) {
      final parts = entry.key.split('|');
      if (parts.length < 2) continue;
      if (_holidayDateCache.contains(parts.first)) continue;
      final classId = parts.last;
      if (!ids.contains(classId)) continue;
      switch (entry.value) {
        case AttendanceStatus.present:
          p++;
          t++;
          break;
        case AttendanceStatus.absent:
          t++;
          break;
        case AttendanceStatus.off:
        case AttendanceStatus.none:
          break;
      }
    }
    final s = findSubject(subject);
    if (s != null) {
      p += s.priorPresent;
      t += s.priorHeld;
    }
    return (p, t);
  }

  (int, int) overallStats() {
    int p = 0;
    int t = 0;
    final subjectById = _allClassSubjects();
    for (final entry in _records.entries) {
      final parts = entry.key.split('|');
      if (parts.isEmpty) continue;
      if (_holidayDateCache.contains(parts.first)) continue;
      final subject = subjectById[parts.last];
      if (subject != null && !isSubjectIncluded(subject)) continue;
      final v = entry.value;
      if (v == AttendanceStatus.present) {
        p++;
        t++;
      } else if (v == AttendanceStatus.absent) {
        t++;
      }
    }
    for (final s in _subjects) {
      if (!isSubjectIncluded(s.name)) continue;
      p += s.priorPresent;
      t += s.priorHeld;
    }
    // Each ECA counts as one attended class, but does not add to classes held.
    // Cap attended at held so the overall percentage can never exceed 100%.
    p += _ecaCount;
    if (p > t) p = t;
    return (p, t);
  }

  double overallPercent() {
    final (p, t) = overallStats();
    if (t == 0) return 0;
    return (p / t) * 100;
  }

  double subjectPercent(String subject) {
    final (p, t) = statsForSubject(subject);
    if (t == 0) return 0;
    return (p / t) * 100;
  }

  /// Returns the per-subject target threshold (% as 50..100). Falls back to
  /// the global threshold when the subject has no override or the subject
  /// isn't known.
  double effectiveThreshold(String subject) {
    final s = findSubject(subject);
    final c = s?.customThreshold;
    if (c == null) return _threshold;
    return c.toDouble();
  }


  List<String> uniqueSubjects() {
    final set = <String>{};
    for (final c in _routine) {
      set.add(c.subject);
    }
    for (final e in _extras) {
      set.add(e.subject);
    }
    set.addAll(_importedSubjects.values);
    final list = set.toList()..sort();
    return list;
  }

  /// Counts only raw Present/Absent marks (no ECA boost).
  (int, int) _rawHeldStats() {
    int p = 0;
    int t = 0;
    final subjectById = _allClassSubjects();
    for (final entry in _records.entries) {
      final parts = entry.key.split('|');
      if (parts.isEmpty) continue;
      if (_holidayDateCache.contains(parts.first)) continue;
      final subject = subjectById[parts.last];
      if (subject != null && !isSubjectIncluded(subject)) continue;
      final v = entry.value;
      if (v == AttendanceStatus.present) {
        p++;
        t++;
      } else if (v == AttendanceStatus.absent) {
        t++;
      }
    }
    for (final s in _subjects) {
      if (!isSubjectIncluded(s.name)) continue;
      p += s.priorPresent;
      t += s.priorHeld;
    }
    return (p, t);
  }

  int safeBunkCount() {
    if (overallPercent() < _threshold) return -1;
    final (rawP, rawT) = _rawHeldStats();
    int n = 0;
    int t = rawT;
    while (true) {
      t++;
      int p = rawP + _ecaCount;
      if (p > t) p = t;
      final pct = (p / t) * 100;
      if (pct < _threshold) break;
      n++;
      if (n > 999) break;
    }
    return n;
  }

  int classesToReachThreshold() {
    if (overallPercent() >= _threshold) return 0;
    var (rawP, rawT) = _rawHeldStats();
    int n = 0;
    while (true) {
      rawP++;
      rawT++;
      n++;
      int p = rawP + _ecaCount;
      if (p > rawT) p = rawT;
      final pct = (p / rawT) * 100;
      if (pct >= _threshold) return n;
      if (n > 9999) return n;
    }
  }

  // ------- Settings -------
  Future<void> setThreshold(double v) async {
    _threshold = v;
    await storage.saveThreshold(v);
    notifyListeners();
  }

  Future<void> setEcaCount(int v) async {
    final next = v < 0 ? 0 : (v > 100 ? 100 : v);
    if (next == _ecaCount) return;
    _ecaCount = next;
    await storage.saveEca(_ecaCount);
    notifyListeners();
  }

  Future<void> factoryReset() async {
    _routine = [];
    _records = {};
    _subjects = [];
    _extras = [];
    _holidays = [];
    _holidayDateCache = {};
    _importedSubjects = {};
    _excludedSubjects = {};
    _threshold = 75;
    _ecaCount = 0;
    _tourSeen = false;
    _remindersEnabled = true;
    _reminderTime = const TimeOfDay(hour: 18, minute: 0);
    _warnedSubjects = {};
    await storage.clearAll();
    _refreshTodayReminder();
    notifyListeners();
  }

  // ------- Subjects -------
  Future<bool> addSubject(
    String name, {
    int? colorValue,
    String teacher = '',
    int priorPresent = 0,
    int priorAbsent = 0,
    int? customThreshold,
  }) async {
    final n = name.trim();
    if (n.isEmpty) return false;
    if (_subjects.any((s) => s.name.toLowerCase() == n.toLowerCase())) {
      return false;
    }
    _subjects.add(Subject(
      name: n,
      colorValue: colorValue ?? _defaultColorFor(n),
      teacher: teacher.trim(),
      priorPresent: priorPresent < 0 ? 0 : priorPresent,
      priorAbsent: priorAbsent < 0 ? 0 : priorAbsent,
      customThreshold: customThreshold,
    ));
    await storage.saveSubjects(_subjects);
    notifyListeners();
    return true;
  }

  Future<void> updateSubject(
    String oldName, {
    String? newName,
    int? colorValue,
    String? teacher,
    int? priorPresent,
    int? priorAbsent,
    int? customThreshold,
    bool clearCustomThreshold = false,
  }) async {
    final idx = _subjects
        .indexWhere((s) => s.name.toLowerCase() == oldName.toLowerCase());
    if (idx < 0) return;
    final old = _subjects[idx];
    final newNameTrim = (newName ?? old.name).trim();
    if (newNameTrim.isEmpty) return;
    // If renaming to a name that collides with another subject, refuse.
    if (newNameTrim.toLowerCase() != old.name.toLowerCase() &&
        _subjects.any((s) =>
            s.name.toLowerCase() == newNameTrim.toLowerCase())) {
      return;
    }
    final replacement = Subject(
      name: newNameTrim,
      colorValue: colorValue ?? old.colorValue,
      teacher: (teacher ?? old.teacher).trim(),
      priorPresent: (priorPresent ?? old.priorPresent) < 0
          ? 0
          : (priorPresent ?? old.priorPresent),
      priorAbsent: (priorAbsent ?? old.priorAbsent) < 0
          ? 0
          : (priorAbsent ?? old.priorAbsent),
      customThreshold: clearCustomThreshold
          ? null
          : (customThreshold ?? old.customThreshold),
    );
    _subjects[idx] = replacement;
    // Cascade rename across routine + extras.
    if (newNameTrim.toLowerCase() != old.name.toLowerCase()) {
      for (final c in _routine) {
        if (c.subject.toLowerCase() == old.name.toLowerCase()) {
          c.subject = newNameTrim;
        }
      }
      for (final e in _extras) {
        if (e.subject.toLowerCase() == old.name.toLowerCase()) {
          e.subject = newNameTrim;
        }
      }
      await storage.saveRoutine(_routine);
      await storage.saveExtras(_extras);
    }
    await storage.saveSubjects(_subjects);
    notifyListeners();
  }

  Future<void> deleteSubject(String name) async {
    _subjects.removeWhere((s) => s.name.toLowerCase() == name.toLowerCase());
    
    final removedIds = <String>{};
    
    _routine.removeWhere((c) {
      if (c.subject.toLowerCase() == name.toLowerCase()) {
        removedIds.add(c.id);
        return true;
      }
      return false;
    });
    
    _extras.removeWhere((e) {
      if (e.subject.toLowerCase() == name.toLowerCase()) {
        removedIds.add(e.id);
        return true;
      }
      return false;
    });
    
    if (removedIds.isNotEmpty) {
      _records.removeWhere((k, _) {
        final classId = k.split('|').last;
        return removedIds.contains(classId);
      });
      await storage.saveAttendance(_records);
    }
    
    await storage.saveSubjects(_subjects);
    await storage.saveRoutine(_routine);
    await storage.saveExtras(_extras);
    notifyListeners();
  }

  // ------- Extra (ad-hoc) classes -------
  List<ExtraClass> extrasForDate(DateTime date) {
    final list = _extras
        .where((e) => DateUtils.isSameDay(e.date, date))
        .toList()
      ..sort((a, b) =>
          timeToMinutes(a.start).compareTo(timeToMinutes(b.start)));
    return list;
  }

  Future<void> addExtraClass(ExtraClass e) async {
    _extras.add(e);
    final s = e.subject.trim();
    if (s.isNotEmpty &&
        !_subjects.any((x) => x.name.toLowerCase() == s.toLowerCase())) {
      _subjects.add(Subject(name: s, colorValue: _defaultColorFor(s)));
      await storage.saveSubjects(_subjects);
    }
    await storage.saveExtras(_extras);
    notifyListeners();
  }

  Future<void> deleteExtraClass(String id) async {
    _extras.removeWhere((e) => e.id == id);
    _records.removeWhere((k, _) => k.endsWith('|$id'));
    await storage.saveExtras(_extras);
    await storage.saveAttendance(_records);
    notifyListeners();
  }
}
