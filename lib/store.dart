import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'exercises.dart';
import 'l10n.dart';
import 'models.dart';

DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime weekStart(DateTime d) => day(d).subtract(Duration(days: d.weekday - 1));
String uid() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

class Best {
  final double value;
  final DateTime date;
  final String label;
  const Best(this.value, this.date, this.label);
}

class Rank {
  final String name;
  final int minLevel;
  const Rank(this.name, this.minLevel);
}

const ranks = [Rank('Rookie', 1), Rank('Iron', 5), Rank('Steel', 10), Rank('Titan', 20), Rank('Legend', 35)];

class Achievement {
  final String title, desc;
  final IconData icon;
  final bool done;
  const Achievement(this.title, this.desc, this.icon, this.done);
}

class Challenge {
  final String title, unit;
  final double target, value;
  final int xp;
  const Challenge(this.title, this.target, this.value, this.unit, this.xp);
  double get pct => (value / target).clamp(0, 1).toDouble();
}

class FeedItem {
  final String id, who, emoji, title, top;
  final DateTime date;
  final double volume;
  final int sets, prs, minutes;
  final Map<String, int> reactions;
  const FeedItem(this.id, this.who, this.emoji, this.date, this.title, this.volume, this.sets, this.prs, this.minutes, this.top, this.reactions);
}

const reactionEmojis = ['🔥', '💪', '👏', '😤', '🏆'];

class AppState extends ChangeNotifier {
  SharedPreferences? _p;
  List<Exercise> custom = [];
  List<Workout> workouts = [];
  List<Routine> routines = [];
  List<BodyLog> body = [];
  List<Photo> photos = [];
  List<Friend> friends = [];
  Map<String, String> myReactions = {};
  Workout? active;
  String name = 'Athlete';
  bool lb = false, sound = true, haptics = true, health = false, watch = false, onboarded = false;
  int restSec = 90, weeklyGoal = 4, rotation = 0, deloadEvery = 0;
  double incUpper = 2.5, incLower = 5; // default increase per successful workout (kg)
  List<String?> week = List.filled(7, null); // routine id per weekday (Mon..Sun), null = rest
  DateTime? programStart;
  late Map<String, Exercise> _ex;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    final raw = _p!.getString('v1');
    if (raw != null) load(jsonDecode(raw));
    _rebuildEx();
    if (friends.isEmpty)
      friends = [
        for (final (i, f) in [('Maya', '🦊'), ('Leo', '🦁'), ('Zoe', '⚡'), ('Kai', '🐺'), ('Noah', '🦍'), ('Ivy', '🌸')].indexed) Friend(f.$1, f.$2, i * 97 + 13),
      ];
  }

  void load(Map j) {
    custom = [for (final e in j['custom'] ?? []) Exercise.fromJson(e)];
    workouts = [for (final e in j['workouts'] ?? []) Workout.fromJson(e)];
    routines = [for (final e in j['routines'] ?? []) Routine.fromJson(e)];
    body = [for (final e in j['body'] ?? []) BodyLog.fromJson(e)];
    photos = [for (final e in j['photos'] ?? []) Photo.fromJson(e)];
    friends = [for (final e in j['friends'] ?? []) Friend.fromJson(e)];
    myReactions = Map<String, String>.from(j['react'] ?? {});
    active = j['active'] == null ? null : Workout.fromJson(j['active']);
    final s = j['settings'] as Map? ?? {};
    name = s['name'] ?? name;
    langNote.value = s['lang'] ?? 'en';
    lb = s['lb'] ?? false;
    sound = s['sound'] ?? true;
    haptics = s['haptics'] ?? true;
    health = s['health'] ?? false;
    watch = s['watch'] ?? false;
    onboarded = s['onboarded'] ?? false;
    restSec = s['rest'] ?? 90;
    weeklyGoal = s['goal'] ?? 4;
    week = [for (var i = 0; i < 7; i++) (s['week'] as List?)?[i] as String?];
    deloadEvery = s['deload'] ?? 0;
    incUpper = (s['incU'] ?? 2.5).toDouble();
    incLower = (s['incL'] ?? 5).toDouble();
    programStart = s['pstart'] == null ? null : DateTime.parse(s['pstart']);
    rotation = s['rot'] ?? 0;
  }

  Map<String, dynamic> toJson() => {
    'custom': custom.map((e) => e.toJson()).toList(),
    'workouts': workouts.map((e) => e.toJson()).toList(),
    'routines': routines.map((e) => e.toJson()).toList(),
    'body': body.map((e) => e.toJson()).toList(),
    'photos': photos.map((e) => e.toJson()).toList(),
    'friends': friends.map((e) => e.toJson()).toList(),
    'react': myReactions,
    'active': active?.toJson(),
    'settings': {'lang': lang, 'name': name, 'lb': lb, 'sound': sound, 'haptics': haptics, 'health': health, 'watch': watch, 'onboarded': onboarded, 'rest': restSec, 'goal': weeklyGoal, 'rot': rotation, 'week': week, 'deload': deloadEvery, 'incU': incUpper, 'incL': incLower, 'pstart': programStart?.toIso8601String()},
  };

  /// Persist + notify listeners.
  void save() {
    _p?.setString('v1', jsonEncode(toJson()));
    notifyListeners();
    _updateWidget();
  }

  void _rebuildEx() => _ex = {
    for (final e in [...builtinExercises, ...custom]) e.id: e,
  };
  List<Exercise> get exercises => [...builtinExercises, ...custom];
  Exercise ex(String id) => _ex[id] ?? Exercise(id, id, 'Other', const [Muscle.chest], const [], 'push', '');

  String addCustom(String name, Muscle m, String equip) {
    final e = Exercise('custom-${uid()}', name, equip, [m], const [], 'push', 'Your custom exercise.', custom: true);
    custom.add(e);
    _rebuildEx();
    save();
    return e.id;
  }

  /// Best built-in match for free text in any supported language.
  Exercise? detectExercise(String text) {
    final d = detect(text);
    if (d == null) return null;
    final c = builtinExercises.where((e) => e.base == d.$1).toList();
    return c.firstWhere((e) => e.equip == d.$2, orElse: () => c.first);
  }

  // ---------- units ----------
  String get unit => lb ? 'lb' : 'kg';
  double disp(double kg) => lb ? kg * 2.20462 : kg;
  double fromDisp(double v) => lb ? v / 2.20462 : v;
  String num(double v) {
    final r = (v * 10).round() / 10;
    return r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
  }

  String w(double kg) => '${num(disp(kg))} $unit';

  // ---------- history ----------
  List<Workout> get sorted => [...workouts]..sort((a, b) => b.start.compareTo(a.start));

  /// Sessions containing an exercise, oldest first.
  List<(DateTime, List<WSet>)> sessions(String exId) => [
    for (final w in workouts.reversed.toList()..sort((a, b) => a.start.compareTo(b.start)))
      for (final e in w.ex)
        if (e.ex == exId && e.work.isNotEmpty) (w.start, e.work.toList()),
  ];

  List<WSet>? previous(String exId) {
    final s = sessions(exId);
    return s.isEmpty ? null : s.last.$2;
  }

  List<String> performed() {
    final c = <String, int>{};
    for (final w in workouts) {
      for (final e in w.ex) {
        if (e.work.isNotEmpty) c[e.ex] = (c[e.ex] ?? 0) + 1;
      }
    }
    return c.keys.toList()..sort((a, b) => c[b]!.compareTo(c[a]!));
  }

  /// heaviest, most reps, best set volume, best e1RM
  Map<String, Best> bests(String exId, {List<(DateTime, List<WSet>)>? extra}) {
    final r = <String, Best>{};
    void put(String k, double v, DateTime d, String l) {
      if (v > 0 && (r[k] == null || v > r[k]!.value)) r[k] = Best(v, d, l);
    }

    for (final (d, sets) in [...sessions(exId), ...?extra]) {
      for (final s in sets) {
        put('Heaviest', s.kg, d, '${w(s.kg)} × ${s.reps}');
        put('Most reps', s.reps.toDouble(), d, '${s.reps} reps @ ${w(s.kg)}');
        put('Best volume', s.vol, d, '${w(s.kg)} × ${s.reps}');
        put('Best 1RM', s.e1rm, d, w(s.e1rm));
      }
    }
    return r;
  }

  /// Returns PR labels hit by [s] (compares against history + earlier sets this session).
  List<String> checkPR(String exId, WSet s) {
    if (!s.working || s.kg <= 0 || s.reps <= 0) return [];
    final earlier = [
      for (final e in active?.ex ?? <WEx>[])
        if (e.ex == exId) ...e.work.where((x) => x != s),
    ];
    final hist = sessions(exId);
    if (hist.isEmpty) return [];
    final b = bests(exId, extra: [(DateTime.now(), earlier)]);
    return [if (s.kg > (b['Heaviest']?.value ?? 0)) 'Heaviest weight', if (s.e1rm > (b['Best 1RM']?.value ?? 0) + .01) 'Best 1RM', if (s.vol > (b['Best volume']?.value ?? 0)) 'Best volume'];
  }

  /// (date, e1rm, top weight) per session.
  List<(DateTime, double, double)> progress(String exId) => [for (final (d, s) in sessions(exId)) (d, s.map((x) => x.e1rm).reduce(max), s.map((x) => x.kg).reduce(max))];

  // ---------- coaching ----------
  String? suggestion(String exId) {
    final prev = previous(exId);
    if (prev == null) return null;
    final top = prev.reduce((a, b) => a.kg > b.kg || (a.kg == b.kg && a.reps > b.reps) ? a : b);
    if (top.kg <= 0) return tr('Last time {0} reps → go for {1} today', [top.reps, top.reps + 1]);
    final inc = lb ? (ex(exId).lower ? 10 : 5) / 2.20462 : (ex(exId).lower ? 5.0 : 2.5);
    final last = '${w(top.kg)} × ${top.reps}';
    if ((top.rpe ?? 8) >= 9.5) return tr('Last time {0} (RPE {1}) → repeat it with cleaner reps', [last, num(top.rpe!)]);
    if (top.reps >= 6 && (top.rpe ?? 8) <= 8.5) return tr('Last time {0} → try {1} today', [last, '${w(top.kg + inc)} × ${top.reps}']);
    return tr('Last time {0} → try {1} today', [last, '${w(top.kg)} × ${top.reps + 1}']);
  }

  bool plateau(String exId) {
    final p = progress(exId).map((e) => e.$2).toList();
    if (p.length < 5 || progress(exId).last.$3 <= 0) return false;
    final recent = p.sublist(p.length - 3).reduce(max), before = p.sublist(0, p.length - 3).reduce(max);
    return recent <= before;
  }

  static const plateauTips = [
    'Switch rep range for 3 weeks (e.g. 5×5 → 3×10).',
    'Add a paused or tempo variation to fix the weak point.',
    'Sleep 8h and eat enough protein (1.6–2.2 g/kg).',
    'Drop the weight 10% and rebuild with perfect form.',
    'Add one extra hard set per week for this muscle.',
  ];

  String plateauTip(String exId) => tr(plateauTips[exId.hashCode.abs() % plateauTips.length]);

  int get hardWeeks {
    var n = 0;
    for (var ws = weekStart(DateTime.now()).subtract(const Duration(days: 7)); ; ws = ws.subtract(const Duration(days: 7))) {
      if (workouts.where((w) => !w.start.isBefore(ws) && w.start.isBefore(ws.add(const Duration(days: 7)))).length >= 3) {
        n++;
      } else {
        return n;
      }
    }
  }

  List<String> coachTips() {
    final tips = <String>[];
    final stuck = performed().take(8).where(plateau).toList();
    if (hardWeeks >= 6 || stuck.length >= 3) {
      tips.add(tr('DELOAD WEEK: {0}. Cut weight ~40% and sets by half this week, then come back stronger.', [hardWeeks >= 6 ? tr('{0} hard weeks in a row', [hardWeeks]) : tr('{0} lifts stalled', [stuck.length])]));
    }
    for (final id in stuck.take(2)) {
      tips.add(tr('PLATEAU on {0}. {1}', [ex(id).name, plateauTip(id)]));
    }
    return tips;
  }

  // ---------- volume / heat ----------
  Map<Muscle, double> muscleSets(DateTime from, [DateTime? to]) {
    final m = {for (final x in Muscle.values) x: 0.0};
    for (final w in [...workouts, ?active]) {
      if (w.start.isBefore(from) || (to != null && !w.start.isBefore(to))) continue;
      for (final e in w.ex) {
        final n = e.work.length.toDouble(), x = ex(e.ex);
        for (final p in x.primary) {
          m[p] = m[p]! + n;
        }
        for (final s in x.secondary) {
          m[s] = m[s]! + n / 2;
        }
      }
    }
    return m;
  }

  Map<Muscle, double> get weekHeat => muscleSets(weekStart(DateTime.now())).map((k, v) => MapEntry(k, (v / 16).clamp(0, 1).toDouble()));

  List<double> weeklyVolume([int weeks = 12]) {
    final ws = weekStart(DateTime.now());
    return [
      for (var i = weeks - 1; i >= 0; i--)
        workouts.where((w) => !w.start.isBefore(ws.subtract(Duration(days: 7 * i))) && w.start.isBefore(ws.subtract(Duration(days: 7 * (i - 1))))).fold(0.0, (a, w) => a + w.volume),
    ];
  }

  Map<DateTime, double> get calendar {
    final m = <DateTime, double>{};
    for (final w in workouts) {
      m[day(w.start)] = (m[day(w.start)] ?? 0) + w.volume;
    }
    return m;
  }

  int get thisWeek => workouts.where((w) => !w.start.isBefore(weekStart(DateTime.now()))).length;

  // ---------- streak (up to 2 rest days allowed between sessions) ----------
  List<(DateTime, DateTime)> get _chains {
    final days = workouts.map((w) => day(w.start)).toSet().toList()..sort();
    final out = <(DateTime, DateTime)>[];
    for (final d in days) {
      if (out.isNotEmpty && d.difference(out.last.$2).inDays <= 3) {
        out.last = (out.last.$1, d);
      } else {
        out.add((d, d));
      }
    }
    return out;
  }

  int get streak {
    final c = _chains;
    if (c.isEmpty || day(DateTime.now()).difference(c.last.$2).inDays > 3) return 0;
    return day(DateTime.now()).difference(c.last.$1).inDays + 1;
  }

  int get bestStreak => _chains.fold(streak, (a, c) => max(a, c.$2.difference(c.$1).inDays + 1));

  // ---------- XP / levels ----------
  int xpOf(Workout w) => 50 + w.sets * 5 + (w.volume / 200).round() + w.prs * 25;
  int get xp => workouts.fold(0, (a, w) => a + xpOf(w)) + achievements.where((a) => a.done).length * 100 + challenges.where((c) => c.pct >= 1).fold(0, (a, c) => a + c.xp);
  static int need(int level) => 100 + 60 * level;

  /// (level, xp into level, xp needed for next)
  (int, int, int) get level {
    var l = 1, x = xp;
    while (x >= need(l)) {
      x -= need(l);
      l++;
    }
    return (l, x, need(l));
  }

  Rank rankFor(int lvl) => ranks.lastWhere((r) => lvl >= r.minLevel);
  Rank get rank => rankFor(level.$1);

  double best1rm(String key) => bests('barbell-$key')['Heaviest']?.value ?? 0;

  List<Achievement> get achievements {
    final n = workouts.length, prs = workouts.fold(0, (a, w) => a + w.prs);
    return [
      Achievement(tr('First Rep'), tr('Finish your first workout'), Icons.flag_rounded, n >= 1),
      Achievement(tr('Regular'), tr('{0} workouts done', [10]), Icons.event_repeat_rounded, n >= 10),
      Achievement(tr('Grinder'), tr('{0} workouts done', [50]), Icons.fitness_center_rounded, n >= 50),
      Achievement(tr('Centurion'), tr('{0} workouts done', [100]), Icons.military_tech_rounded, n >= 100),
      Achievement(tr('100kg Bench Club'), tr('Bench 100 kg'), Icons.workspace_premium_rounded, best1rm('bench-press') >= 100),
      Achievement(tr('140kg Squat Club'), tr('Squat 140 kg'), Icons.workspace_premium_rounded, best1rm('back-squat') >= 140),
      Achievement(tr('180kg Deadlift Club'), tr('Deadlift 180 kg'), Icons.workspace_premium_rounded, best1rm('deadlift') >= 180),
      Achievement(tr('On Fire'), tr('7-day streak'), Icons.local_fire_department_rounded, bestStreak >= 7),
      Achievement(tr('30-Day Streak'), tr('Keep it alive for 30 days'), Icons.whatshot_rounded, bestStreak >= 30),
      Achievement(tr('PR Hunter'), tr('Hit 10 personal records'), Icons.emoji_events_rounded, prs >= 10),
      Achievement(tr('Ten Tonner'), tr('10,000 kg in one workout'), Icons.scale_rounded, workouts.any((w) => w.volume >= 10000)),
      Achievement(tr('Early Bird'), tr('Train before 7 AM'), Icons.wb_twilight_rounded, workouts.any((w) => w.start.hour < 7)),
      Achievement(tr('Night Owl'), tr('Train after 10 PM'), Icons.nightlight_round, workouts.any((w) => w.start.hour >= 22)),
      Achievement(tr('Locked In'), tr('5 workouts in one week'), Icons.lock_clock_rounded, () {
        final c = <DateTime, int>{};
        for (final w in workouts) {
          c[weekStart(w.start)] = (c[weekStart(w.start)] ?? 0) + 1;
        }
        return c.values.any((v) => v >= 5);
      }()),
    ];
  }

  List<Challenge> get challenges {
    final now = DateTime.now(), from = DateTime(now.year, now.month);
    final ws = workouts.where((w) => !w.start.isBefore(from)).toList();
    final vol = ws.fold(0.0, (a, w) => a + w.volume), sets = ws.fold(0, (a, w) => a + w.sets).toDouble();
    final days = ws.map((w) => day(w.start)).toSet().length.toDouble(), prs = ws.fold(0, (a, w) => a + w.prs).toDouble();
    final all = [
      Challenge(tr('Move {0} {1}', [num(disp(50000)), unit.toUpperCase()]), disp(50000), disp(vol), unit, 300),
      Challenge(tr('Train {0} days', [12]), 12, days, 'days', 250),
      Challenge(tr('Hit {0} PRs', [3]), 3, prs, 'PRs', 200),
      Challenge(tr('Complete {0} sets', [200]), 200, sets, 'sets', 250),
      Challenge(tr('Move {0} {1}', [num(disp(80000)), unit.toUpperCase()]), disp(80000), disp(vol), unit, 400),
      Challenge(tr('Train {0} days', [16]), 16, days, 'days', 350),
    ];
    return [for (var i = 0; i < 3; i++) all[(now.month + i * 2) % all.length]];
  }

  // ---------- workouts ----------
  Workout startWorkout([Routine? r]) {
    final dl = isDeloadWeek;
    active = Workout(uid(), r?.name ?? tr('Workout'), DateTime.now(), [
      for (final e in r?.ex ?? <RtEx>[])
        WEx(e.ex, [for (var i = 0; i < (dl ? (e.sets / 2).ceil() : e.sets); i++) WSet(kg: dl ? roundKg(planned(e) * .6) : planned(e), reps: e.reps)]),
    ], routine: r?.id);
    save();
    return active!;
  }

  void addExercise(String id) {
    final prev = previous(id);
    active!.ex.add(
      WEx(id, [
        for (final p in prev ?? [WSet()]) WSet(t: p.t),
      ]),
    );
    save();
  }

  Workout finish() {
    final w = active!..end = DateTime.now();
    for (final e in w.ex) {
      e.sets.removeWhere((s) => !s.done);
    }
    w.ex.removeWhere((e) => e.sets.isEmpty);
    w.prs = w.ex.fold(0, (a, e) => a + e.sets.where((s) => s.pr).length);
    workouts.add(w);
    if (w.routine != null) {
      rotation++;
      final r = routines.where((x) => x.id == w.routine).firstOrNull;
      if (r != null && !isDeloadWeek) progressRoutine(r, w);
    }
    active = null;
    save();
    return w;
  }

  void discard() {
    active = null;
    save();
  }

  // ---------- planning & auto progression ----------
  double roundKg(double kg) => lb ? (kg * 2.20462 / 5).round() * 5 / 2.20462 : (kg / 2.5).round() * 2.5;
  double defaultInc(RtEx e) => ex(e.ex).lower ? incLower : incUpper;
  double incOf(RtEx e) => e.inc ?? defaultInc(e);

  /// The routine entry behind an exercise in a workout started from a routine.
  RtEx? rtExFor(Workout w, String exId) => routines.where((r) => r.id == w.routine).firstOrNull?.ex.where((e) => e.ex == exId).firstOrNull;

  /// Warm-up ramp (40/60/80%) before the first working set.
  void addWarmups(WEx e) {
    final top = e.sets.where((s) => s.working).fold(0.0, (a, s) => max(a, s.kg));
    if (top < 30) return;
    e.sets.removeWhere((s) => s.t == 'W' && !s.done);
    e.sets.insertAll(0, [for (final (p, r) in [(.4, 8), (.6, 5), (.8, 3)]) WSet(kg: max(20, roundKg(top * p)), reps: r, t: 'W')]);
    save();
  }

  void restore(Map j) {
    load(j);
    _rebuildEx();
    save();
  }

  /// Weight to load for a routine exercise: its planned weight, else last time's top working set.
  double planned(RtEx e) => e.kg > 0 ? e.kg : (previous(e.ex)?.fold<double>(0, (a, s) => max(a, s.kg)) ?? 0);

  /// After a routine session: hit all target reps → add the weekly increment (bodyweight: +1 rep);
  /// missed → keep weight; missed twice in a row → back off 10%.
  void progressRoutine(Routine r, Workout w) {
    for (final e in r.ex) {
      final done = [for (final x in w.ex) if (x.ex == e.ex) ...x.work];
      if (done.isEmpty) continue;
      final top = done.fold(0.0, (a, s) => max(a, s.kg));
      final hit = done.where((s) => s.kg >= top - .01).every((s) => s.reps >= e.reps);
      if (top <= 0) {
        if (hit) e.reps = min(e.reps + 1, 30);
        continue;
      }
      if (hit) {
        e
          ..kg = top + incOf(e)
          ..fails = 0;
      } else if (++e.fails >= 2) {
        e
          ..kg = roundKg(top * .9)
          ..fails = 0;
      } else {
        e.kg = top;
      }
    }
  }

  bool get hasPlan => week.any((x) => x != null && routines.any((r) => r.id == x));
  Routine? routineFor(int weekday) => routines.where((r) => r.id == week[weekday - 1]).firstOrNull;
  Routine? get today => routineFor(DateTime.now().weekday);
  bool doneOn(DateTime d) => workouts.any((w) => day(w.start) == day(d));
  int get plannedDays => week.where((x) => x != null && routines.any((r) => r.id == x)).length;
  int get goal => hasPlan ? plannedDays : weeklyGoal;
  int get programWeek => programStart == null ? 1 : DateTime.now().difference(weekStart(programStart!)).inDays ~/ 7 + 1;
  bool get isDeloadWeek => deloadEvery > 0 && programWeek % deloadEvery == 0;

  /// Next planned workout from today on (or rotation when there's no week plan).
  Routine? get nextRoutine {
    if (!hasPlan) return routines.isEmpty ? null : routines[rotation % routines.length];
    final now = DateTime.now();
    for (var i = 0; i < 7; i++) {
      final d = now.add(Duration(days: i)), r = routineFor(d.weekday);
      if (r != null && !(i == 0 && doneOn(d))) return r;
    }
    return null;
  }

  void assignPlan(List<Routine> plan) {
    const days = {1: [0], 2: [0, 3], 3: [0, 2, 4], 4: [0, 1, 3, 4], 5: [0, 1, 2, 4, 5], 6: [0, 1, 2, 3, 4, 5], 7: [0, 1, 2, 3, 4, 5, 6]};
    week = List.filled(7, null);
    for (final (i, d) in days[plan.length.clamp(1, 7)]!.indexed) {
      week[d] = plan[i].id;
    }
    programStart = DateTime.now();
  }

  // ---------- plan generator ----------
  List<Routine> generatePlan(String goal, int days, String equip) {
    final ok = switch (equip) {
      'Dumbbells' => ['Dumbbell', 'Bodyweight'],
      'Bodyweight' => ['Bodyweight', 'Band'],
      _ => ['Barbell', 'Dumbbell', 'Cable', 'Machine', 'Bodyweight'],
    };
    final (sets, reps) = switch (goal) {
      'Strength' => (5, 5),
      'Fat loss' => (3, 15),
      _ => (4, 10),
    };
    final used = <String>{};
    String pick(Muscle m, [String? pattern]) {
      final c = exercises.where((e) => !e.custom && e.primary.first == m && ok.contains(e.equip) && (pattern == null || e.pattern == pattern)).toList()
        ..sort((a, b) => ok.indexOf(a.equip).compareTo(ok.indexOf(b.equip)));
      final x = c.firstWhere(
        (e) => !used.contains(e.id),
        orElse: () => c.isEmpty ? exercises.firstWhere((e) => e.primary.first == m && ok.contains(e.equip), orElse: () => builtinExercises.first) : c.first,
      );
      used.add(x.id);
      return x.id;
    }

    final M = Muscle.values;
    final templates = {
      'Push': [M[0], M[1], M[0], M[1], M[3]],
      'Pull': [M[8], M[9], M[8], M[1], M[2]],
      'Legs': [M[12], M[13], M[11], M[12], M[14]],
      'Upper': [M[0], M[9], M[1], M[8], M[2], M[3]],
      'Lower': [M[12], M[13], M[11], M[14], M[5]],
      'Full Body': [M[12], M[0], M[9], M[13], M[1], M[5]],
    };
    final split = days <= 3
        ? ['Full Body']
        : days == 4
        ? ['Upper', 'Lower']
        : ['Push', 'Pull', 'Legs'];
    final tag = days <= 3
        ? 'FB'
        : days == 4
        ? 'UL'
        : 'PPL';
    return [
      for (var i = 0; i < days; i++)
        () {
          final s = split[i % split.length], letter = String.fromCharCode(65 + i ~/ split.length);
          return Routine(uid() + i.toString(), '$tag · ${tr(s)} $letter', [for (final (j, m) in templates[s]!.indexed) RtEx(pick(m), j < 2 ? sets : max(3, sets - 1), j < 2 ? reps : reps + 2)]);
        }(),
    ];
  }

  // ---------- body ----------
  List<(DateTime, double)> metric(String k) => [
    for (final b in body..sort((a, b) => a.d.compareTo(b.d)))
      if (b.m[k] != null) (b.d, b.m[k]!),
  ];

  Future<void> addPhoto(String src) async {
    final dir = await getApplicationDocumentsDirectory();
    final dst = '${dir.path}/photo_${uid()}.jpg';
    await File(src).copy(dst);
    photos.add(Photo(DateTime.now(), dst));
    save();
  }

  // ---------- social (simulated offline) ----------
  Random _r(Friend f, [int salt = 0]) => Random(f.seed * 1000 + weekStart(DateTime.now()).millisecondsSinceEpoch ~/ 86400000 + salt);

  Map<String, double> friendStats(Friend f) {
    final r = _r(f);
    return {
      'Weekly volume': 6000 + r.nextDouble() * 26000,
      'Streak': (r.nextInt(40) + 1).toDouble(),
      'Bench': 50 + r.nextInt(14) * 5.0,
      'Squat': 70 + r.nextInt(20) * 5.0,
      'Deadlift': 90 + r.nextInt(24) * 5.0,
    };
  }

  Map<String, double> get myStats => {
    'Weekly volume': weeklyVolume(1).first,
    'Streak': streak.toDouble(),
    'Bench': best1rm('bench-press'),
    'Squat': best1rm('back-squat'),
    'Deadlift': best1rm('deadlift'),
  };

  List<FeedItem> get feed {
    final names = [for (final n in const ['Push Day', 'Leg Day 🦵', 'Pull Power', 'Upper Pump', 'Full Body Blast', 'Arms & Abs']) tr(n)];
    const lifts = ['Bench Press', 'Back Squat', 'Deadlift', 'Overhead Press', 'Pull-Up', 'Hip Thrust'];
    final now = DateTime.now(), out = <FeedItem>[];
    for (final f in friends) {
      final r = _r(f, 7);
      for (var d = 0; d < 7; d++) {
        if (r.nextDouble() > .45) continue;
        final t = day(now).subtract(Duration(days: d)).add(Duration(hours: 7 + r.nextInt(14)));
        if (t.isAfter(now)) continue;
        final id = '${f.name}-${t.millisecondsSinceEpoch}';
        out.add(
          FeedItem(
            id,
            f.name,
            f.emoji,
            t,
            names[r.nextInt(names.length)],
            3000 + r.nextDouble() * 12000,
            12 + r.nextInt(14),
            r.nextInt(5) == 0 ? 1 + r.nextInt(2) : 0,
            40 + r.nextInt(50),
            '${lifts[r.nextInt(lifts.length)]} ${w(40 + r.nextInt(25) * 5.0)} × ${3 + r.nextInt(8)}',
            {for (final e in reactionEmojis) e: r.nextInt(6)},
          ),
        );
      }
    }
    for (final w0 in workouts.where((w) => now.difference(w.start).inDays < 14)) {
      final top = w0.ex.isEmpty
          ? ''
          : () {
              final e = w0.ex.reduce((a, b) => a.work.fold(0.0, (x, s) => max(x, s.kg)) >= b.work.fold(0.0, (x, s) => max(x, s.kg)) ? a : b);
              final s = e.work.reduce((a, b) => a.kg >= b.kg ? a : b);
              return '${ex(e.ex).name} ${w(s.kg)} × ${s.reps}';
            }();
      out.add(FeedItem(w0.id, name, '😎', w0.start, w0.name, w0.volume, w0.sets, w0.prs, w0.duration.inMinutes, top, {for (final (i, e) in reactionEmojis.indexed) e: (w0.id.hashCode >> i) % 4}));
    }
    return out..sort((a, b) => b.date.compareTo(a.date));
  }

  void react(String id, String e) {
    myReactions[id] == e ? myReactions.remove(id) : myReactions[id] = e;
    save();
  }

  // ---------- export / widget ----------
  String csv() {
    final b = StringBuffer('date,workout,exercise,set,type,weight_$unit,reps,rpe\n');
    for (final w0 in sorted) {
      for (final e in w0.ex) {
        for (final (i, s) in e.sets.indexed) {
          b.writeln('${w0.start.toIso8601String()},"${w0.name}","${ex(e.ex).name}",${i + 1},${s.t},${num(disp(s.kg))},${s.reps},${s.rpe ?? ''}');
        }
      }
    }
    return b.toString();
  }

  Future<void> _updateWidget() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('streak', '$streak');
      await HomeWidget.saveWidgetData<String>('next', nextRoutine?.name ?? 'Empty workout');
      await HomeWidget.saveWidgetData<String>('week', '$thisWeek/$goal');
      await HomeWidget.saveWidgetData<String>('pct', '${(thisWeek / goal * 100).clamp(0, 100).round()}');
      await HomeWidget.updateWidget(androidName: 'IronPulseWidget');
    } catch (_) {}
  }

  // ---------- demo data ----------
  void seedDemo() {
    final r = Random(42), now = DateTime.now();
    routines = generatePlan('Muscle', 4, 'Full gym');
    assignPlan(routines);
    final lifts = {
      'Upper': [('barbell-bench-press', 70.0), ('barbell-bent-over-row', 60.0), ('dumbbell-overhead-press', 20.0), ('pull-up', 0.0), ('dumbbell-biceps-curl', 12.0), ('cable-triceps-pushdown', 25.0)],
      'Lower': [('barbell-back-squat', 90.0), ('barbell-romanian-deadlift', 80.0), ('machine-leg-press', 140.0), ('machine-lying-leg-curl', 40.0), ('machine-standing-calf-raise', 60.0)],
      'Deadlift': [('barbell-deadlift', 120.0), ('barbell-overhead-press', 40.0), ('cable-lat-pulldown', 55.0), ('dumbbell-lateral-raise', 8.0), ('crunch', 0.0)],
    };
    var i = 0;
    for (var d = 63; d >= 1; d--) {
      if (r.nextDouble() > .55) continue;
      final type = ['Upper', 'Lower', 'Deadlift'][i++ % 3], prog = (63 - d) / 63;
      final start = day(now).subtract(Duration(days: d)).add(Duration(hours: 16 + r.nextInt(4)));
      workouts.add(
        Workout(
          uid() + d.toString(),
          '$type Day',
          start,
          [
            for (final (id, base) in lifts[type]!)
              WEx(id, [
                if (base > 40) WSet(kg: (base * .5 / 2.5).round() * 2.5, reps: 10, t: 'W', done: true),
                for (var s = 0; s < 3; s++) WSet(kg: ((base * (1 + .15 * prog) + r.nextInt(2) * 2.5) / 2.5).round() * 2.5, reps: 6 + r.nextInt(5), rpe: 7 + r.nextInt(3).toDouble(), done: true),
              ]),
          ],
          end: start.add(Duration(minutes: 50 + r.nextInt(30))),
          prs: r.nextInt(4) == 0 ? 1 : 0,
        ),
      );
    }
    for (var wk = 9; wk >= 0; wk--) {
      body.add(
        BodyLog(day(now).subtract(Duration(days: wk * 7)), {
          'weight': 79 - (9 - wk) * .25 + r.nextDouble() * .4,
          'arms': 36 + (9 - wk) * .08,
          'chest': 100 + (9 - wk) * .15,
          'waist': 84 - (9 - wk) * .2,
          'legs': 57 + (9 - wk) * .1,
        }),
      );
    }
    save();
  }

  void resetAll() {
    workouts.clear();
    routines.clear();
    body.clear();
    photos.clear();
    custom.clear();
    myReactions.clear();
    active = null;
    rotation = 0;
    _rebuildEx();
    save();
  }
}

final app = AppState();
