import 'package:flutter/material.dart';

import '../art.dart';
import '../exercises.dart';
import '../models.dart';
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
          title: Text('CUSTOM EXERCISE', style: bebas(28)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                initialValue: mus,
                decoration: const InputDecoration(labelText: 'Main muscle'),
                items: [for (final x in Muscle.values) DropdownMenuItem(value: x, child: Text(x.label))],
                onChanged: (v) => set(() => mus = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField(
                initialValue: equip,
                decoration: const InputDecoration(labelText: 'Equipment'),
                items: [for (final x in equipNames.values) DropdownMenuItem(value: x, child: Text(x))],
                onChanged: (v) => set(() => equip = v!),
              ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Create'))],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) setState(() => app.addCustom(name.text.trim(), mus, equip));
  }

  @override
  Widget build(BuildContext context) {
    final list = app.exercises
        .where((e) => (q.isEmpty || e.name.toLowerCase().contains(q.toLowerCase())) && (m == null || e.primary.contains(m) || e.secondary.contains(m)) && (eq == null || e.equip == eq))
        .toList();
    return Screen(
      widget.pick ? 'Add exercise' : 'Exercises',
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(hintText: 'Search ${app.exercises.length} exercises', prefixIcon: const Icon(Icons.search_rounded)),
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
                    child: ChoiceChip(label: Text(x), selected: eq == x, onSelected: (s) => setState(() => eq = s ? x : null)),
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
                            Text('${e.primary.map((m) => m.label).join(', ')} · ${e.equip}${e.custom ? ' · custom' : ''}', style: small),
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
        label: Text('CUSTOM', style: bebas(18)),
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
                  Text(e.equip.toUpperCase(), style: bebas(18, muted)),
                ],
              ),
            ),
          ),
          SpringIn(
            1,
            Glass(
              child: Column(
                children: [
                  title('Target muscles'),
                  BodyMap(primary: e.primary.toSet(), secondary: e.secondary.toSet(), height: 280),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final m in e.primary) Chip(label: Text(m.label), backgroundColor: pink.withValues(alpha: .3)),
                      for (final m in e.secondary) Chip(label: Text(m.label), backgroundColor: cyan.withValues(alpha: .2)),
                    ],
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
                  title('Form tips', colors: cl),
                  for (final t in [e.tip, 'Control the lowering phase (2–3 s).', 'Stop 1–2 reps before form breaks down.']) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('•  $t')),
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
                    title('Estimated 1RM', trailing: Text(app.w(p.last.$2), style: bebas(22, lime))),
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
                    title('Personal records', colors: fire),
                    for (final x in b.entries)
                      ListTile(
                        dense: true,
                        title: Text(x.key),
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
