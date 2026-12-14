import 'dart:math';

import 'package:flutter/material.dart';

import 'l10n.dart';
import 'models.dart';
import 'ui.dart';

// ---------------- Body / muscle map ----------------
// (muscle, dx from centre, cy, rx, ry, rotation) in a 200×400 box; mirrored left/right when dx > 0.
typedef _Reg = (Muscle, double, double, double, double, double);
const List<_Reg> _front = [
  (Muscle.traps, 15, 64, 10, 5, .4),
  (Muscle.chest, 19, 90, 18, 12, 0),
  (Muscle.shoulders, 40, 80, 11, 13, 0),
  (Muscle.biceps, 49, 115, 8, 17, -.12),
  (Muscle.forearms, 56, 162, 7, 19, -.12),
  (Muscle.abs, 8, 114, 7, 8, 0),
  (Muscle.abs, 8, 132, 7, 8, 0),
  (Muscle.abs, 8, 150, 7, 8, 0),
  (Muscle.obliques, 25, 138, 7, 20, .1),
  (Muscle.quads, 17, 248, 13, 38, .03),
  (Muscle.calves, 18, 325, 8, 24, 0),
];
const List<_Reg> _back = [
  (Muscle.traps, 0, 80, 22, 20, 0),
  (Muscle.shoulders, 40, 82, 11, 12, 0),
  (Muscle.midBack, 11, 108, 9, 13, 0),
  (Muscle.lats, 27, 122, 12, 27, .15),
  (Muscle.lowerBack, 8, 160, 8, 15, 0),
  (Muscle.triceps, 49, 116, 8, 17, -.12),
  (Muscle.forearms, 56, 162, 7, 19, -.12),
  (Muscle.glutes, 17, 200, 16, 17, 0),
  (Muscle.hamstrings, 17, 258, 12, 34, .03),
  (Muscle.calves, 18, 325, 10, 24, 0),
];

class BodyMap extends StatefulWidget {
  final Map<Muscle, double> heat;
  final Set<Muscle> primary, secondary;
  final double height;
  final String Function(Muscle)? info;
  const BodyMap({super.key, this.heat = const {}, this.primary = const {}, this.secondary = const {}, this.height = 300, this.info});
  @override
  State<BodyMap> createState() => _BodyMapState();
}

class _BodyMapState extends State<BodyMap> with TickerProviderStateMixin {
  late final flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final pulse = AnimationController(vsync: this, duration: const Duration(seconds: 2));
  @override
  void initState() {
    super.initState();
    if (widget.primary.isNotEmpty) pulse.repeat(reverse: true);
  }

  double tilt = 0;
  Muscle? sel;

  @override
  void dispose() {
    flip.dispose();
    pulse.dispose();
    super.dispose();
  }

  bool get back => flip.value > .5;

  void _tap(Offset p) {
    final x = p.dx / (widget.height / 2) * 200, y = p.dy / widget.height * 400;
    for (final r in (back ? _back : _front).reversed) {
      for (final s in [1, -1]) {
        final dx = (x - (100 + s * r.$2)) / r.$4, dy = (y - r.$3) / r.$5;
        if (dx * dx + dy * dy <= 1.2) return setState(() => sel = sel == r.$1 ? null : r.$1);
      }
    }
    setState(() => sel = null);
  }

  Widget _toggle(String t, bool b) => GestureDetector(
    onTap: () => b ? flip.forward() : flip.reverse(),
    child: AnimatedBuilder(
      animation: flip,
      builder: (_, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: back == b ? const LinearGradient(colors: pp) : null,
          border: back == b ? null : Border.all(color: Colors.white24),
        ),
        child: Text(t, style: bebas(16, back == b ? Colors.white : muted)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [_toggle(tr('FRONT'), false), const SizedBox(width: 8), _toggle(tr('BACK'), true)]),
      const SizedBox(height: 8),
      GestureDetector(
        onTapUp: (d) => _tap(d.localPosition),
        onHorizontalDragUpdate: (d) => setState(() => tilt = (tilt + d.delta.dx / 150).clamp(-.7, .7)),
        onHorizontalDragEnd: (d) {
          if (tilt.abs() > .5) back ? flip.reverse() : flip.forward();
          setState(() => tilt = 0);
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: tilt),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          builder: (_, t, _) => AnimatedBuilder(
            animation: Listenable.merge([flip, pulse]),
            builder: (_, _) {
              final a = Curves.easeInOutCubic.transform(flip.value) * pi;
              final m = Matrix4.identity()
                ..setEntry(3, 2, .0016)
                ..rotateX(-.08)
                ..rotateY(a + t);
              if (a > pi / 2) m.scaleByDouble(-1, 1, 1, 1);
              return Transform(
                alignment: Alignment.center,
                transform: m,
                child: CustomPaint(size: Size(widget.height / 2, widget.height), painter: _BodyP(widget, a > pi / 2, pulse.value, sel)),
              );
            },
          ),
        ),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: sel == null
            ? Text(tr('Tap a muscle · swipe to rotate'), key: const ValueKey(0), style: small)
            : Text('${sel!.label.toUpperCase()}${widget.info == null ? '' : '  ·  ${widget.info!(sel!)}'}', key: ValueKey(sel), style: bebas(20, lime)),
      ),
    ],
  );
}

class _BodyP extends CustomPainter {
  final BodyMap w;
  final bool back;
  final double pulse;
  final Muscle? sel;
  _BodyP(this.w, this.back, this.pulse, this.sel);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 400);
    final skin = Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF262638), Color(0xFF16161F)]).createShader(const Rect.fromLTWH(0, 0, 200, 400));
    final edge = Paint()
      ..color = cyan.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    void limb(List<Offset> pts, double wd) {
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      for (final p in [
        edge..strokeWidth = wd + 3,
        Paint()
          ..shader = skin.shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = wd
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      ]) {
        canvas.drawPath(path, p..strokeCap = StrokeCap.round);
      }
    }

    for (final s in [1.0, -1.0]) {
      limb([Offset(100 + s * 40, 76), Offset(100 + s * 51, 135), Offset(100 + s * 59, 190)], 20);
      limb([Offset(100 + s * 17, 205), Offset(100 + s * 18, 290), Offset(100 + s * 18, 372)], 28);
      canvas.drawOval(Rect.fromCenter(center: Offset(100 + s * 22, 386), width: 22, height: 12), skin);
      canvas.drawCircle(Offset(100 + s * 61, 200), 8, skin);
    }
    final torso = RRect.fromLTRBR(60, 62, 140, 218, const Radius.circular(24));
    canvas.drawRRect(torso, edge..strokeWidth = 2);
    canvas.drawRRect(torso, skin);
    canvas.drawRect(const Rect.fromLTWH(91, 46, 18, 20), skin);
    canvas.drawCircle(const Offset(100, 30), 20, skin);
    canvas.drawCircle(const Offset(100, 30), 20, edge..strokeWidth = 1.5);

    for (final r in back ? _back : _front) {
      final m = r.$1;
      double t;
      Color c;
      if (w.primary.isNotEmpty || w.secondary.isNotEmpty) {
        t = w.primary.contains(m)
            ? .7 + .3 * pulse
            : w.secondary.contains(m)
            ? .45
            : 0;
        c = w.primary.contains(m)
            ? pink
            : w.secondary.contains(m)
            ? cyan
            : const Color(0xFF2A2A3C);
      } else {
        t = w.heat[m] ?? 0;
        c = heat(t);
      }
      if (sel == m) {
        c = Color.lerp(c, Colors.white, .35 + .2 * pulse)!;
        t = max(t, .6);
      }
      for (final s in r.$2 == 0 ? [0.0] : [1.0, -1.0]) {
        canvas.save();
        canvas.translate(100 + s * r.$2, r.$3);
        canvas.rotate(s * r.$6);
        final rect = Rect.fromCenter(center: Offset.zero, width: r.$4 * 2, height: r.$5 * 2);
        if (t > .05)
          canvas.drawOval(
            rect.inflate(5),
            Paint()
              ..shader = RadialGradient(
                colors: [
                  c.withValues(alpha: .55 * t),
                  c.withValues(alpha: 0),
                ],
                stops: const [.6, 1],
              ).createShader(rect.inflate(5)),
          );
        canvas.drawOval(
          rect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Color.lerp(c, Colors.white, .25)!,
                c.withValues(alpha: t > .05 ? .85 : .5),
              ],
            ).createShader(rect),
        );
        canvas.drawOval(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8
            ..color = Colors.black.withValues(alpha: .35),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_) => true;
}

// ---------------- Animated exercise demo (stick figure) ----------------
// joints: head, shoulder, elbow, hand, hip, knee, foot — side view, 0..1 box. Each pattern: [start pose, end pose].
const _stand = [.5, .1, .5, .2, .5, .36, .5, .5, .5, .55, .5, .75, .5, .95];
const Map<String, List<List<double>>> _poses = {
  'squat': [
    [.5, .1, .5, .2, .42, .27, .48, .21, .5, .55, .5, .75, .5, .95],
    [.6, .33, .57, .43, .49, .5, .55, .44, .38, .66, .64, .72, .5, .95],
  ],
  'hinge': [
    _stand,
    [.8, .42, .72, .46, .72, .62, .72, .78, .42, .52, .48, .73, .5, .95],
  ],
  'push': [
    [.82, .66, .68, .7, .68, .5, .68, .3, .32, .7, .16, .6, .08, .86],
    [.82, .66, .68, .7, .56, .78, .68, .62, .32, .7, .16, .6, .08, .86],
  ],
  'press': [
    [.5, .1, .5, .2, .4, .23, .5, .15, .5, .55, .5, .75, .5, .95],
    [.5, .1, .5, .2, .5, .06, .5, -.08, .5, .55, .5, .75, .5, .95],
  ],
  'vpull': [
    [.5, .14, .5, .24, .5, .1, .5, -.04, .5, .58, .52, .77, .5, .95],
    [.5, .04, .5, .14, .38, .22, .5, .04, .5, .48, .52, .67, .5, .85],
  ],
  'hpull': [
    [.74, .34, .66, .38, .66, .55, .66, .7, .4, .55, .48, .74, .45, .95],
    [.74, .34, .66, .38, .52, .44, .62, .52, .4, .55, .48, .74, .45, .95],
  ],
  'curl': [
    _stand,
    [.5, .1, .5, .2, .5, .36, .62, .25, .5, .55, .5, .75, .5, .95],
  ],
  'ext': [
    [.5, .1, .5, .2, .52, .36, .62, .25, .5, .55, .5, .75, .5, .95],
    [.5, .1, .5, .2, .52, .36, .54, .52, .5, .55, .5, .75, .5, .95],
  ],
  'raise': [
    _stand,
    [.5, .1, .5, .2, .64, .22, .78, .2, .5, .55, .5, .75, .5, .95],
  ],
  'core': [
    [.86, .78, .74, .8, .78, .7, .84, .76, .45, .82, .3, .62, .18, .84],
    [.74, .56, .66, .64, .72, .56, .76, .56, .45, .82, .3, .62, .18, .84],
  ],
  'calf': [
    _stand,
    [.5, .04, .5, .14, .5, .3, .5, .44, .5, .49, .5, .69, .5, .95],
  ],
};

class ExerciseDemo extends StatefulWidget {
  final String pattern;
  final double size;
  const ExerciseDemo(this.pattern, {super.key, this.size = 200});
  @override
  State<ExerciseDemo> createState() => _ExerciseDemoState();
}

class _ExerciseDemoState extends State<ExerciseDemo> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, _) => CustomPaint(size: Size.square(widget.size), painter: _Stick(_poses[widget.pattern] ?? _poses['curl']!, Curves.easeInOutSine.transform(c.value))),
  );
}

class _Stick extends CustomPainter {
  final List<List<double>> p;
  final double t;
  _Stick(this.p, this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final j = [for (var i = 0; i < 7; i++) Offset((p[0][i * 2] + (p[1][i * 2] - p[0][i * 2]) * t) * s.width, (.1 + (p[0][i * 2 + 1] + (p[1][i * 2 + 1] - p[0][i * 2 + 1]) * t) * .8) * s.height)];
    canvas.drawLine(
      Offset(0, s.height * .87),
      Offset(s.width, s.height * .87),
      Paint()
        ..color = faint
        ..strokeWidth = 2,
    );
    for (final glow in [true, false]) {
      final pt = Paint()
        ..strokeWidth = glow ? 14 : 7
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(colors: [cyan, lime]).createShader(Offset.zero & s)
        ..color = glow ? Colors.white.withValues(alpha: .12) : Colors.white;
      if (glow) pt.shader = null;
      for (final (a, b) in [(1, 4), (1, 2), (2, 3), (4, 5), (5, 6)]) {
        canvas.drawLine(j[a], j[b], pt);
      }
      canvas.drawCircle(j[0], s.width * .06, pt..style = PaintingStyle.fill);
    }
    canvas.drawCircle(j[3], 6, Paint()..color = pink);
  }

  @override
  bool shouldRepaint(_Stick o) => o.t != t;
}

// ---------------- Rank badges ----------------
const rankColors = [
  [Color(0xFF7DD3FC), Color(0xFF64748B)],
  [Color(0xFF9CA3AF), Color(0xFF374151)],
  [cyan, lime],
  [purple, pink],
  [gold, pink],
];
const _rankIcons = [Icons.fitness_center_rounded, Icons.shield_rounded, Icons.bolt_rounded, Icons.whatshot_rounded, Icons.auto_awesome_rounded];

class RankBadge extends StatelessWidget {
  final int rank;
  final double size;
  final bool locked;
  const RankBadge(this.rank, {super.key, this.size = 80, this.locked = false});
  @override
  Widget build(BuildContext context) {
    final c = locked ? [const Color(0xFF333344), const Color(0xFF1A1A24)] : rankColors[rank];
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BadgeP(rank, c, locked),
        child: Center(
          child: Icon(
            locked ? Icons.lock_rounded : _rankIcons[rank],
            color: Colors.white.withValues(alpha: locked ? .4 : 1),
            size: size * .38,
          ),
        ),
      ),
    );
  }
}

class _BadgeP extends CustomPainter {
  final int rank;
  final List<Color> c;
  final bool locked;
  _BadgeP(this.rank, this.c, this.locked);
  @override
  void paint(Canvas canvas, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2 * .9;
    Path poly(int n, double rad, [double inner = 1, double rot = -pi / 2]) {
      final p = Path();
      for (var i = 0; i < n * (inner < 1 ? 2 : 1); i++) {
        final a = rot + i * pi / (inner < 1 ? n : n / 2), rr = inner < 1 && i.isOdd ? rad * inner : rad;
        final o = ctr + Offset(cos(a), sin(a)) * rr;
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p..close();
    }

    final shape = switch (rank) {
      0 => Path()..addOval(Rect.fromCircle(center: ctr, radius: r * .85)),
      1 => poly(6, r * .92),
      2 =>
        Path()
          ..moveTo(ctr.dx, ctr.dy - r)
          ..lineTo(ctr.dx + r * .85, ctr.dy - r * .6)
          ..quadraticBezierTo(ctr.dx + r * .8, ctr.dy + r * .5, ctr.dx, ctr.dy + r)
          ..quadraticBezierTo(ctr.dx - r * .8, ctr.dy + r * .5, ctr.dx - r * .85, ctr.dy - r * .6)
          ..close(),
      3 => poly(8, r, .82, -pi / 2),
      _ => poly(6, r, .72),
    };
    final rect = Offset.zero & s;

    canvas.drawPath(shape, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: c).createShader(rect));
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * .04
        ..color = Colors.white.withValues(alpha: .5),
    );
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawRect(Rect.fromLTWH(0, 0, s.width, s.height * .45), Paint()..color = Colors.white.withValues(alpha: .12));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_) => false;
}
