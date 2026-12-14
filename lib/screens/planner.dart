import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'routines.dart';

const dayKeys = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String dayShort(int weekday) => tr(dayKeys[weekday - 1]).substring(0, 3).toUpperCase();

/// Weekly sets per muscle for the planned week (primary 1, secondary ½).
Map<Muscle, double> planVolume() {
  final m = {for (final x in Muscle.values) x: 0.0};
  for (var d = 1; d <= 7; d++) {
    for (final e in app.routineFor(d)?.ex ?? <RtEx>[]) {
      final x = app.ex(e.ex);
      for (final p in x.primary) {
        m[p] = m[p]! + e.sets;
      }
      for (final s in x.secondary) {
        m[s] = m[s]! + e.sets / 2;
      }
    }
  }
  return m;
}

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  void _pickDay(BuildContext context, int d) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (c) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          GradText(tr(dayKeys[d - 1]).toUpperCase(), bebas(36)),
          const SizedBox(height: 10),
          NeonButton(tr('NEW WORKOUT FOR THIS DAY'), icon: Icons.add_rounded, expand: true, onTap: () {
            Navigator.pop(c);
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => RoutineEditor(Routine(uid(), '${tr(dayKeys[d - 1])} ${tr('Workout').toLowerCase()}', []), onSaved: (r) {
                          app.week[d - 1] = r.id;
                          app.programStart ??= DateTime.now();
                          app.save();
                        })));
          }),
          const SizedBox(height: 10),
          Glass(
            glow: cyan,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              app.week[d - 1] = null;
              app.save();
              Navigator.pop(c);
            },
            child: Row(children: [const Text('😴  ', style: TextStyle(fontSize: 22)), Text(tr('REST DAY'), style: bebas(22))]),
          ),
          for (final r in app.routines)
            Glass(
              glow: app.week[d - 1] == r.id ? lime : purple,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () {
                app.week[d - 1] = r.id;
                app.programStart ??= DateTime.now();
                app.save();
                Navigator.pop(c);
              },
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.name.toUpperCase(), style: bebas(22)),
                Text(r.ex.map((e) => app.ex(e.ex).name).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
              ]),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final vol = planVolume(), now = DateTime.now(), ws = weekStart(now);
          final mus = Muscle.values.where((m) => vol[m]! > 0).toList()..sort((a, b) => vol[b]!.compareTo(vol[a]!));
          return Screen(
            tr('Week plan'),
            ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
              Glass(
                glow: cyan,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    GradText(tr('PROGRAM WEEK {0}', [app.programWeek]), bebas(28), colors: cl),
                    const Spacer(),
                    if (app.isDeloadWeek) Text(tr('DELOAD'), style: bebas(20, gold)),
                  ]),
                  const SizedBox(height: 8),
                  Text(tr('Deload week every'), style: small),
                  Wrap(spacing: 6, children: [
                    for (final n in [0, 4, 6, 8])
                      ChoiceChip(
                        label: Text(n == 0 ? tr('Off') : tr('{0} weeks', [n])),
                        selected: app.deloadEvery == n,
                        onSelected: (_) {
                          app.deloadEvery = n;
                          app.programStart ??= DateTime.now();
                          app.save();
                        },
                      ),
                  ]),
                  const SizedBox(height: 6),
                  Text(tr('Weights go up automatically each time you hit all reps. Miss twice → 10% back-off. Deload weeks use 60% weight and half the sets.'), style: small.copyWith(fontSize: 11)),
                ]),
              ),
              for (var d = 1; d <= 7; d++)
                SpringIn(
                  d,
                  () {
                    final r = app.routineFor(d), date = ws.add(Duration(days: d - 1)), isToday = d == now.weekday, done = app.doneOn(date);
                    final sets = r?.ex.fold(0, (a, e) => a + e.sets) ?? 0;
                    return Glass(
                      glow: isToday ? lime : r == null ? cyan : purple,
                      border: isToday ? const [lime, cyan, Colors.white12] : null,
                      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                      onTap: () => _pickDay(context, d),
                      child: Row(children: [
                        SizedBox(
                          width: 62,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(dayShort(d), style: bebas(26, isToday ? lime : Colors.white)),
                            Text(dateStr(date), style: small.copyWith(fontSize: 10)),
                          ]),
                        ),
                        Expanded(
                          child: r == null
                              ? Text('😴 ${tr('REST DAY')}', style: bebas(20, muted))
                              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(r.name.toUpperCase(), style: bebas(22), overflow: TextOverflow.ellipsis),
                                  Text(tr('{0} exercises · {1} sets', [r.ex.length, sets]), style: small),
                                ]),
                        ),
                        if (done) const Icon(Icons.check_circle_rounded, color: lime),
                        if (r != null)
                          IconButton(
                            icon: const Icon(Icons.edit_rounded, size: 20),
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineEditor(r))),
                          ),
                      ]),
                    );
                  }(),
                ),
              if (mus.isNotEmpty)
                Glass(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    title(tr('Planned sets per muscle')),
                    for (final m in mus)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          SizedBox(width: 96, child: Text(m.label, style: small)),
                          Expanded(child: bar(vol[m]! / 20, colors: vol[m]! < 8 ? const [orange, gold] : cl)),
                          SizedBox(width: 40, child: Text(app.num(vol[m]!), textAlign: TextAlign.right, style: bebas(18))),
                        ]),
                      ),
                    Text(tr('Orange = under 8 sets/week. Aim for 10–20 for growth.'), style: small.copyWith(fontSize: 11)),
                  ]),
                ),
            ]),
          );
        },
      );
}

/// Weekday (1-7) when [r] is next planned, from today on.
int nextDay(Routine r) {
  final now = DateTime.now();
  for (var i = 0; i < 7; i++) {
    final d = now.add(Duration(days: i));
    if (app.routineFor(d.weekday)?.id == r.id && !(i == 0 && app.doneOn(d))) return d.weekday;
  }
  return now.weekday;
}

/// Home "Today" card: today's planned workout with prefilled weights, rest day info, and a week strip.
class TodayCard extends StatelessWidget {
  final VoidCallback onStart;
  const TodayCard({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now(), r = app.today, done = app.doneOn(now), ws = weekStart(now), next = app.nextRoutine;
    void plan() => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerScreen()));
    final Widget body;
    if (!app.hasPlan) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('No week plan yet. Pick a workout for each day and IRONPULSE fills in your weights.'), style: small),
        const SizedBox(height: 12),
        NeonButton(tr('PLAN MY WEEK'), icon: Icons.calendar_month_rounded, colors: const [gold, orange], expand: true, onTap: plan),
      ]);
    } else if (r == null || done) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(done ? '✅ ${tr('DONE FOR TODAY')}' : '😴 ${tr('REST DAY')}', style: bebas(34, done ? lime : cyan)),
        Text(done ? tr('Great work. Eat, hydrate, sleep.') : tr('Recover: light walk, stretching, 8h sleep.'), style: small),
        if (next != null) ...[
          const SizedBox(height: 8),
          Text('${tr('NEXT')}: ${next.name.toUpperCase()} · ${dayShort(nextDay(next))}', style: bebas(18, muted)),
        ],
      ]);
    } else {
      final dl = app.isDeloadWeek;
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.name.toUpperCase(), style: bebas(34)),
        if (dl) Text('⚠ ${tr('DELOAD WEEK: 60% weight, half the sets')}', style: const TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        for (final e in r.ex.take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Row(children: [
              Expanded(child: Text(app.ex(e.ex).name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
              Text(
                '${dl ? (e.sets / 2).ceil() : e.sets}×${e.reps}${app.planned(e) > 0 ? '  ${app.w(dl ? app.roundKg(app.planned(e) * .6) : app.planned(e))}' : ''}',
                style: bebas(18, cyan),
              ),
            ]),
          ),
        if (r.ex.length > 6) Text('+${r.ex.length - 6}', style: small),
        const SizedBox(height: 10),
        NeonButton(app.active == null ? tr('START') : tr('RESUME'), icon: Icons.play_arrow_rounded, expand: true, onTap: onStart),
      ]);
    }
    return Glass(
      glow: lime,
      border: const [lime, cyan, Colors.white12],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GradText('${tr('TODAY')} · ${tr(dayKeys[now.weekday - 1]).toUpperCase()}', bebas(24), colors: cl),
          const Spacer(),
          InkWell(onTap: plan, child: Padding(padding: const EdgeInsets.all(4), child: Text(tr('WEEK PLAN'), style: bebas(16, gold)))),
        ]),
        const SizedBox(height: 8),
        body,
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var d = 1; d <= 7; d++)
            () {
              final date = ws.add(Duration(days: d - 1)), has = app.routineFor(d) != null, ok = app.doneOn(date), isToday = d == now.weekday;
              return Column(children: [
                Text(dayShort(d).substring(0, 2), style: bebas(13, isToday ? lime : muted)),
                const SizedBox(height: 4),
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: ok ? const LinearGradient(colors: cl) : null,
                    color: ok ? null : has ? pink.withValues(alpha: .18) : faint,
                    border: Border.all(color: isToday ? Colors.white : has ? pink : Colors.transparent, width: isToday ? 2 : 1),
                  ),
                  child: ok ? const Icon(Icons.check_rounded, size: 18, color: bg) : has ? const Icon(Icons.fitness_center_rounded, size: 14) : null,
                ),
              ]);
            }(),
        ]),
      ]),
    );
  }
}

/// Lets the user type any increase (per successful workout) for a routine exercise; empty = default.
Future<void> editInc(BuildContext context, RtEx e) async {
  final c = TextEditingController(text: e.inc == null ? '' : app.num(app.disp(e.inc!)));
  final r = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(tr('INCREASE PER WORKOUT'), style: bebas(28)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(app.ex(e.ex).name, style: small),
        const SizedBox(height: 12),
        TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: bebas(30),
          decoration: InputDecoration(prefixText: '+ ', suffixText: app.unit, hintText: tr('Default: {0}', [app.num(app.disp(app.defaultInc(e)))])),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          for (final v in app.lb ? [1.0, 2.5, 5.0, 10.0] : [0.5, 1.0, 1.25, 2.5, 5.0]) ActionChip(label: Text('+${app.num(v)}'), onPressed: () => c.text = app.num(v)),
        ]),
        const SizedBox(height: 8),
        Text(tr('Added every time you hit all target reps. Leave empty to use the default.'), style: small.copyWith(fontSize: 11)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, ''), child: Text(tr('Use default'))),
        TextButton(onPressed: () => Navigator.pop(d, c.text), child: Text(tr('Save'))),
      ],
    ),
  );
  if (r == null) return;
  final v = double.tryParse(r.replaceAll(',', '.'));
  e.inc = v == null ? null : app.fromDisp(v.clamp(0, 50).toDouble());
  app.save();
}
