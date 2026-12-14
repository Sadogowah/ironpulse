import 'package:flutter_test/flutter_test.dart';
import 'package:ironpulse/models.dart';
import 'package:ironpulse/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await app.init();
  });

  test('plan assigns days and progression raises weight', () {
    final plan = app.generatePlan('Muscle', 4, 'Full gym');
    app.routines = plan;
    app.assignPlan(plan);
    expect(app.plannedDays, 4);
    expect(app.week[0], plan[0].id);
    expect(app.week[2], isNull);
    final r = plan[0], e = r.ex.first..kg = 60;
    // session 1: hit all reps -> +inc
    var w = app.startWorkout(r);
    expect(w.ex.first.sets.first.kg, 60);
    for (final x in w.ex) {
      for (final s in x.sets) {
        s.done = true;
        if (s.kg == 0) s.kg = 20;
      }
    }
    app.finish();
    expect(e.kg, 60 + app.incOf(e));
    // two misses -> 10% back-off
    for (var k = 0; k < 2; k++) {
      w = app.startWorkout(r);
      for (final s in w.ex.first.sets) {
        s
          ..done = true
          ..reps = 1;
      }
      app.finish();
    }
    expect(e.kg, app.roundKg((60 + app.incOf(e)) * .9));
  });

  test('deload week prefills 60% and half sets', () {
    app.deloadEvery = 1;
    final r = app.routines.first, e = r.ex.first;
    final w = app.startWorkout(r);
    expect(w.ex.first.sets.length, (e.sets / 2).ceil());
    expect(w.ex.first.sets.first.kg, app.roundKg(app.planned(e) * .6));
    app.discard();
    app.deloadEvery = 0;
  });

  test('json roundtrip keeps plan', () {
    final j = app.toJson();
    final before = app.week.toList();
    app.load(j);
    expect(app.week, before);
    expect(RtEx.fromJson(app.routines.first.ex.first.toJson()).kg, app.routines.first.ex.first.kg);
  });

  test('custom increase, defaults and warm-ups', () {
    final r = app.routines.first, e = r.ex.first
      ..kg = 50
      ..inc = 1.25
      ..fails = 0;
    var w = app.startWorkout(r);
    for (final x in w.ex) {
      for (final s in x.sets) {
        s.done = true;
        if (s.kg == 0) s.kg = 20;
      }
    }
    app.finish();
    expect(e.kg, 51.25);
    e.inc = null;
    app.incUpper = 1;
    app.incLower = 3;
    expect(app.incOf(e), app.ex(e.ex).lower ? 3 : 1);
    w = app.startWorkout(r);
    app.addWarmups(w.ex.first);
    expect(w.ex.first.sets.take(3).every((s) => s.t == 'W'), true);
    app.discard();
    final j = app.toJson();
    app.restore(j);
    expect(app.incUpper, 1);
  });
}
