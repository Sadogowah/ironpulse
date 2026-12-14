import 'package:flutter/material.dart';

import '../main.dart';
import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'library.dart';
import 'planner.dart';

class RoutinesScreen extends StatelessWidget {
  const RoutinesScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Screen(
      tr('Routines'),
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          NeonButton(tr('WEEK PLAN'), icon: Icons.calendar_month_rounded, colors: const [gold, orange], expand: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerScreen()))),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NeonButton(
                  tr('GENERATE PLAN'),
                  icon: Icons.auto_awesome,
                  colors: cl,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlanGenerator())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NeonButton(
                  tr('NEW'),
                  icon: Icons.add_rounded,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineEditor(Routine(uid(), tr('New Routine'), [])))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (app.routines.isEmpty)
            Padding(
              padding: const EdgeInsets.all(30),
              child: Text(tr('No routines yet — generate a plan or build your own.'), textAlign: TextAlign.center, style: small),
            ),
          for (final (i, r) in app.routines.indexed)
            SpringIn(
              i,
              Glass(
                glow: r == app.nextRoutine ? lime : purple,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(r.name.toUpperCase(), style: bebas(26))),
                        if (r == app.nextRoutine) Text('${tr('NEXT')}  ', style: bebas(16, lime)),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineEditor(r))),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: pink),
                          onPressed: () {
                            app.routines.remove(r);
                            app.save();
                          },
                        ),
                      ],
                    ),
                    for (final e in r.ex) Text('${e.sets} × ${e.reps}   ${app.ex(e.ex).name}', style: small),
                    const SizedBox(height: 10),
                    NeonButton(
                      tr('START'),
                      icon: Icons.play_arrow_rounded,
                      onTap: () {
                        if (app.active == null) app.startWorkout(r);
                        openWorkout(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class RoutineEditor extends StatefulWidget {
  final Routine r;
  final void Function(Routine)? onSaved;
  const RoutineEditor(this.r, {super.key, this.onSaved});
  @override
  State<RoutineEditor> createState() => _RoutineEditorState();
}

class _RoutineEditorState extends State<RoutineEditor> {
  late final r = Routine(widget.r.id, widget.r.name, [for (final e in widget.r.ex) RtEx(e.ex, e.sets, e.reps, kg: e.kg, inc: e.inc, fails: e.fails)]);

  Widget _step(String l, int v, void Function(int) f) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove_circle_outline, size: 20), onPressed: () => setState(() => f(-1))),
      Text('$v $l', style: bebas(18)),
      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add_circle_outline, size: 20), onPressed: () => setState(() => f(1))),
    ],
  );

  @override
  Widget build(BuildContext context) => Screen(
    tr('Edit routine'),
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextFormField(
          initialValue: r.name,
          style: bebas(28),
          onChanged: (v) => r.name = v,
          decoration: InputDecoration(labelText: tr('Name')),
        ),
        const SizedBox(height: 16),
        for (final e in r.ex)
          Glass(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(app.ex(e.ex).name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => r.ex.remove(e))),
                  ],
                ),
                Wrap(children: [_step(tr('sets'), e.sets, (d) => e.sets = (e.sets + d).clamp(1, 10)), _step(tr('reps'), e.reps, (d) => e.reps = (e.reps + d).clamp(1, 50))]),
                Padding(
                  padding: const EdgeInsets.only(right: 10, bottom: 4),
                  child: Row(children: [
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        initialValue: app.planned(e) > 0 ? app.num(app.disp(app.planned(e))) : '',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: bebas(20),
                        decoration: InputDecoration(labelText: tr('Weight'), suffixText: app.unit, hintText: tr('auto')),
                        onChanged: (v) => e.kg = app.fromDisp(double.tryParse(v.replaceAll(',', '.')) ?? 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Text(tr('+/week'), style: small),
                        for (final inc in app.lb ? [0.0, 2.5, 5.0, 10.0] : [0.0, 1.25, 2.5, 5.0])
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(app.num(inc)),
                            selected: (app.disp(app.incOf(e)) - inc).abs() < .1,
                            onSelected: (_) => setState(() => e.inc = app.fromDisp(inc)),
                          ),
                      ]),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        NeonButton(
          tr('ADD EXERCISE'),
          icon: Icons.add,
          colors: cl,
          expand: true,
          onTap: () async {
            final id = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const LibraryScreen(pick: true)));
            if (id != null) setState(() => r.ex.add(RtEx(id, 3, 10)));
          },
        ),
        const SizedBox(height: 12),
        NeonButton(
          tr('SAVE ROUTINE'),
          icon: Icons.check_rounded,
          expand: true,
          onTap: () {
            final i = app.routines.indexWhere((x) => x.id == r.id);
            i < 0 ? app.routines.add(r) : app.routines[i] = r;
            widget.onSaved?.call(r);
            app.save();
            Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}

class PlanGenerator extends StatefulWidget {
  const PlanGenerator({super.key});
  @override
  State<PlanGenerator> createState() => _PlanGeneratorState();
}

class _PlanGeneratorState extends State<PlanGenerator> {
  String goal = 'Muscle', equip = 'Full gym';
  int days = 4;
  late List<Routine> plan = app.generatePlan(goal, days, equip);

  void _regen() => setState(() => plan = app.generatePlan(goal, days, equip));

  Widget _chips(String label, List<String> opts, String v, void Function(String) f) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: bebas(18, muted)),
      Wrap(
        spacing: 8,
        children: [for (final o in opts) ChoiceChip(label: Text(tr(o)), selected: v == o, onSelected: (_) => f(o))],
      ),
      const SizedBox(height: 12),
    ],
  );

  @override
  Widget build(BuildContext context) => Screen(
    tr('Plan generator'),
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Glass(
          glow: cyan,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _chips(tr('Goal'), ['Strength', 'Muscle', 'Fat loss'], goal, (o) {
                goal = o;
                _regen();
              }),
              _chips(tr('Equipment'), ['Full gym', 'Dumbbells', 'Bodyweight'], equip, (o) {
                equip = o;
                _regen();
              }),
              Text(tr('DAYS PER WEEK: {0}', [days]), style: bebas(18, muted)),
              Slider(
                value: days.toDouble(),
                min: 2,
                max: 6,
                divisions: 4,
                activeColor: pink,
                onChanged: (v) {
                  days = v.round();
                  _regen();
                },
              ),
              Text(
                days <= 3
                    ? tr('Split: FULL BODY')
                    : days == 4
                    ? tr('Split: UPPER / LOWER')
                    : tr('Split: PUSH / PULL / LEGS'),
                style: bebas(22, lime),
              ),
            ],
          ),
        ),
        for (final (i, r) in plan.indexed)
          SpringIn(
            i,
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${tr('DAY {0}', [i + 1])} · ${r.name.toUpperCase()}', style: bebas(22, cyan)),
                  for (final e in r.ex) Text('${e.sets} × ${e.reps}   ${app.ex(e.ex).name}', style: small),
                ],
              ),
            ),
          ),
        NeonButton(
          tr('SAVE PLAN'),
          icon: Icons.check_rounded,
          expand: true,
          onTap: () async {
            final replace =
                app.routines.isEmpty ||
                (await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        content: Text(tr('Replace your current routines with this plan?')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Add to them'))),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Replace'))),
                        ],
                      ),
                    ) ??
                    false);
            if (replace) {
              app.routines = plan;
              app.rotation = 0;
              app.assignPlan(plan);
            } else {
              app.routines.addAll(plan);
              if (!app.hasPlan) app.assignPlan(plan);
            }
            app.save();
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}
