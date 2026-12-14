import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'l10n.dart';

const bg = Color(0xFF0A0A0F), panel = Color(0xFF14141F), purple = Color(0xFFA855F7), pink = Color(0xFFFF2D95), cyan = Color(0xFF00E5FF), lime = Color(0xFFB6FF3B);
const gold = Color(0xFFFFD60A), orange = Color(0xFFFF7A00), muted = Color(0x99FFFFFF), faint = Color(0x1FFFFFFF);
const pp = [purple, pink], cl = [cyan, lime], fire = [gold, orange, pink];

TextStyle bebas(double size, [Color color = Colors.white]) => TextStyle(fontFamily: 'Bebas', fontSize: size, color: color, height: 1, letterSpacing: 1);
const small = TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600);

class NoGlow extends ScrollBehavior {
  const NoGlow();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const ClampingScrollPhysics();
}

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  fontFamily: 'Inter',
  scaffoldBackgroundColor: bg,
  colorScheme: const ColorScheme.dark(primary: pink, secondary: cyan, surface: panel),
  appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent, elevation: 0, titleTextStyle: bebas(30)),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .06),
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  ),
  bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Color(0xFF12121B), showDragHandle: true),
  dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF16161F)),
  chipTheme: ChipThemeData(backgroundColor: Colors.white.withValues(alpha: .05), selectedColor: pink.withValues(alpha: .35), checkmarkColor: Colors.white, labelStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.w600), side: BorderSide.none, shape: const StadiumBorder()),
  tabBarTheme: TabBarThemeData(indicatorColor: pink, labelColor: Colors.white, unselectedLabelColor: muted, labelStyle: bebas(20), unselectedLabelStyle: bebas(18), labelPadding: const EdgeInsets.symmetric(horizontal: 4), indicatorSize: TabBarIndicatorSize.label, dividerColor: Colors.transparent),
);

/// 0..1 → cold grey → cyan → lime → gold → orange → pink
Color heat(double t) {
  const stops = [Color(0xFF2A2A3C), cyan, lime, gold, orange, pink];
  final x = t.clamp(0.0, 1.0) * (stops.length - 1), i = x.floor().clamp(0, stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], x - i)!;
}

String fmtK(double v) => v >= 10000 ? '${(v / 1000).toStringAsFixed(1)}K' : v.round().toString();

/// Frosted glass card with a gradient glowing border.
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color glow;
  final double radius;
  final VoidCallback? onTap;
  final List<Color>? border;
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.glow = purple, this.radius = 22, this.onTap, this.border});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: RepaintBoundary(
          child: CustomPaint(
            foregroundPainter: _Border(radius, border ?? [glow.withValues(alpha: .8), Colors.white12, cyan.withValues(alpha: .4)]),
            child: Material(
              color: Colors.transparent,
              borderRadius: r,
              child: InkWell(
                onTap: onTap,
                borderRadius: r,
                child: Ink(
                  padding: padding,
                  decoration: BoxDecoration(
                    borderRadius: r,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(panel, glow, .12)!.withValues(alpha: .92), panel.withValues(alpha: .86)]),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
      ),
    );
  }
}

class _Border extends CustomPainter {
  final double r;
  final List<Color> c;
  _Border(this.r, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(.6), Radius.circular(r)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(colors: c, begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Border o) => o.c != c;
}

/// True while any list is scrolling: widgets built mid-scroll skip their intro animations.
bool scrolling = false;

bool trackScroll(ScrollNotification n) {
  if (n is ScrollStartNotification) scrolling = true;
  if (n is ScrollEndNotification) scrolling = false;
  return false;
}

/// Animated dark background: drifting neon blobs + twinkling particles.
class NeonBg extends StatefulWidget {
  final Widget child;
  const NeonBg({super.key, required this.child});
  @override
  State<NeonBg> createState() => _NeonBgState();
}

class _NeonBgState extends State<NeonBg> {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _Blobs(), isComplex: true)),
      ),
      widget.child,
    ],
  );
}

final _ps = List.generate(18, (i) {
  final r = Random(i);
  return [r.nextDouble(), r.nextDouble(), 0.6 + r.nextDouble() * 1.8, 0.3 + r.nextDouble(), r.nextInt(4).toDouble()];
});

class _Blobs extends CustomPainter {
  const _Blobs();
  static const cols = [purple, pink, cyan, lime];
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = bg);
    void blob(double x, double y, double r, Color c) => canvas.drawCircle(
      Offset(x * s.width, y * s.height),
      r * s.width,
      Paint()..shader = RadialGradient(colors: [c.withValues(alpha: .28), c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(x * s.width, y * s.height), radius: r * s.width)),
    );
    blob(.15, .08, .85, purple);
    blob(.95, .45, .7, pink);
    blob(.05, .95, .8, cyan);
    for (final p in _ps) {
      canvas.drawCircle(Offset(p[0] * s.width, p[1] * s.height), p[2], Paint()..color = cols[p[4].toInt()].withValues(alpha: .35 + .35 * sin(p[0] * 20)));
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Springy entrance animation, staggered by index.
class SpringIn extends StatefulWidget {
  final Widget child;
  final int i;
  const SpringIn(this.i, this.child, {super.key});
  @override
  State<SpringIn> createState() => _SpringInState();
}

class _SpringInState extends State<SpringIn> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  @override
  void initState() {
    super.initState();
    if (scrolling) {
      c.value = 1;
    } else {
      Future.delayed(Duration(milliseconds: 70 * widget.i), () => mounted ? c.forward() : null);
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    child: widget.child,
    builder: (_, child) {
      if (c.isCompleted) return child!;
      final v = Curves.elasticOut.transform(c.value);
      return Opacity(
        opacity: (c.value * 3).clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 50 * (1 - v)),
          child: Transform.scale(scale: .92 + .08 * v, child: child),
        ),
      );
    },
  );
}

/// Number that rolls up from 0.
class Roll extends StatelessWidget {
  final double value;
  final TextStyle style;
  final int dec;
  final String suffix;
  final bool compact;
  const Roll(this.value, this.style, {super.key, this.dec = 0, this.suffix = '', this.compact = false});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: scrolling ? value : 0, end: value),
    duration: const Duration(milliseconds: 1400),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text((compact ? fmtK(v) : v.toStringAsFixed(dec)) + suffix, style: style),
  );
}

/// Animated gradient progress ring with glow.
class Ring extends StatelessWidget {
  final double progress, size, stroke;
  final List<Color> colors;
  final Widget? child;
  const Ring(this.progress, {super.key, this.size = 120, this.stroke = 12, this.colors = pp, this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: scrolling ? progress.clamp(0, 1) : 0, end: progress.clamp(0, 1)),
    duration: const Duration(milliseconds: 1500),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => CustomPaint(
      painter: _RingP(v, stroke, colors),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: child),
      ),
    ),
  );
}

class _RingP extends CustomPainter {
  final double v, w;
  final List<Color> c;
  _RingP(this.v, this.w, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final rect = (Offset.zero & s).deflate(w / 2 + 4);
    canvas.drawArc(
      rect,
      0,
      2 * pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = faint,
    );
    if (v <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: [...c, c.first], transform: const GradientRotation(-pi / 2)).createShader(rect);
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * v,
      false,
      p
        ..strokeWidth = w + 6
        ..color = c.last.withValues(alpha: .15)
        ..shader = null,
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * v,
      false,
      p
        ..strokeWidth = w
        ..shader = SweepGradient(colors: [...c, c.first], transform: const GradientRotation(-pi / 2)).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingP o) => o.v != v;
}

class GradText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final List<Color> colors;
  const GradText(this.text, this.style, {super.key, this.colors = pp});
  @override
  Widget build(BuildContext context) {
    // Gradient via foreground shader: no saveLayer, so it stays cheap while scrolling.
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    return Text(text, style: TextStyle(fontFamily: style.fontFamily, fontSize: style.fontSize, fontWeight: style.fontWeight, letterSpacing: style.letterSpacing, height: style.height, foreground: Paint()..shader = LinearGradient(colors: colors).createShader(Offset.zero & tp.size)));
  }
}

class NeonButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final List<Color> colors;
  final bool expand;
  const NeonButton(this.label, {super.key, this.icon, this.onTap, this.colors = pp, this.expand = false});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: colors),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 8)],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: bebas(22)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Flickering gradient flame.
class Flame extends StatefulWidget {
  final double size;
  final bool lit;
  const Flame({super.key, this.size = 32, this.lit = true});
  @override
  State<Flame> createState() => _FlameState();
}

class _FlameState extends State<Flame> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true, count: 4);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, _) => Transform.scale(
      scaleY: widget.lit ? 1 + .1 * c.value : 1,
      scaleX: widget.lit ? 1 - .05 * c.value : 1,
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: widget.lit ? RadialGradient(colors: [orange.withValues(alpha: .35), orange.withValues(alpha: 0)]) : null,
        ),
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: widget.lit ? fire : [Colors.grey, Colors.white24]).createShader(r),
          child: Icon(Icons.local_fire_department_rounded, size: widget.size),
        ),
      ),
    ),
  );
}

Widget title(String t, {Widget? trailing, List<Color> colors = pp}) => Padding(
  padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
  child: Row(
    children: [
      GradText(t.toUpperCase(), bebas(24), colors: colors),
      const Spacer(),
      ?trailing,
    ],
  ),
);

/// Scaffold for pushed pages.
class Screen extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? fab;
  final PreferredSizeWidget? bottom;
  const Screen(this.title, this.body, {super.key, this.actions, this.fab, this.bottom});
  @override
  Widget build(BuildContext context) => NeonBg(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: fab,
      appBar: AppBar(title: GradText(title.toUpperCase(), bebas(32)), actions: actions, bottom: bottom),
      body: body,
    ),
  );
}

class Stat extends StatelessWidget {
  final String label;
  final double value;
  final String suffix;
  final List<Color> colors;
  final bool compact;
  final int dec;
  const Stat(this.label, this.value, {super.key, this.suffix = '', this.colors = cl, this.compact = false, this.dec = 0});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(colors: colors).createShader(r),
        child: Roll(value, bebas(34), suffix: suffix, compact: compact, dec: dec),
      ),
      const SizedBox(height: 4),
      Text(label.toUpperCase(), style: small.copyWith(fontSize: 10, letterSpacing: 1)),
    ],
  );
}

/// Thin animated gradient bar.
Widget bar(double v, {List<Color> colors = pp, double h = 8}) => LayoutBuilder(
  builder: (_, c) => Container(
    height: h,
    decoration: BoxDecoration(color: faint, borderRadius: BorderRadius.circular(h)),
    alignment: Alignment.centerLeft,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: scrolling ? v.clamp(0, 1) : 0, end: v.clamp(0, 1)),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (_, x, _) => Container(
        width: c.maxWidth * x,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(h),
        ),
      ),
    ),
  ),
);

FlTitlesData _titles(List<String>? labels) => FlTitlesData(
  topTitles: const AxisTitles(),
  rightTitles: const AxisTitles(),
  leftTitles: AxisTitles(
    sideTitles: SideTitles(showTitles: true, reservedSize: 38, getTitlesWidget: (v, m) => v == m.max || v == m.min ? const SizedBox() : Text(fmtK(v), style: small.copyWith(fontSize: 9))),
  ),
  bottomTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: labels != null,
      reservedSize: 22,
      interval: 1,
      getTitlesWidget: (v, m) {
        final i = v.toInt();
        if (labels == null || i < 0 || i >= labels.length || v != i || i % ((labels.length + 5) ~/ 6) != 0) return const SizedBox();
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(labels[i], style: small.copyWith(fontSize: 9)),
        );
      },
    ),
  ),
);

final _grid = FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: faint, strokeWidth: 1));

/// Gradient area chart that grows in.
Widget areaChart(List<double> ys, {List<String>? labels, List<Color> colors = cl, double h = 170}) {
  if (ys.length < 2)
    return SizedBox(
      height: 60,
      child: Center(child: Text(tr('Log more sessions to see a chart'), style: small)),
    );
  final lo = ys.reduce(min), hi = ys.reduce(max), pad = max((hi - lo) * .2, 1.0);
  return SizedBox(
    height: h,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: scrolling ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => LineChart(
        LineChartData(
          minY: max(0, lo - pad),
          maxY: hi + pad,
          gridData: _grid,
          borderData: FlBorderData(show: false),
          titlesData: _titles(labels),
          lineBarsData: [
            LineChartBarData(
              spots: [for (final (i, y) in ys.indexed) FlSpot(i.toDouble(), max(0, lo - pad) + (y - max(0, lo - pad)) * t)],
              isCurved: true,
              preventCurveOverShooting: true,
              gradient: LinearGradient(colors: colors),
              barWidth: 3.5,
              dotData: FlDotData(
                getDotPainter: (s, _, _, i) => FlDotCirclePainter(radius: i == ys.length - 1 ? 5 : 0, color: colors.last, strokeWidth: 0),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [colors.first.withValues(alpha: .45), colors.last.withValues(alpha: 0)]),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget barChart(List<double> ys, {List<String>? labels, List<Color> colors = pp, double h = 170}) => SizedBox(
  height: h,
  child: TweenAnimationBuilder<double>(
    tween: Tween(begin: scrolling ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 1200),
    curve: Curves.easeOutBack,
    builder: (_, t, _) => BarChart(
      BarChartData(
        maxY: max(1, ys.fold(0.0, max) * 1.15),
        gridData: _grid,
        borderData: FlBorderData(show: false),
        titlesData: _titles(labels),
        barGroups: [
          for (final (i, y) in ys.indexed)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: max(0, y * t),
                  width: 14,
                  gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: colors),
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ),
        ],
      ),
    ),
  ),
);

Widget radarChart(Map<String, double> v, {double h = 240}) => SizedBox(
  height: h,
  child: TweenAnimationBuilder<double>(
    tween: Tween(begin: scrolling ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 1400),
    curve: Curves.easeOutBack,
    builder: (_, t, _) => RadarChart(
      RadarChartData(
        radarShape: RadarShape.polygon,
        dataSets: [
          RadarDataSet(
            dataEntries: [for (final x in v.values) RadarEntry(value: x * t)],
            fillColor: pink.withValues(alpha: .25),
            borderColor: pink,
            borderWidth: 2.5,
            entryRadius: 3,
          ),
          RadarDataSet(
            dataEntries: [for (final _ in v.values) RadarEntry(value: max(1, v.values.fold(0.0, max)))],
            fillColor: Colors.transparent,
            borderColor: Colors.transparent,
            entryRadius: 0,
          ),
        ],
        radarBackgroundColor: Colors.transparent,
        radarBorderData: const BorderSide(color: faint),
        gridBorderData: const BorderSide(color: faint),
        tickBorderData: const BorderSide(color: Colors.transparent),
        ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 1),
        tickCount: 3,
        titleTextStyle: bebas(16, cyan),
        titlePositionPercentageOffset: .12,
        getTitle: (i, _) => RadarChartTitle(text: v.keys.elementAt(i).toUpperCase()),
      ),
    ),
  ),
);

/// GitHub-style training calendar (last [weeks] weeks).
class CalendarHeat extends StatelessWidget {
  final Map<DateTime, double> data;
  final int weeks;
  const CalendarHeat(this.data, {super.key, this.weeks = 18});
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now(), today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: today.weekday - 1 + 7 * (weeks - 1)));
    final hi = data.values.fold(1.0, max);
    return LayoutBuilder(
      builder: (_, c) {
        final cell = (c.maxWidth - 24) / weeks - 3;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                for (final d in 'MTWTFSS'.split(''))
                  SizedBox(
                    height: cell + 3,
                    width: 20,
                    child: Text(d, style: small.copyWith(fontSize: 9)),
                  ),
              ],
            ),
            for (var w = 0; w < weeks; w++)
              Column(
                children: [
                  for (var d = 0; d < 7; d++)
                    () {
                      final date = start.add(Duration(days: w * 7 + d)), v = data[date] ?? 0;
                      final future = date.isAfter(today);
                      return Container(
                        width: cell,
                        height: cell,
                        margin: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: future
                              ? Colors.transparent
                              : v == 0
                              ? faint
                              : heat(.25 + .75 * v / hi),
                        ),
                      );
                    }(),
                ],
              ),
          ],
        );
      },
    );
  }
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating, backgroundColor: panel));

String ago(DateTime d) {
  final s = DateTime.now().difference(d);
  return s.inMinutes < 60
      ? '${s.inMinutes}m ago'
      : s.inHours < 24
      ? '${s.inHours}h ago'
      : '${s.inDays}d ago';
}

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String dateStr(DateTime d) => '${d.day} ${_mon[d.month - 1]}';
