import 'package:flutter/material.dart';

import '../art.dart';
import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'body.dart';
import 'home.dart';

class StatsTab extends StatelessWidget {
  const StatsTab({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(
            children: [
              GradText(tr('PROGRESS'), bebas(40)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => push(context, const BodyScreen()),
                icon: const Icon(Icons.monitor_weight_rounded, color: lime),
                label: Text(tr('BODY'), style: bebas(18, lime)),
              ),
            ],
          ),
        ),
        TabBar(
          tabs: [
            Tab(text: tr('OVERVIEW')),
            Tab(text: tr('LIFTS')),
            Tab(text: tr('PR BOARD')),
          ],
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: app,
            builder: (_, _) => const TabBarView(children: [_Overview(), _Lifts(), _PRBoard()]),
          ),
        ),
      ],
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview();
  @override
  Widget build(BuildContext context) {
    final vol = app.weeklyVolume().map(app.disp).toList();
    final now = DateTime.now(), ws = weekStart(now);
    final week = app.muscleSets(ws), month = app.muscleSets(ws.subtract(const Duration(days: 28)));
    final radar = {for (final g in muscleGroups.entries) g.key: g.value.fold(0.0, (a, m) => a + month[m]!)};
    final total = app.workouts.fold(0.0, (a, w) => a + w.volume);
    var i = 0;
    return ListView(
      cacheExtent: 1500,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      children: [
        SpringIn(
          i++,
          Glass(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Stat(tr('Workouts'), app.workouts.length.toDouble()),
                Stat(tr('{0} lifted', [app.unit]), app.disp(total), compact: true, colors: pp),
                Stat(tr('Best streak'), app.bestStreak.toDouble(), colors: fire),
              ],
            ),
          ),
        ),
        SpringIn(
          i++,
          Glass(
            glow: pink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title(tr('Weekly volume ({0})', [app.unit])),
                barChart(vol, labels: [for (var k = vol.length - 1; k >= 0; k--) k == 0 ? tr('NOW') : '-${k}W']),
              ],
            ),
          ),
        ),
        SpringIn(
          i++,
          Glass(
            glow: cyan,
            child: Column(
              children: [
                title(tr('Muscle balance · 4 weeks'), colors: cl),
                radarChart(radar),
              ],
            ),
          ),
        ),
        SpringIn(
          i++,
          Glass(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title(tr('Sets per muscle · this week')),
                for (final m in Muscle.values.where((m) => week[m]! > 0).toList()..sort((a, b) => week[b]!.compareTo(week[a]!)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(width: 92, child: Text(m.label, style: small)),
                        Expanded(child: bar(week[m]! / 20, colors: [heat(.2), heat((week[m]! / 16).clamp(0, 1))])),
                        SizedBox(
                          width: 40,
                          child: Text(app.num(week[m]!), textAlign: TextAlign.right, style: bebas(18)),
                        ),
                      ],
                    ),
                  ),
                if (week.values.every((v) => v == 0)) Text(tr('No sets this week yet. Go train!'), style: small),
                const SizedBox(height: 4),
                Text(tr('Aim for 10–20 hard sets per muscle per week.'), style: small.copyWith(fontSize: 11)),
              ],
            ),
          ),
        ),
        SpringIn(
          i++,
          Glass(
            child: Column(
              children: [
                title(tr('Muscle heatmap')),
                BodyMap(heat: app.weekHeat, height: 300, info: (m) => tr('{0} SETS', [app.num(week[m]!)])),
              ],
            ),
          ),
        ),
        SpringIn(
          i++,
          Glass(
            glow: lime,
            child: Column(
              children: [
                title(tr('Training calendar'), colors: cl),
                CalendarHeat(app.calendar, weeks: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Lifts extends StatefulWidget {
  const _Lifts();
  @override
  State<_Lifts> createState() => _LiftsState();
}

class _LiftsState extends State<_Lifts> {
  String? sel;
  @override
  Widget build(BuildContext context) {
    final ids = app.performed();
    if (ids.isEmpty) return Center(child: Text(tr('Finish a workout to track lifts'), style: small));
    final id = ids.contains(sel) ? sel! : ids.first;
    final p = app.progress(id), sug = app.suggestion(id), b = app.bests(id);
    return ListView(
      cacheExtent: 1500,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      children: [
        DropdownButtonFormField<String>(
          initialValue: id,
          isExpanded: true,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.fitness_center_rounded)),
          items: [for (final x in ids) DropdownMenuItem(value: x, child: Text(app.ex(x).name))],
          onChanged: (v) => setState(() => sel = v),
        ),
        const SizedBox(height: 14),
        Glass(
          key: ValueKey(id),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('ESTIMATED 1RM'), style: bebas(18, muted)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => const LinearGradient(colors: cl).createShader(r),
                    child: Roll(app.disp(p.last.$2), bebas(64), dec: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 6),
                    child: Text(app.unit.toUpperCase(), style: bebas(22, muted)),
                  ),
                  const Spacer(),
                  if (p.length > 1) Text('${p.last.$2 >= p.first.$2 ? '+' : ''}${app.num(app.disp(p.last.$2 - p.first.$2))} ${app.unit}', style: bebas(22, p.last.$2 >= p.first.$2 ? lime : pink)),
                ],
              ),
              const SizedBox(height: 10),
              areaChart([for (final x in p) app.disp(x.$2)], labels: [for (final x in p) dateStr(x.$1)]),
            ],
          ),
        ),
        Glass(
          glow: pink,
          key: ValueKey('t$id'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title(tr('Top set weight')),
              areaChart([for (final x in p) app.disp(x.$3)], colors: pp, labels: [for (final x in p) dateStr(x.$1)]),
            ],
          ),
        ),
        if (sug != null)
          Glass(
            glow: lime,
            child: Row(
              children: [
                const Icon(Icons.trending_up_rounded, color: lime),
                const SizedBox(width: 10),
                Expanded(child: Text(sug)),
              ],
            ),
          ),
        if (app.plateau(id))
          Glass(
            glow: gold,
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: gold),
                const SizedBox(width: 10),
                Expanded(child: Text(tr('Plateau detected. {0}', [app.plateauTip(id)]))),
              ],
            ),
          ),
        Glass(glow: gold, child: _bestGrid(b)),
      ],
    );
  }
}

Widget _bestGrid(Map<String, Best> b) => GridView.count(
  padding: EdgeInsets.zero,
  crossAxisCount: 2,
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
  childAspectRatio: 1.9,
  children: [
    for (final e in b.entries)
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(tr(e.key).toUpperCase(), style: small.copyWith(fontSize: 10, letterSpacing: 1)),
          GradText(e.value.label, bebas(22), colors: fire),
          Text(dateStr(e.value.date), style: small.copyWith(fontSize: 10)),
        ],
      ),
  ],
);

class _PRBoard extends StatelessWidget {
  const _PRBoard();
  @override
  Widget build(BuildContext context) {
    final ids = app.performed();
    if (ids.isEmpty) return Center(child: Text(tr('Your PRs will show up here'), style: small));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      itemCount: ids.length,
      itemBuilder: (_, i) => SpringIn(
        i,
        Glass(
          glow: gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: gold),
                  const SizedBox(width: 8),
                  Expanded(child: Text(app.ex(ids[i]).name.toUpperCase(), style: bebas(22))),
                ],
              ),
              _bestGrid(app.bests(ids[i])),
            ],
          ),
        ),
      ),
    );
  }
}

class PRBoardScreen extends StatelessWidget {
  const PRBoardScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(tr('PR BOARD'), const _PRBoard());
}
