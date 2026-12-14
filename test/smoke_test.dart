import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironpulse/exercises.dart';
import 'package:ironpulse/l10n.dart';
import 'package:ironpulse/screens/history.dart';
import 'package:ironpulse/screens/profile.dart';
import 'package:ironpulse/screens/planner.dart';
import 'package:ironpulse/screens/stats.dart';
import 'package:ironpulse/main.dart';
import 'package:ironpulse/screens/body.dart';
import 'package:ironpulse/screens/library.dart';
import 'package:ironpulse/screens/routines.dart';
import 'package:ironpulse/screens/settings.dart';
import 'package:ironpulse/screens/workout.dart';
import 'package:ironpulse/store.dart';
import 'package:ironpulse/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> show(WidgetTester t, Widget w) async {
  await t.pumpWidget(MaterialApp(theme: buildTheme(), home: w));
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (fam, files) in [('Bebas', ['BebasNeue-Regular']), ('Inter', ['Inter-Regular', 'Inter-SemiBold', 'Inter-Bold', 'Inter-Black'])]) {
      final l = FontLoader(fam);
      for (final f in files) {
        l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await l.load();
    }
    SharedPreferences.setMockInitialValues({});
    await app.init();
    app.onboarded = true;
    app.seedDemo();
  });

  test('library has 200+ exercises with unique ids and demo ids exist', () {
    expect(builtinExercises.length, greaterThan(200));
    expect(builtinExercises.map((e) => e.id).toSet().length, builtinExercises.length);
    for (final w in app.workouts) {
      for (final e in w.ex) {
        expect(app.exercises.any((x) => x.id == e.ex), true, reason: e.ex);
      }
    }
    expect(app.routines.length, 4);
    expect(app.suggestion('barbell-bench-press'), isNotNull);
  });

  testWidgets('shell tabs', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    await show(t, const Shell());
    for (final l in ['STATS', 'SOCIAL', 'PROFILE', 'HOME']) {
      await t.tap(find.text(l).last);
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }
    expect(t.takeException(), isNull);
  });

  for (final l in ['en', 'pl', 'de', 'es'])
  for (final (n, w) in [('library', const LibraryScreen() as Widget), ('routines', const RoutinesScreen()), ('plan', const PlanGenerator()), ('body', const BodyScreen()), ('settings', const SettingsScreen()), ('history', const HistoryScreen()), ('profile', const ProfileScreen()), ('prs', const PRBoardScreen()), ('home', const Shell()), ('planner', const PlannerScreen())]) {
    testWidgets('$n $l', (t) async {
      langNote.value = l;
      t.view.physicalSize = const Size(1080, 2340);
      await show(t, w);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('workout + PR + finish', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    app.startWorkout(app.routines.first);
    app.addExercise('barbell-bench-press');
    final e = app.active!.ex.last;
    e.sets.first.kg = 200;
    e.sets.first.reps = 5;
    expect(app.checkPR(e.ex, e.sets.first), isNotEmpty);
    await show(t, const WorkoutScreen());
    expect(t.takeException(), isNull);
    final w = app.finish();
    await show(t, SummaryScreen(w));
    expect(t.takeException(), isNull);
  });
}
