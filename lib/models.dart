import 'l10n.dart';

enum Muscle { chest, shoulders, biceps, triceps, forearms, abs, obliques, traps, lats, midBack, lowerBack, glutes, quads, hamstrings, calves }

const muscleLabels = ['Chest', 'Shoulders', 'Biceps', 'Triceps', 'Forearms', 'Abs', 'Obliques', 'Traps', 'Lats', 'Mid Back', 'Lower Back', 'Glutes', 'Quads', 'Hamstrings', 'Calves'];

extension MuscleX on Muscle {
  String get label => tr(muscleLabels[index]);
}

/// Radar chart groups.
const muscleGroups = {
  'Chest': [Muscle.chest],
  'Back': [Muscle.traps, Muscle.lats, Muscle.midBack, Muscle.lowerBack],
  'Shoulders': [Muscle.shoulders],
  'Arms': [Muscle.biceps, Muscle.triceps, Muscle.forearms],
  'Legs': [Muscle.glutes, Muscle.quads, Muscle.hamstrings, Muscle.calves],
  'Core': [Muscle.abs, Muscle.obliques],
};

class Exercise {
  final String id, nameEn, equip, pattern, tip;
  final String? base; // English base movement name (built-ins) for translation
  final List<Muscle> primary, secondary;
  final bool custom;
  const Exercise(this.id, this.nameEn, this.equip, this.primary, this.secondary, this.pattern, this.tip, {this.custom = false, this.base});
  String get name => base == null ? nameEn : exName(base!, equip);
  bool get lower => primary.any((m) => [Muscle.quads, Muscle.glutes, Muscle.hamstrings, Muscle.lowerBack].contains(m));
  Map<String, dynamic> toJson() => {'id': id, 'name': nameEn, 'base': base, 'equip': equip, 'p': primary.map((m) => m.index).toList(), 's': secondary.map((m) => m.index).toList(), 'pat': pattern, 'tip': tip};
  factory Exercise.fromJson(Map j) =>
      Exercise(j['id'], j['name'], j['equip'], [for (final i in j['p']) Muscle.values[i]], [for (final i in j['s']) Muscle.values[i]], j['pat'], j['tip'], custom: true, base: j['base']);
}

/// Set type: N normal, W warm-up, D drop, F failure.
class WSet {
  double kg;
  int reps;
  double? rpe;
  String t;
  bool done, pr;
  int rev = 0; // UI-only: bump to refresh text fields
  WSet({this.kg = 0, this.reps = 0, this.rpe, this.t = 'N', this.done = false, this.pr = false});
  bool get working => t != 'W';
  double get vol => kg * reps;
  double get e1rm => reps <= 0
      ? 0
      : reps == 1
      ? kg
      : kg * (1 + reps / 30);
  Map<String, dynamic> toJson() => {'kg': kg, 'r': reps, 'rpe': rpe, 't': t, 'd': done, if (pr) 'pr': true};
  factory WSet.fromJson(Map j) => WSet(kg: (j['kg'] as num).toDouble(), reps: j['r'], rpe: (j['rpe'] as num?)?.toDouble(), t: j['t'], done: j['d'], pr: j['pr'] ?? false);
}

class WEx {
  String ex, note;
  List<WSet> sets;
  bool ss; // superset with next exercise
  WEx(this.ex, this.sets, {this.note = '', this.ss = false});
  Iterable<WSet> get work => sets.where((s) => s.done && s.working);
  Map<String, dynamic> toJson() => {'ex': ex, 'n': note, 'ss': ss, 'sets': sets.map((s) => s.toJson()).toList()};
  factory WEx.fromJson(Map j) => WEx(j['ex'], [for (final s in j['sets']) WSet.fromJson(s)], note: j['n'] ?? '', ss: j['ss'] ?? false);
}

class Workout {
  String id, name;
  String? routine;
  DateTime start;
  DateTime? end;
  List<WEx> ex;
  int prs;
  Workout(this.id, this.name, this.start, this.ex, {this.end, this.prs = 0, this.routine});
  double get volume => ex.fold(0.0, (a, e) => a + e.work.fold(0.0, (b, s) => b + s.vol));
  int get sets => ex.fold(0, (a, e) => a + e.work.length);
  Duration get duration => (end ?? DateTime.now()).difference(start);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'r': routine, 's': start.toIso8601String(), 'e': end?.toIso8601String(), 'prs': prs, 'ex': ex.map((e) => e.toJson()).toList()};
  factory Workout.fromJson(Map j) =>
      Workout(j['id'], j['name'], DateTime.parse(j['s']), [for (final e in j['ex']) WEx.fromJson(e)], end: j['e'] == null ? null : DateTime.parse(j['e']), prs: j['prs'] ?? 0, routine: j['r']);
}

class RtEx {
  String ex;
  int sets, reps, fails;
  double kg; // planned working weight (0 = take from history)
  double? inc; // weekly increase in kg (null = auto: 5 lower body, 2.5 upper)
  RtEx(this.ex, this.sets, this.reps, {this.kg = 0, this.inc, this.fails = 0});
  Map<String, dynamic> toJson() => {'ex': ex, 's': sets, 'r': reps, 'kg': kg, 'inc': inc, 'f': fails};
  factory RtEx.fromJson(Map j) => RtEx(j['ex'], j['s'], j['r'], kg: (j['kg'] as num?)?.toDouble() ?? 0, inc: (j['inc'] as num?)?.toDouble(), fails: j['f'] ?? 0);
}

class Routine {
  String id, name;
  List<RtEx> ex;
  Routine(this.id, this.name, this.ex);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ex': ex.map((e) => e.toJson()).toList()};
  factory Routine.fromJson(Map j) => Routine(j['id'], j['name'], [for (final e in j['ex']) RtEx.fromJson(e)]);
}

const bodyMetrics = ['weight', 'arms', 'chest', 'waist', 'legs'];

class BodyLog {
  DateTime d;
  Map<String, double> m;
  BodyLog(this.d, this.m);
  Map<String, dynamic> toJson() => {'d': d.toIso8601String(), 'm': m};
  factory BodyLog.fromJson(Map j) => BodyLog(DateTime.parse(j['d']), {for (final e in (j['m'] as Map).entries) e.key as String: (e.value as num).toDouble()});
}

class Photo {
  DateTime d;
  String path;
  Photo(this.d, this.path);
  Map<String, dynamic> toJson() => {'d': d.toIso8601String(), 'p': path};
  factory Photo.fromJson(Map j) => Photo(DateTime.parse(j['d']), j['p']);
}

class Friend {
  String name, emoji;
  int seed;
  Friend(this.name, this.emoji, this.seed);
  Map<String, dynamic> toJson() => {'n': name, 'e': emoji, 's': seed};
  factory Friend.fromJson(Map j) => Friend(j['n'], j['e'], j['s']);
}
