import 'package:flutter/material.dart';

import '../art.dart';
import '../exercises.dart';
import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

class LibraryScreen extends StatefulWidget {
  final bool pick;
  const LibraryScreen({super.key, this.pick = false});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String q = '';
  Muscle? m;
  String? eq;

  Future<void> _addCustom() async {
    final name = TextEditingController();
    var mus = Muscle.chest;
    var equip = 'Barbell';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(tr('CUSTOM EXERCISE'), style: bebas(28)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                onChanged: (_) => set(() {}),
                decoration: InputDecoration(labelText: tr('Name')),
              ),
              Builder(builder: (_) {
                final d = name.text.trim().length < 3 ? null : app.detectExercise(name.text);
                return d == null
                    ? const SizedBox(height: 8)
                    : Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [const Icon(Icons.auto_awesome, color: lime, size: 16), const SizedBox(width: 6), Expanded(child: Text(tr('Detected: {0}', [d.name]), style: const TextStyle(color: lime, fontSize: 12)))]));
              }),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                initialValue: mus,
                decoration: InputDecoration(labelText: tr('Main muscle')),
                items: [for (final x in Muscle.values) DropdownMenuItem(value: x, child: Text(x.label))],
                onChanged: (v) => set(() => mus = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                initialValue: equip,
                decoration: InputDecoration(labelText: tr('Equipment')),
                items: [for (final x in equipNames.values) DropdownMenuItem(value: x, child: Text(eqName(x)))],
                onChanged: (v) => set(() => equip = v!),
              ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Create')))],
        ),
      ),
    );
    final text = name.text.trim();
    if (ok != true || text.isEmpty || !mounted) return;
    final d = app.detectExercise(text);
    var useDetected = false;
    if (d != null) {
      useDetected = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: GradText(tr('DID YOU MEAN?'), bebas(30)),
              content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('We found this exercise in the library:'), style: small),
                const SizedBox(height: 10),
                Center(child: ExerciseDemo(d.pattern, size: 120)),
                Text(d.name.toUpperCase(), style: bebas(26, cyan)),
                Text([...d.primary, ...d.secondary].map((m) => m.label).join(' · '), style: small),
              ]),
              actionsOverflowDirection: VerticalDirection.up,
              actionsOverflowButtonSpacing: 6,
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Add "{0}" as custom', [text]))),
                NeonButton(tr('USE THIS ONE'), onTap: () => Navigator.pop(c, true)),
              ],
            ),
          ) ??
          false;
    }
    final id = useDetected ? d!.id : app.addCustom(text, mus, equip);
    if (!mounted) return;
    if (widget.pick) return Navigator.pop(context, id);
    setState(() {});
    if (useDetected) Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseDetail(d!)));
  }

  @override
  Widget build(BuildContext context) {
    final list = app.exercises
        .where((e) => (q.isEmpty || e.name.toLowerCase().contains(q.toLowerCase()) || e.nameEn.toLowerCase().contains(q.toLowerCase())) && (m == null || e.primary.contains(m) || e.secondary.contains(m)) && (eq == null || e.equip == eq))
        .toList();
    // smart search: no plain match → try detection (other languages, typos, abbreviations)
    final smart = list.isEmpty && q.trim().length >= 3 ? app.detectExercise(q) : null;
    if (smart != null) list.add(smart);
    return Screen(
      widget.pick ? tr('Add exercise') : tr('Exercises'),
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(hintText: tr('Search {0} exercises', [app.exercises.length]), prefixIcon: const Icon(Icons.search_rounded)),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                for (final x in Muscle.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(label: Text(x.label), selected: m == x, onSelected: (s) => setState(() => m = s ? x : null)),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: [
                for (final x in equipNames.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(label: Text(eqName(x)), selected: eq == x, onSelected: (s) => setState(() => eq = s ? x : null)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final e = list[i];
                return Glass(
                  glow: heat(.2 + e.primary.first.index / 18),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  onTap: () => widget.pick ? Navigator.pop(context, e.id) : Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseDetail(e))),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: heat(.2 + e.primary.first.index / 18)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${e.primary.map((m) => m.label).join(', ')} · ${eqName(e.equip)}${e.custom ? ' · ${tr('custom')}' : ''}', style: small),
                          ],
                        ),
                      ),
                      Icon(widget.pick ? Icons.add_circle_rounded : Icons.chevron_right_rounded, color: widget.pick ? lime : muted),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      fab: FloatingActionButton.extended(
        onPressed: _addCustom,
        backgroundColor: pink,
        icon: const Icon(Icons.add),
        label: Text(tr('CUSTOM'), style: bebas(18)),
      ),
    );
  }
}

class ExerciseDetail extends StatelessWidget {
  final Exercise e;
  const ExerciseDetail(this.e, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = app.progress(e.id), b = app.bests(e.id);
    return Screen(
      e.name,
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SpringIn(
            0,
            Glass(
              glow: cyan,
              child: Column(
                children: [
                  Center(child: ExerciseDemo(e.pattern, size: 220)),
                  Text(eqName(e.equip).toUpperCase(), style: bebas(18, muted)),
                ],
              ),
            ),
          ),
          SpringIn(
            1,
            Glass(
              child: Column(
                children: [
                  title(tr('Target muscles')),
                  BodyMap(primary: e.primary.toSet(), secondary: e.secondary.toSet(), height: 280),
                  const SizedBox(height: 8),
                  for (final (l, ms, c) in [(tr('MAIN'), e.primary, pink), (tr('ALSO WORKS'), e.secondary, cyan)])
                    if (ms.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(width: 96, child: Padding(padding: const EdgeInsets.only(top: 8), child: Text(l, style: bebas(16, c)))),
                          Expanded(
                            child: Wrap(spacing: 6, runSpacing: 6, children: [for (final m in ms) Chip(label: Text(m.label), backgroundColor: c.withValues(alpha: .25), visualDensity: VisualDensity.compact)]),
                          ),
                        ]),
                      ),
                ],
              ),
            ),
          ),
          SpringIn(
            2,
            Glass(
              glow: lime,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title(tr('Form tips'), colors: cl),
                  for (final t in [e.tip, tr('Control the lowering phase (2–3 s).'), tr('Stop 1–2 reps before form breaks down.')]) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('•  $t')),
                ],
              ),
            ),
          ),
          if (p.length >= 2)
            SpringIn(
              3,
              Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title(tr('Estimated 1RM'), trailing: Text(app.w(p.last.$2), style: bebas(22, lime))),
                    areaChart([for (final x in p) app.disp(x.$2)], labels: [for (final x in p) dateStr(x.$1)]),
                  ],
                ),
              ),
            ),
          if (b.isNotEmpty)
            SpringIn(
              4,
              Glass(
                glow: gold,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title(tr('Personal records'), colors: fire),
                    for (final x in b.entries)
                      ListTile(
                        dense: true,
                        title: Text(tr(x.key)),
                        subtitle: Text(dateStr(x.value.date)),
                        trailing: Text(x.value.label, style: bebas(20, gold)),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
