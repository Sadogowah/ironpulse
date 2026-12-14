import 'package:flutter_test/flutter_test.dart';
import 'package:ironpulse/store.dart';

void main() {
  final cases = {
    'bench press': 'barbell-bench-press',
    'dumbbell bench': 'dumbbell-bench-press',
    'wyciskanie na ławce': 'barbell-bench-press',
    'wyciskanie hantli na ławce płaskiej': 'dumbbell-bench-press',
    'Bankdrücken': 'barbell-bench-press',
    'press de banca con mancuernas': 'dumbbell-bench-press',
    'przysiady': 'barbell-back-squat',
    'martwy ciąg': 'barbell-deadlift',
    'rdl': 'barbell-romanian-deadlift',
    'ohp': 'barbell-overhead-press',
    'podciąganie': 'pull-up',
    'Klimmzüge': 'pull-up',
    'dominadas': 'pull-up',
    'uginanie ramion z hantlami': 'dumbbell-biceps-curl',
    'hammer curls': 'dumbbell-hammer-curl',
    'lat pulldown': 'cable-lat-pulldown',
    'ściąganie drążka wyciągu': 'cable-lat-pulldown',
    'skullcrushers': 'ez-bar-skull-crusher',
    'wznosy bokiem hantlami': 'dumbbell-lateral-raise',
    'seitheben': 'dumbbell-lateral-raise',
    'hip thrusts': 'barbell-hip-thrust',
    'leg press': 'machine-leg-press',
    'suwnica': 'machine-leg-press',
    'sentadilla búlgara': 'dumbbell-bulgarian-split-squat',
    'face pulls': 'cable-face-pull',
    'pompki': 'push-up',
    'plank': 'plank',
    'benchpress': 'barbell-bench-press',
    'calf raises': 'machine-standing-calf-raise',
  };
  for (final c in cases.entries) {
    test(c.key, () => expect(app.detectExercise(c.key)?.id, c.value));
  }
  for (final junk in ['my cool thing', 'zzzz', 'yoga flow', 'walk the dog']) {
    test('no match: $junk', () => expect(app.detectExercise(junk)?.id, isNull));
  }
}
