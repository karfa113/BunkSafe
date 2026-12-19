import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bunksafe/app_state.dart';
import 'package:bunksafe/models.dart';
import 'package:bunksafe/screens/home_screen.dart';
import 'package:bunksafe/screens/settings_screen.dart';
import 'package:bunksafe/screens/splash_screen.dart';
import 'package:bunksafe/screens/stats_screen.dart';
import 'package:bunksafe/storage.dart';
import 'package:bunksafe/theme.dart';
import 'package:bunksafe/widgets/add_subject_sheet.dart';
import 'package:bunksafe/widgets/logo.dart';
import 'package:bunksafe/widgets/sticker.dart';

Future<AppState> _seeded() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await StorageService.create();
  final state = AppState(storage);
  await state.addSubject('Mathematics', teacher: 'Dr. Rao');
  await state.addSubject('Physics', teacher: 'Ms. Iyer');
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, now.day);
  await state.addClass(ClassItem(
    id: 'c1',
    subject: 'Mathematics',
    start: const TimeOfDay(hour: 9, minute: 0),
    end: const TimeOfDay(hour: 10, minute: 0),
    weekday: now.weekday,
    colorValue: kSubjectAccent.toARGB32(),
  ));
  await state.setStatus(day, 'c1', AttendanceStatus.present);
  await state.completeTour();
  return state;
}

Future<void> _pumpApp(
  WidgetTester tester,
  AppState state, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.sticker(),
        scrollBehavior: const AppScrollBehavior(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const HomeScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets('every tab renders at phone size', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    expect(find.text('TODAY'), findsOneWidget);

    for (final tab in ['Routine', 'Calendar', 'Stats', 'Settings']) {
      await _openTab(tester, tab);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('every tab survives a small phone and large text',
      (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state,
        size: const Size(320, 568), textScale: 1.3);
    for (final tab in ['Routine', 'Calendar', 'Stats', 'Settings']) {
      await _openTab(tester, tab);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab switch keeps screens mounted', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Stats');
    // IndexedStack keeps every tab alive: Today content still in the tree.
    expect(find.text('TODAY', skipOffstage: false), findsOneWidget);
    expect(find.byType(StatsScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets('marking a class updates attendance', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await tester.tap(find.text('Absent').first);
    await tester.pump();
    final now = DateTime.now();
    expect(state.statusFor(now, 'c1'), AttendanceStatus.absent);
  });

  testWidgets('bulk mark sheet applies to every class', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await tester.tap(find.byTooltip('Bulk mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Missed'), findsOneWidget);
    await tester.tap(find.text('Missed'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.statusFor(DateTime.now(), 'c1'), AttendanceStatus.absent);
  });

  testWidgets('stats defaults to list view and search filters',
      (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Stats');

    final stats = find.byType(StatsScreen);
    expect(
      find.descendant(of: stats, matching: find.byType(GridView)),
      findsNothing,
    );
    expect(
      find.descendant(of: stats, matching: find.text('Mathematics')),
      findsOneWidget,
    );

    await tester.enterText(
      find.descendant(of: stats, matching: find.byType(TextField)),
      'phys',
    );
    await tester.pump();
    expect(
      find.descendant(of: stats, matching: find.text('Physics')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.text('Mathematics')),
      findsNothing,
    );
  });

  testWidgets('stats grid toggle switches layouts', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Stats');
    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.descendant(
        of: find.byType(StatsScreen),
        matching: find.byType(GridView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('add subject sheet saves a subject end to end',
      (tester) async {
    final state = await _seeded();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.sticker(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: StickerButton(
                  label: 'OPEN',
                  onTap: () => showAddSubjectSheet(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.enterText(find.byType(TextField).first, 'Chemistry');
    await tester.tap(find.text('ADD SUBJECT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.findSubject('Chemistry'), isNotNull);
  });

  testWidgets('calendar multi-select opens a mark sheet for chosen dates',
      (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Calendar');

    await tester.tap(find.byTooltip('Select dates to mark'));
    await tester.pump();

    final grid = find.byType(GridView);
    await tester.tap(find.descendant(of: grid, matching: find.text('10')));
    await tester.pump();
    await tester.tap(find.descendant(of: grid, matching: find.text('17')));
    await tester.pump();

    expect(find.text('2 DAYS'), findsOneWidget);
    await tester.tap(find.text('MARK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('2 selected days'), findsOneWidget);
  });

  testWidgets('settings numeric inputs save threshold and ECA credits',
      (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Settings');

    final fields = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), '80');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(state.threshold, 80);

    await tester.enterText(fields.at(1), '999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(state.ecaCount, 100);
  });

  testWidgets('routine day quick-add opens the editor on that day',
      (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Routine');

    const longDays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final weekday = DateTime.now().weekday;

    // No top-bar add button on Routine; the day rows own the action.
    expect(find.byTooltip('Add class'), findsNothing);

    await tester.tap(find.byTooltip('Add class on ${longDays[weekday - 1]}'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // The day is locked: no weekday picker, just subjects to choose.
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('ADD CLASS'), findsWidgets);
  });

  test('bulkSetForDates marks separate dates and skips holidays', () async {
    final state = await _seeded();
    final now = DateTime.now();
    final d1 = now.subtract(const Duration(days: 7));
    final d2 = now.subtract(const Duration(days: 14));
    await state.addHoliday(start: d2, end: d2, label: 'break');

    final (days, marks) =
        await state.bulkSetForDates([d1, d2], AttendanceStatus.absent);

    expect(days, 1);
    expect(marks, 1);
    expect(state.statusFor(d1, 'c1'), AttendanceStatus.absent);
    expect(state.statusFor(d2, 'c1'), AttendanceStatus.none);
  });

  test('reorderClassesForDay moves a class to the requested position',
      () async {
    final state = await _seeded();
    final wd = DateTime.now().weekday;
    await state.addClass(ClassItem(
      id: 'c2',
      subject: 'Physics',
      start: const TimeOfDay(hour: 11, minute: 0),
      end: const TimeOfDay(hour: 12, minute: 0),
      weekday: wd,
      colorValue: kSubjectAccent.toARGB32(),
    ));

    await state.reorderClassesForDay(wd, 0, 1);

    expect(
      state.classesForWeekday(wd).map((c) => c.subject).toList(),
      ['Physics', 'Mathematics'],
    );
  });

  testWidgets('splash shows the logo and buffering bar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.sticker(),
        home: const SplashScreen(),
      ),
    );
    await tester.pump();
    expect(find.byType(BunkLogo), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  test('CSV export/import round-trips attendance', () async {
    final state = await _seeded();
    final csv = state.exportAttendanceCsv();
    expect(csv, contains('date,subject,class_id,status'));

    await state.clearAttendance();
    expect(state.overallStats().$2, 0);

    final (applied, skipped) = await state.importAttendanceCsv(csv);
    expect(applied, 1);
    expect(skipped, 0);
    expect(state.statusFor(DateTime.now(), 'c1'), AttendanceStatus.present);
  });

  test('CSV import skips only malformed rows', () async {
    final state = await _seeded();
    final (applied, skipped) = await state.importAttendanceCsv(
      'date,subject,class_id,status\n'
      '2026-01-05,Ghost Subject,missing,P\n'
      'not-a-date,Mathematics,c1,A\n'
      '2026-01-05,Mathematics,c1,A\n',
    );
    expect(applied, 2);
    expect(skipped, 1);
    expect(
      state.statusFor(DateTime(2026, 1, 5), 'c1'),
      AttendanceStatus.absent,
    );
    expect(
      state.statusFor(DateTime(2026, 1, 5), 'missing'),
      AttendanceStatus.present,
    );
  });

  test('CSV import restores marks after the routine is gone', () async {
    final state = await _seeded();
    final csv = state.exportAttendanceCsv();
    await state.factoryReset();

    final (applied, skipped) = await state.importAttendanceCsv(csv);
    expect(applied, 1);
    expect(skipped, 0);
    expect(state.statusFor(DateTime.now(), 'c1'), AttendanceStatus.present);
    expect(state.uniqueSubjects(), contains('Mathematics'));
  });

  test('CSV import matches by subject and weekday without ids', () async {
    final state = await _seeded();
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await state.clearAttendance();
    final (applied, skipped) = await state.importAttendanceCsv(
      'date,subject,status\n$date,Mathematics,P\n',
    );
    expect(applied, 1);
    expect(skipped, 0);
    expect(state.statusFor(now, 'c1'), AttendanceStatus.present);
  });

  test('CSV import handles BOM, semicolons and reordered columns',
      () async {
    final state = await _seeded();
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await state.clearAttendance();
    final (applied, skipped) = await state.importAttendanceCsv(
      '\uFEFFstatus;class_id;date;subject\nA;c1;$date;Renamed Subject\n',
    );
    expect(applied, 1);
    expect(skipped, 0);
    expect(state.statusFor(now, 'c1'), AttendanceStatus.absent);
  });

  testWidgets('settings CSV import reads a picked file', (tester) async {
    final state = await _seeded();
    final dir = Directory.systemTemp.createTempSync('bunksafe_csv');
    final file = File('${dir.path}${Platform.pathSeparator}marks.csv')
      ..writeAsStringSync(
        'date,subject,class_id,status\n2026-01-05,Mathematics,c1,A',
      );

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const channel = MethodChannel('bunksafe/csv');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'pickCsv' ? file.path : null,
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      dir.deleteSync(recursive: true);
    });

    try {
      await _pumpApp(tester, state);
      await _openTab(tester, 'Settings');
      await tester.ensureVisible(find.text('Import attendance CSV'));
      await tester.pump();
      await tester.tap(find.text('Import attendance CSV'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        state.statusFor(DateTime(2026, 1, 5), 'c1'),
        AttendanceStatus.absent,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('tour shows on first run and skip is remembered',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final state = AppState(storage);

    await _pumpApp(tester, state);
    expect(find.text('WELCOME TO BUNKSAFE'), findsOneWidget);

    await tester.tap(find.text('SKIP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(state.tourSeen, isTrue);
    expect(find.text('Today'), findsWidgets);
    // A fresh state from the same storage doesn't show it again.
    expect(AppState(storage).tourSeen, isTrue);
  });

  testWidgets('tour advances to the last page and finishes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final state = AppState(storage);
    await _pumpApp(tester, state);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('NEXT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
    expect(find.text('START TRACKING'), findsOneWidget);

    await tester.tap(find.text('START TRACKING'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(state.tourSeen, isTrue);
  });

  test('excluding a subject removes it from overall attendance', () async {
    final state = await _seeded();
    expect(state.overallPercent(), 100);

    await state.setSubjectIncluded('Mathematics', false);
    expect(state.overallStats().$2, 0);
    expect(state.overallPercent(), 0);

    await state.setSubjectIncluded('Mathematics', true);
    expect(state.overallPercent(), 100);
  });

  testWidgets('stats checkbox excludes a subject', (tester) async {
    final state = await _seeded();
    await _pumpApp(tester, state);
    await _openTab(tester, 'Stats');

    final box = find.byKey(const ValueKey('include_Mathematics'));
    await tester.ensureVisible(box);
    await tester.tap(box);
    await tester.pump();

    expect(state.isSubjectIncluded('Mathematics'), isFalse);
  });

  test('unmarkedClassesToday counts unmarked classes only', () async {
    final state = await _seeded();
    // The seeded class is already marked present.
    expect(state.unmarkedClassesToday(), 0);

    final now = DateTime.now();
    await state.addClass(ClassItem(
      id: 'c9',
      subject: 'Physics',
      start: const TimeOfDay(hour: 11, minute: 0),
      end: const TimeOfDay(hour: 12, minute: 0),
      weekday: now.weekday,
      colorValue: kSubjectAccent.toARGB32(),
    ));
    expect(state.unmarkedClassesToday(), 1);

    await state.addHoliday(start: now, end: now);
    expect(state.unmarkedClassesToday(), 0);

    await state.deleteHoliday(state.holidays.first.id);
    await state.setStatus(now, 'c9', AttendanceStatus.absent);
    expect(state.unmarkedClassesToday(), 0);
  });

  test('reminder settings default to 6 PM and persist', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final state = AppState(storage);
    expect(state.remindersEnabled, isTrue);
    expect(state.reminderTime, const TimeOfDay(hour: 18, minute: 0));

    await state.setRemindersEnabled(false);
    await state.setReminderTime(const TimeOfDay(hour: 21, minute: 30));

    final again = AppState(storage);
    expect(again.remindersEnabled, isFalse);
    expect(again.reminderTime, const TimeOfDay(hour: 21, minute: 30));
  });

  test('below-target warning fires once and re-arms after recovery',
      () async {
    final state = await _seeded();
    final now = DateTime.now();

    await state.setStatus(now, 'c1', AttendanceStatus.absent);
    expect(state.hasActiveWarning('Mathematics'), isTrue);

    // Staying below target keeps the same warning (no duplicates).
    await state.setStatus(now, 'c1', AttendanceStatus.absent);
    expect(state.hasActiveWarning('Mathematics'), isTrue);

    // Recovery clears it...
    await state.setStatus(now, 'c1', AttendanceStatus.present);
    expect(state.hasActiveWarning('Mathematics'), isFalse);

    // ...so a new drop can warn again.
    await state.setStatus(now, 'c1', AttendanceStatus.absent);
    expect(state.hasActiveWarning('Mathematics'), isTrue);
  });

  test('CSV import registers new subjects for the routine editor',
      () async {
    final state = await _seeded();
    expect(state.subjects.any((s) => s.name == 'Chemistry'), isFalse);

    await state.importAttendanceCsv(
      'date,subject,class_id,status\n2026-01-05,Chemistry,chem_1,P\n',
    );

    expect(state.subjects.any((s) => s.name == 'Chemistry'), isTrue);
    expect(state.findSubject('Chemistry'), isNotNull);
  });

  testWidgets('reduce motion renders without animation errors',
      (tester) async {
    final state = await _seeded();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.sticker(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
