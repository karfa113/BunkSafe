import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class StorageService {
  static const _kRoutine = 'routine_v1';
  static const _kAttendance = 'attendance_v1';
  static const _kThreshold = 'threshold_v1';
  static const _kSubjects = 'subjects_v1';
  static const _kExtras = 'extras_v1';
  static const _kEca = 'eca_v1';
  static const _kHolidays = 'holidays_v1';
  static const _kImportedSubjects = 'imported_subjects_v1';
  static const _kExcludedSubjects = 'excluded_subjects_v1';
  static const _kTourSeen = 'tour_seen_v1';
  static const _kRemindersEnabled = 'reminders_enabled_v1';
  static const _kReminderMinutes = 'reminder_minutes_v1';
  static const _kWarnedSubjects = 'warned_subjects_v1';

  final SharedPreferences prefs;
  StorageService(this.prefs);

  static Future<StorageService> create() async {
    final p = await SharedPreferences.getInstance();
    return StorageService(p);
  }

  List<ClassItem> loadRoutine() {
    final raw = prefs.getString(_kRoutine);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => ClassItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRoutine(List<ClassItem> routine) async {
    final s = jsonEncode(routine.map((e) => e.toJson()).toList());
    await prefs.setString(_kRoutine, s);
  }

  // attendance key: yyyy-MM-dd|classId -> status code
  Map<String, AttendanceStatus> loadAttendance() {
    final raw = prefs.getString(_kAttendance);
    if (raw == null || raw.isEmpty) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map.map(
      (k, v) => MapEntry(k, AttendanceStatusX.fromCode(v as String)),
    );
  }

  Future<void> saveAttendance(Map<String, AttendanceStatus> records) async {
    final m = records.map((k, v) => MapEntry(k, v.code));
    await prefs.setString(_kAttendance, jsonEncode(m));
  }

  double loadThreshold() => prefs.getDouble(_kThreshold) ?? 75.0;
  Future<void> saveThreshold(double v) async =>
      prefs.setDouble(_kThreshold, v);

  int loadEca() => prefs.getInt(_kEca) ?? 0;
  Future<void> saveEca(int v) async => prefs.setInt(_kEca, v);

  bool loadTourSeen() => prefs.getBool(_kTourSeen) ?? false;
  Future<void> saveTourSeen(bool seen) async =>
      prefs.setBool(_kTourSeen, seen);

  bool loadRemindersEnabled() => prefs.getBool(_kRemindersEnabled) ?? true;
  Future<void> saveRemindersEnabled(bool v) async =>
      prefs.setBool(_kRemindersEnabled, v);

  /// Reminder time as minutes since midnight (default 18:00).
  int loadReminderMinutes() => prefs.getInt(_kReminderMinutes) ?? 18 * 60;
  Future<void> saveReminderMinutes(int v) async =>
      prefs.setInt(_kReminderMinutes, v);

  /// Subjects already warned about being below target, so the warning fires
  /// once per drop instead of on every change.
  Set<String> loadWarnedSubjects() {
    final raw = prefs.getString(_kWarnedSubjects);
    if (raw == null || raw.isEmpty) return {};
    final list = jsonDecode(raw) as List;
    return list.map((e) => (e as String).toLowerCase()).toSet();
  }

  Future<void> saveWarnedSubjects(Set<String> names) async {
    await prefs.setString(_kWarnedSubjects, jsonEncode(names.toList()));
  }

  List<Subject> loadSubjects() {
    final raw = prefs.getString(_kSubjects);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list.map<Subject>((e) {
      if (e is String) {
        // Legacy migration: bare strings → Subject with hashed default color.
        return Subject(
          name: e,
          colorValue: _legacyDefaultColor(e),
          teacher: '',
        );
      }
      return Subject.fromJson(e as Map<String, dynamic>);
    }).toList();
  }

  Future<void> saveSubjects(List<Subject> subjects) async {
    await prefs.setString(
      _kSubjects,
      jsonEncode(subjects.map((s) => s.toJson()).toList()),
    );
  }

  // Stable default color for legacy subjects (matches AppTheme palette).
  static int _legacyDefaultColor(String name) {
    const palette = <int>[
      0xFFEF476F,
      0xFFFFD166,
      0xFF06D6A0,
      0xFF118AB2,
      0xFF8338EC,
      0xFFFF7A45,
      0xFF26A69A,
      0xFFEC407A,
    ];
    final idx = name.hashCode.abs() % palette.length;
    return palette[idx];
  }

  List<ExtraClass> loadExtras() {
    final raw = prefs.getString(_kExtras);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => ExtraClass.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExtras(List<ExtraClass> extras) async {
    final s = jsonEncode(extras.map((e) => e.toJson()).toList());
    await prefs.setString(_kExtras, s);
  }

  List<Holiday> loadHolidays() {
    final raw = prefs.getString(_kHolidays);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Holiday.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHolidays(List<Holiday> holidays) async {
    final s = jsonEncode(holidays.map((h) => h.toJson()).toList());
    await prefs.setString(_kHolidays, s);
  }

  /// Class id → subject for marks restored from a CSV whose classes no longer
  /// exist. Keeps per-subject stats correct after a reinstall.
  Map<String, String> loadImportedSubjects() {
    final raw = prefs.getString(_kImportedSubjects);
    if (raw == null || raw.isEmpty) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map.map((k, v) => MapEntry(k, v as String));
  }

  Future<void> saveImportedSubjects(Map<String, String> subjects) async {
    await prefs.setString(_kImportedSubjects, jsonEncode(subjects));
  }

  /// Subjects unchecked on the Stats page: kept in the app but left out of
  /// the overall attendance maths.
  Set<String> loadExcludedSubjects() {
    final raw = prefs.getString(_kExcludedSubjects);
    if (raw == null || raw.isEmpty) return {};
    final list = jsonDecode(raw) as List;
    return list.map((e) => (e as String).toLowerCase()).toSet();
  }

  Future<void> saveExcludedSubjects(Set<String> names) async {
    await prefs.setString(_kExcludedSubjects, jsonEncode(names.toList()));
  }

  Future<void> clearAll() async {
    await prefs.clear();
  }
}
