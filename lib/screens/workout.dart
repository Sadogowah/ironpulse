import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'library.dart';
import 'planner.dart';

String clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});
  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> with SingleTickerProviderStateMixin {
  final confetti = ConfettiController(duration: const Duration(milliseconds: 1200));
  late final flash = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  final player = AudioPlayer();
  late final Timer tick;
  int restLeft = 0, restTotal = 1;
  String? prBanner;

  Workout get w => app.active!;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (restLeft > 0 && --restLeft == 0) _restDone();
      });
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    tick.cancel();
    confetti.dispose();
    flash.dispose();
    player.dispose();
    super.dispose();
  }

  void _restDone() {
    if (app.haptics) Vibration.vibrate(pattern: [0, 300, 150, 300, 150, 600]);
    if (app.sound) player.play(AssetSource('beep.wav'));
  }

  void _complete(WEx e, WSet s) {
    setState(() {
      s.done = !s.done;
      if (!s.done) {
        if (s.pr) w.prs--;
        s.pr = false;
        return;
      }
      final prev = app.previous(e.ex), i = e.sets.indexOf(s);
      final p = prev == null || prev.isEmpty ? null : prev[min(i, prev.length - 1)];
      if (s.reps == 0 && p != null) s.reps = p.reps;
      if (s.kg == 0 && p != null) s.kg = p.kg;
      s.rev++;
      HapticFeedback.mediumImpact();
      final prs = app.checkPR(e.ex, s);
      if (prs.isNotEmpty) {
        w.prs++;
        s.pr = true;
        _celebrate('${app.ex(e.ex).name}\n${prs.map(tr).join(' · ')}');
      }
      final idx = w.ex.indexOf(e);
      if (!e.ss || idx == w.ex.length - 1) {
        restTotal = restLeft = s.t == 'W' ? 45 : app.restSec;
      }
    });
    app.save();
  }

  void _celebrate(String what) {
    confetti.play();
    flash.forward(from: 0);
    if (app.haptics) {
      for (var i = 0; i < 5; i++) {
        Future.delayed(Duration(milliseconds: i * 90), HapticFeedback.heavyImpact);
      }
      Vibration.vibrate(pattern: [0, 80, 60, 80, 60, 220]);
    }
    setState(() => prBanner = what);
    Future.delayed(const Duration(milliseconds: 2800), () => mounted ? setState(() => prBanner = null) : null);
  }

  Future<void> _finish() async {
    if (w.ex.every((e) => e.sets.every((s) => !s.done))) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tr('No sets completed')),
          content: Text(tr('Discard this workout?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Keep going'))),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('Discard'), style: TextStyle(color: pink)),
            ),
          ],
        ),
      );
      if (ok == true) {
        app.discard();
        if (mounted) Navigator.pop(context);
      }
      return;
    }
    final done = app.finish();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SummaryScreen(done)));
  }

  Future<void> _rename() async {
    final c = TextEditingController(text: w.name);
    final n = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(tr('Workout name')),
        content: TextField(controller: c, autofocus: true),
        actions: [TextButton(onPressed: () => Navigator.pop(d, c.text), child: Text(tr('Save')))],
      ),
    );
    if (n != null && n.trim().isNotEmpty) setState(() => w.name = n.trim());
    app.save();
  }

  @override
  Widget build(BuildContext context) {
    if (app.active == null) return const Scaffold(backgroundColor: bg);
    return Scaffold(
      backgroundColor: bg,
      body: NeonBg(
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                    child: Row(
                      children: [
                        IconButton(icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32), onPressed: () => Navigator.pop(context)),
                        Expanded(
                          child: GestureDetector(
                            onTap: _rename,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(w.name.toUpperCase(), style: bebas(26), overflow: TextOverflow.ellipsis),
                                Text(
                                  '${clock(w.duration.inSeconds)} · ${app.w(w.ex.fold(0.0, (a, e) => a + e.work.fold(0.0, (b, s) => b + s.vol)))} · ${setsLabel(w.ex.fold(0, (a, e) => a + e.work.length))}',
                                  style: small,
                                ),
                              ],
                            ),
                          ),
                        ),
                        NeonButton(tr('FINISH'), colors: cl, onTap: _finish),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 200),
                      children: [
                        for (final (i, e) in w.ex.indexed) SpringIn(i, _ExCard(e, i, onComplete: _complete, refresh: () => setState(() {}))),
                        NeonButton(
                          tr('ADD EXERCISE'),
                          icon: Icons.add_rounded,
                          expand: true,
                          onTap: () async {
                            final id = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const LibraryScreen(pick: true)));
                            if (id != null) setState(() => app.addExercise(id));
                          },
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(content: Text(tr('Discard this workout?')), actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Keep going'))),
                                TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Discard'), style: const TextStyle(color: pink))),
                              ]),
                            );
                            if (ok != true || !context.mounted) return;
                            app.discard();
                            Navigator.pop(context);
                          },
                          child: Text(tr('Cancel workout'), style: TextStyle(color: pink)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // rest timer
            AnimatedPositioned(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutBack,
              left: 12,
              right: 12,
              bottom: restLeft > 0 ? 20 : -200,
              child: Glass(
                glow: cyan,
                border: const [cyan, lime, Colors.white10],
                child: Row(
                  children: [
                    Ring(
                      restLeft / restTotal,
                      size: 92,
                      stroke: 9,
                      colors: cl,
                      child: Text(clock(restLeft), style: bebas(28)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('REST'), style: bebas(28)),
                          Text(tr('Breathe. Next set loading…'), style: small),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final d in [-15, 15])
                                TextButton(
                                  onPressed: () => setState(() => restLeft = max(1, restLeft + d)),
                                  child: Text(d > 0 ? '+15s' : '-15s', style: bebas(18, cyan)),
                                ),
                              TextButton(
                                onPressed: () => setState(() => restLeft = 0),
                                child: Text(tr('SKIP'), style: bebas(18, pink)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: flash,
                builder: (_, _) => Container(color: Colors.white.withValues(alpha: flash.isAnimating ? (1 - flash.value) * .75 : 0)),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 45,
                maxBlastForce: 40,
                gravity: .25,
                colors: const [pink, purple, cyan, lime, gold],
              ),
            ),
            IgnorePointer(
              child: Center(
                child: AnimatedScale(
                  scale: prBanner == null ? 0 : 1,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.elasticOut,
                  child: Glass(
                    glow: gold,
                    border: fire,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.emoji_events_rounded, color: gold, size: 56),
                        GradText(tr('NEW PR!'), bebas(58), colors: fire),
                        Text(prBanner ?? '', textAlign: TextAlign.center, style: bebas(20)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _typeColors = {'N': Colors.white, 'W': gold, 'D': purple, 'F': pink};

class _ExCard extends StatelessWidget {
  final WEx e;
  final int idx;
  final void Function(WEx, WSet) onComplete;
  final VoidCallback refresh;
  const _ExCard(this.e, this.idx, {required this.onComplete, required this.refresh});

  @override
  Widget build(BuildContext context) {
    final x = app.ex(e.ex), prev = app.previous(e.ex), sug = app.suggestion(e.ex), w = app.active!;
    final inSS = e.ss || (idx > 0 && w.ex[idx - 1].ss);
    var n = 0;
    return Glass(
      glow: inSS ? purple : cyan,
      border: inSS ? const [purple, pink, purple] : null,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (inSS) Text(tr('SUPERSET'), style: bebas(13, purple)),
                    Text(x.name.toUpperCase(), style: bebas(22, cyan)),
                    Text([...x.primary, ...x.secondary].map((m) => m.label).join(' · '), style: small.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.album_rounded, color: lime),
                tooltip: tr('Plate calculator'),
                onPressed: () => showPlates(context, e.sets.fold(0.0, (a, s) => max(a, s.kg))),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'inc') await editInc(context, app.rtExFor(w, e.ex)!);
                  if (v == 'wu') app.addWarmups(e);
                  if (v == 'ss') e.ss = !e.ss;
                  if (v == 'rm') w.ex.remove(e);
                  if (v == 'up' && idx > 0) w.ex.insert(idx - 1, w.ex.removeAt(idx));
                  app.save();
                  refresh();
                },
                itemBuilder: (_) => [
                  if (app.rtExFor(w, e.ex) != null) PopupMenuItem(value: 'inc', child: Text(tr('Weight increase…'))),
                  PopupMenuItem(value: 'wu', child: Text(tr('Add warm-up sets'))),
                  if (idx < w.ex.length - 1) PopupMenuItem(value: 'ss', child: Text(e.ss ? tr('Unlink superset') : tr('Superset with next'))),
                  if (idx > 0) PopupMenuItem(value: 'up', child: Text(tr('Move up'))),
                  PopupMenuItem(value: 'rm', child: Text(tr('Remove exercise'))),
                ],
              ),
            ],
          ),
          if (app.rtExFor(w, e.ex) case final rt?)
            InkWell(
              onTap: () async {
                await editInc(context, rt);
                refresh();
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  const Icon(Icons.auto_graph_rounded, color: lime, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      app.isDeloadWeek ? tr('Deload week: no increase this time') : tr('Hit {0}×{1} → +{2} next time', [rt.sets, rt.reps, app.w(app.incOf(rt))]),
                      style: const TextStyle(color: lime, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.edit_rounded, color: lime, size: 14),
                ]),
              ),
            )
          else if (sug != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const Icon(Icons.trending_up_rounded, color: lime, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      sug,
                      style: const TextStyle(color: lime, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          if (app.plateau(e.ex))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: gold, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(tr('Plateau: {0}', [app.plateauTip(e.ex)]), style: const TextStyle(color: gold, fontSize: 12)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 8),
            child: TextFormField(
              initialValue: e.note,
              onChanged: (v) => e.note = v,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(hintText: tr('Notes…'), prefixIcon: Icon(Icons.edit_note_rounded, size: 18)),
            ),
          ),
          const SizedBox(height: 8),
          DefaultTextStyle(
            style: small.copyWith(fontSize: 10, letterSpacing: 1, fontFamily: 'Inter'),
            child: Row(
              children: [
                SizedBox(width: 34, child: Text(tr('SET'))),
                Expanded(flex: 3, child: Text(tr('PREVIOUS'))),
                Expanded(flex: 2, child: Text(app.unit.toUpperCase(), textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text(tr('REPS'), textAlign: TextAlign.center)),
                const Expanded(flex: 2, child: Text('RPE', textAlign: TextAlign.center)),
                const SizedBox(width: 48),
              ],
            ),
          ),
          for (final (i, s) in e.sets.indexed)
            Dismissible(
              key: ObjectKey(s),
              direction: DismissDirection.endToStart,
              background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), color: pink.withValues(alpha: .3), child: const Icon(Icons.delete_rounded)),
              onDismissed: (_) {
                e.sets.remove(s);
                app.save();
                refresh();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(color: s.done ? lime.withValues(alpha: .12) : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: GestureDetector(
                        onTap: () {
                          s.t = const {'N': 'W', 'W': 'D', 'D': 'F', 'F': 'N'}[s.t]!;
                          app.save();
                          refresh();
                        },
                        child: Text(s.t == 'N' ? '${++n}' : s.t, textAlign: TextAlign.center, style: bebas(22, _typeColors[s.t]!)),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: GestureDetector(
                        onTap: () {
                          if (prev == null || i >= prev.length) return;
                          s.kg = prev[i].kg;
                          s.reps = prev[i].reps;
                          s.rev++;
                          refresh();
                        },
                        child: Text(prev != null && i < prev.length ? '${app.num(app.disp(prev[i].kg))}×${prev[i].reps}' : '—', style: const TextStyle(color: Colors.white38, fontSize: 13)),
                      ),
                    ),
                    _field(s, 'kg', prev != null && i < prev.length ? app.num(app.disp(prev[i].kg)) : '0'),
                    _field(s, 'reps', prev != null && i < prev.length ? '${prev[i].reps}' : '0'),
                    _field(s, 'rpe', '–'),
                    SizedBox(
                      width: 48,
                      child: IconButton(
                        onPressed: () => onComplete(e, s),
                        icon: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            gradient: s.done ? const LinearGradient(colors: cl) : null,
                            color: s.done ? null : faint,
                          ),
                          child: Icon(Icons.check_rounded, size: 20, color: s.done ? bg : Colors.white54),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          TextButton.icon(
            onPressed: () {
              final last = e.sets.isEmpty ? null : e.sets.last;
              e.sets.add(WSet(kg: last?.kg ?? 0, reps: last?.reps ?? 0, t: last?.t == 'W' ? 'N' : last?.t ?? 'N'));
              app.save();
              refresh();
            },
            icon: const Icon(Icons.add_rounded, color: cyan),
            label: Text(tr('ADD SET'), style: bebas(18, cyan)),
          ),
        ],
      ),
    );
  }

  Widget _field(WSet s, String k, String hint) => Expanded(
    flex: 2,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: TextFormField(
        key: ValueKey('${identityHashCode(s)}$k${s.rev}${app.lb}'),
        initialValue: switch (k) {
          'kg' => s.kg == 0 ? '' : app.num(app.disp(s.kg)),
          'reps' => s.reps == 0 ? '' : '${s.reps}',
          _ => s.rpe == null ? '' : app.num(s.rpe!),
        },
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: bebas(20),
        decoration: InputDecoration(hintText: hint, hintStyle: bebas(20, Colors.white24), contentPadding: const EdgeInsets.symmetric(vertical: 8)),
        onChanged: (v) {
          final d = double.tryParse(v.replaceAll(',', '.'));
          if (k == 'kg') s.kg = app.fromDisp(d ?? 0);
          if (k == 'reps') s.reps = d?.round() ?? 0;
          if (k == 'rpe') s.rpe = d?.clamp(1, 10).toDouble();
        },
      ),
    ),
  );
}

// ---------------- Plate calculator ----------------
final _plateColors = <double, Color>{
  25.0: Color(0xFFE53935),
  20.0: Color(0xFF1E88E5),
  15.0: Color(0xFFFDD835),
  10.0: Color(0xFF43A047),
  5.0: Colors.white,
  2.5: Color(0xFF212121),
  1.25: Color(0xFFB0BEC5),
};
const _lbPlates = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5];

List<double> plates(double total, double barW, List<double> avail) {
  var side = (total - barW) / 2;
  final out = <double>[];
  for (final p in avail) {
    while (side >= p - 1e-6) {
      out.add(p);
      side -= p;
    }
  }
  return out;
}

void showPlates(BuildContext context, double kg) {
  var target = app.disp(kg == 0 ? 60 : kg);
  var barW = app.lb ? 45.0 : 20.0;
  showModalBottomSheet(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final avail = app.lb ? _lbPlates : _plateColors.keys.toList();
        final ps = plates(target, barW, avail);
        final loaded = barW + ps.fold(0.0, (a, p) => a + p) * 2;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(c).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GradText(tr('PLATE CALCULATOR'), bebas(32), colors: cl),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: app.num(target),
                      keyboardType: TextInputType.number,
                      style: bebas(28),
                      decoration: InputDecoration(suffixText: app.unit, labelText: tr('Target')),
                      onChanged: (v) => set(() => target = double.tryParse(v) ?? 0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  for (final b in app.lb ? [45.0, 35.0] : [20.0, 15.0, 10.0])
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: ChoiceChip(label: Text(app.num(b)), selected: barW == b, onSelected: (_) => set(() => barW = b)),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 130,
                child: Row(
                  children: [
                    Container(width: 40, height: 12, color: Colors.grey.shade500),
                    for (final (i, p) in ps.indexed)
                      TweenAnimationBuilder<double>(
                        key: ValueKey('$target$barW$i'),
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 300 + i * 120),
                        curve: Curves.elasticOut,
                        builder: (_, t, _) => Container(
                          width: p >= 10 ? 20 : 13,
                          height: (50 + 70 * (p / avail.first)) * t,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(color: app.lb ? [pink, purple, cyan, lime, gold, Colors.white][avail.indexOf(p)] : _plateColors[p], borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    Expanded(child: Container(height: 12, color: Colors.grey.shade500)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(ps.isEmpty ? tr('Just the bar') : tr('EACH SIDE: {0}', [ps.map(app.num).join(' + ')]), style: bebas(22, lime)),
              if ((loaded - target).abs() > .01) Text(tr('Closest load: {0}', ['${app.num(loaded)} ${app.unit}']), style: small),
            ],
          ),
        );
      },
    ),
  );
}

// ---------------- Summary + share card ----------------
class SummaryScreen extends StatelessWidget {
  final Workout w;
  SummaryScreen(this.w, {super.key});
  final _card = GlobalKey();

  Future<void> _share(BuildContext context) async {
    final b = _card.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 4);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('${(await getTemporaryDirectory()).path}/ironpulse_${w.id}.png');
    await f.writeAsBytes(png!.buffer.asUint8List());
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: tr('Just crushed {0} on IRONPULSE ⚡', [w.name])));
  }

  @override
  Widget build(BuildContext context) => Screen(
    tr('Workout complete'),
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SpringIn(
          0,
          Center(
            child: Column(
              children: [
                GradText('+${app.xpOf(w)} XP', bebas(64), colors: cl),
                if (w.prs > 0) Text('${w.prs} × ${tr('NEW PR!')} 🏆', style: bebas(24, gold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SpringIn(
          1,
          Center(
            child: RepaintBoundary(key: _card, child: ShareCard(w)),
          ),
        ),
        const SizedBox(height: 16),
        SpringIn(2, NeonButton(tr('SHARE TO STORY'), icon: Icons.ios_share_rounded, expand: true, onTap: () => _share(context))),
        const SizedBox(height: 12),
        SpringIn(3, NeonButton(tr('DONE'), colors: cl, expand: true, onTap: () => Navigator.pop(context))),
      ],
    ),
  );
}

/// 9:16 Instagram-story style card.
class ShareCard extends StatelessWidget {
  final Workout w;
  const ShareCard(this.w, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 270,
    height: 480,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1A0B2E), bg, Color(0xFF041A1F)]),
      border: Border.all(color: pink.withValues(alpha: .6), width: 1.5),
      boxShadow: [BoxShadow(color: pink.withValues(alpha: .35), blurRadius: 30)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt_rounded, color: lime),
            GradText('IRONPULSE', bebas(26)),
          ],
        ),
        const Spacer(),
        Text(dateStr(w.start).toUpperCase(), style: small),
        Text(w.name.toUpperCase(), style: bebas(40), maxLines: 2),
        const SizedBox(height: 10),
        GradText(fmtK(app.disp(w.volume)), bebas(80), colors: cl),
        Text('${app.unit.toUpperCase()} ${tr('MOVED')}', style: bebas(18, muted)),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (v, l) in [('${w.duration.inMinutes}', tr('MIN')), ('${w.sets}', tr('SETS')), ('${w.prs}', tr('PRS'))])
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v, style: bebas(32, l == tr('PRS') && w.prs > 0 ? gold : Colors.white)),
                    Text(l, style: small),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        for (final e in w.ex.take(4))
          Text(
            '${app.ex(e.ex).name}  ${app.num(app.disp(e.work.fold(0.0, (a, s) => max(a, s.kg))))}${app.unit} × ${e.work.isEmpty ? 0 : e.work.reduce((a, b) => a.kg >= b.kg ? a : b).reps}',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            overflow: TextOverflow.ellipsis,
          ),
        const Spacer(),
        Row(
          children: [
            Flame(size: 20, lit: app.streak > 0),
            Text(' ${tr('{0} DAY STREAK', [app.streak])}', style: bebas(16, orange)),
            const Spacer(),
            Text('LVL ${app.level.$1}', style: bebas(16, cyan)),
          ],
        ),
      ],
    ),
  );
}

String setsLabel(int n) => n == 1 ? tr('1 set') : tr('{0} sets', [n]);
