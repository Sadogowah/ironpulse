import 'models.dart';

const equipNames = {'B': 'Barbell', 'D': 'Dumbbell', 'C': 'Cable', 'M': 'Machine', 'S': 'Smith Machine', 'K': 'Kettlebell', 'W': 'Bodyweight', 'R': 'Band', 'E': 'EZ-Bar', 'T': 'Trap Bar'};
const _mc = {
  'ch': Muscle.chest,
  'sh': Muscle.shoulders,
  'bi': Muscle.biceps,
  'tr': Muscle.triceps,
  'fa': Muscle.forearms,
  'ab': Muscle.abs,
  'ob': Muscle.obliques,
  'tp': Muscle.traps,
  'la': Muscle.lats,
  'mb': Muscle.midBack,
  'lb': Muscle.lowerBack,
  'gl': Muscle.glutes,
  'qu': Muscle.quads,
  'hm': Muscle.hamstrings,
  'ca': Muscle.calves,
};

// name | primary | secondary | equipment codes | animation pattern | form tip
const _data = '''
Bench Press|ch|tr,sh|BDSM|push|Retract shoulder blades, feet planted, touch the lower chest.
Incline Bench Press|ch|sh,tr|BDSM|push|30–45° incline, elbows about 60° from the torso.
Decline Bench Press|ch|tr|BDS|push|Control the descent and touch the lower chest.
Chest Fly|ch|sh|DCM|push|Keep a slight elbow bend, stretch deep, squeeze at the top.
Incline Fly|ch|sh|DC|push|Lead with the elbows and don't let the weights crash.
Push-Up|ch|tr,sh,ab|WR|push|Body in one straight line, chest to the floor.
Dip|ch|tr,sh|WM|push|Lean forward for chest, stay upright for triceps.
Floor Press|ch|tr|BDK|push|Pause with the triceps on the floor every rep.
Svend Press|ch|sh|D|push|Squeeze the plates hard and press straight out.
Crossover|ch|sh|CR|push|Step forward and cross the hands slightly at the peak.
Pec Deck|ch|sh|M|push|Chest up, don't let the shoulders roll forward.
Overhead Press|sh|tr,tp|BDSMK|press|Brace glutes and abs, push your head through at the top.
Seated Shoulder Press|sh|tr|DM|press|Back flat on the pad, don't flare the ribs.
Arnold Press|sh|tr|D|press|Rotate the palms out as you press.
Lateral Raise|sh|tp|DCMR|raise|Lead with the elbows, stop at shoulder height.
Front Raise|sh|ch|DBCR|raise|No swinging, raise to eye level.
Rear Delt Fly|sh|mb|DCM|raise|Pinkies up, squeeze the rear delts.
Face Pull|sh|mb,tp|CR|hpull|Pull to the forehead and rotate the hands out.
Upright Row|sh|tp,bi|BDCE|raise|Elbows lead, stop at chest height.
Push Press|sh|tr,qu|BD|press|Dip and drive with the legs, lock out overhead.
Landmine Press|sh|ch,tr|B|press|Press up and slightly forward.
Pike Push-Up|sh|tr|W|press|Hips high, head to the floor between your hands.
Handstand Push-Up|sh|tr|W|press|Use a wall and control the descent.
Deadlift|lb|gl,hm,tp|BDT|hinge|Bar over midfoot, push the floor away.
Romanian Deadlift|hm|gl,lb|BDKS|hinge|Hips back, soft knees, feel the hamstring stretch.
Sumo Deadlift|gl|qu,lb,hm|BDK|hinge|Wide stance, knees out, chest up.
Stiff-Leg Deadlift|hm|lb|BD|hinge|Legs nearly straight, flat back.
Good Morning|hm|lb,gl|BS|hinge|Bar on the back, push the hips back.
Rack Pull|lb|tp,gl|B|hinge|Lock out hard and squeeze the glutes.
Back Extension|lb|gl,hm|WM|hinge|Hinge at the hips, don't hyperextend.
Bent-Over Row|mb|la,bi|BDS|hpull|Flat back, pull to the lower ribs.
Pendlay Row|mb|la,lb|B|hpull|Dead stop on the floor every rep.
One-Arm Row|la|mb,bi|DKC|hpull|Drive the elbow toward the hip.
Seated Row|mb|la,bi|CMR|hpull|Chest up, squeeze the shoulder blades.
T-Bar Row|mb|la,bi|BM|hpull|Neutral back, pull to the chest.
Chest-Supported Row|mb|la,sh|DM|hpull|No momentum, pause at the top.
Inverted Row|mb|la,bi|WS|hpull|Body rigid, chest to the bar.
Pull-Up|la|bi,mb|WRM|vpull|Full hang to chin over the bar.
Chin-Up|la|bi|W|vpull|Palms facing you, drive the elbows down.
Lat Pulldown|la|bi,mb|CMR|vpull|Pull to the upper chest, lean back slightly.
Close-Grip Pulldown|la|bi|C|vpull|Elbows tight, full stretch at the top.
Straight-Arm Pulldown|la|ab|CR|vpull|Arms straight, sweep to the thighs.
Pullover|la|ch|DC|vpull|Stretch overhead with the ribs down.
Shrug|tp|fa|BDSMT|calf|Straight up and down, pause at the top.
Dead Hang|fa|la|W|vpull|Shoulders active, breathe and hold.
Biceps Curl|bi|fa|BDCEMR|curl|Elbows pinned, no swinging.
Hammer Curl|bi|fa|DCR|curl|Neutral grip, squeeze at the top.
Preacher Curl|bi|fa|EDM|curl|Full stretch at the bottom, control it.
Incline Curl|bi|fa|D|curl|Let the arms hang behind you for the stretch.
Concentration Curl|bi|fa|D|curl|Elbow on inner thigh, slow negative.
Spider Curl|bi|fa|DE|curl|Chest on an incline pad, arms hang vertical.
Bayesian Curl|bi|fa|C|curl|Face away from the cable, arm behind the body.
Reverse Curl|fa|bi|BEC|curl|Overhand grip, elbows tucked.
Wrist Curl|fa|fa|BD|curl|Slow, full range of motion.
Triceps Pushdown|tr|fa|CR|ext|Elbows at your sides, lock out fully.
Overhead Triceps Extension|tr|sh|DCE|ext|Elbows forward, deep stretch.
Skull Crusher|tr|fa|EDB|ext|Lower to the forehead, elbows still.
Triceps Kickback|tr|sh|DC|ext|Upper arm parallel to the floor.
Close-Grip Bench Press|tr|ch,sh|BS|push|Hands shoulder-width, elbows tucked.
Diamond Push-Up|tr|ch|W|push|Hands form a diamond under the chest.
Bench Dip|tr|ch|W|push|Hips close to the bench, elbows to 90°.
Back Squat|qu|gl,lb|BS|squat|Hips and knees break together, go below parallel.
Front Squat|qu|gl,ab|BK|squat|Elbows high, torso upright.
Goblet Squat|qu|gl|DK|squat|Weight at the chest, sit between your heels.
Hack Squat|qu|gl|MB|squat|Feet mid-platform, full depth.
Leg Press|qu|gl,hm|M|squat|Don't lock the knees, lower back stays on the pad.
Bulgarian Split Squat|qu|gl|DBSW|squat|Lean slightly forward to bias the glutes.
Lunge|qu|gl,hm|DBW|squat|Long step, back knee kisses the floor.
Walking Lunge|qu|gl|DWK|squat|Stay tall, controlled steps.
Reverse Lunge|qu|gl|DBW|squat|Step back, front shin vertical.
Step-Up|qu|gl|DBW|squat|Drive through the top foot only.
Leg Extension|qu|qu|M|squat|Pause at the top, slow lowering.
Sissy Squat|qu|ab|W|squat|Knees forward, hips stay extended.
Pistol Squat|qu|gl|WK|squat|Arms forward for balance.
Box Squat|qu|gl,hm|B|squat|Sit back to the box, stay tight.
Thruster|qu|sh,gl|BDK|squat|One fluid squat-to-press.
Lying Leg Curl|hm|ca|M|hinge|Hips pressed down, squeeze at the top.
Seated Leg Curl|hm|ca|M|hinge|Lean forward for a bigger stretch.
Nordic Curl|hm|gl|W|hinge|Fight gravity on the way down.
Single-Leg RDL|hm|gl|DKW|hinge|Square hips, reach long.
Hip Thrust|gl|hm|BMSW|hinge|Chin tucked, ribs down, squeeze at the top.
Glute Bridge|gl|hm|BWD|hinge|Drive through the heels.
Glute Kickback|gl|hm|CMR|hinge|Squeeze the glute, no lower-back arch.
Hip Abduction|gl|gl|MR|hinge|Pause at full spread.
Kettlebell Swing|gl|hm,lb|KD|hinge|Snap the hips, arms are just ropes.
Clean|qu|gl,tp,hm|BDK|hinge|Triple extension, fast elbows.
Standing Calf Raise|ca|ca|MBDSW|calf|Full stretch at the bottom, pause at the top.
Seated Calf Raise|ca|ca|M|calf|Pause in the stretch.
Plank|ab|ob|W|core|Squeeze the glutes, ribs down.
Side Plank|ob|ab|W|core|Stack the hips, don't sag.
Crunch|ab|ob|WCM|core|Curl the ribs toward the pelvis.
Hanging Leg Raise|ab|ob|W|core|No swinging, tilt the pelvis at the top.
Woodchop|ob|ab|CR|core|Rotate through the torso, arms straight.
Russian Twist|ob|ab|WD|core|Lean back, rotate the shoulders.
Ab Wheel Rollout|ab|la|W|core|Ribs down, don't let the hips sag.
Dead Bug|ab|ob|W|core|Lower back glued to the floor.
Pallof Press|ob|ab|CR|core|Resist rotation, press straight out.
Bicycle Crunch|ob|ab|W|core|Elbow to opposite knee, slow.
Decline Sit-Up|ab|ob|WD|core|Controlled, don't yank the neck.
Mountain Climber|ab|sh,qu|W|core|Drive the knees fast, hips level.
Burpee|qu|ch,ab|W|squat|Chest to the floor, jump at the top.
Turkish Get-Up|sh|ab,gl|KD|press|Eyes on the weight, move slowly.
Farmer's Carry|fa|tp,ab|DKT|calf|Tall posture, short quick steps.
Sled Push|qu|gl,ca|M|squat|Low body angle, drive with the legs.
''';

String slug(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

final List<Exercise> builtinExercises = () {
  final out = <Exercise>[];
  for (final line in _data.trim().split('\n')) {
    final f = line.split('|');
    final p = [for (final c in f[1].split(',')) _mc[c]!];
    final s = [for (final c in f[2].split(',')) _mc[c]!]..removeWhere(p.contains);
    for (final code in f[3].split('')) {
      final eq = equipNames[code]!;
      final name = code == 'W' ? f[0] : '$eq ${f[0]}';
      out.add(Exercise(slug(name), name, eq, p, s, f[4], f[5], base: f[0]));
    }
  }
  return out;
}();
