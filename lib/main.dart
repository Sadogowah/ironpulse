import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home.dart';
import 'screens/profile.dart';
import 'screens/routines.dart';
import 'screens/social.dart';
import 'screens/stats.dart';
import 'screens/workout.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: bg));
  await app.init();
  runApp(const IronPulse());
}

class IronPulse extends StatelessWidget {
  const IronPulse({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'IRONPULSE', debugShowCheckedModeBanner: false, theme: buildTheme(), scrollBehavior: const NoGlow(), home: const Shell());
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int tab = 0;
  late final glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    if (!app.onboarded) WidgetsBinding.instance.addPostFrameCallback((_) => _onboard());
  }

  @override
  void dispose() {
    glow.dispose();
    super.dispose();
  }

  Future<void> _onboard() async {
    final demo = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: GradText('WELCOME TO IRONPULSE', bebas(30)),
        content: const Text('Load 9 weeks of demo training so you can explore charts, PRs and the muscle map? You can wipe it anytime in Settings.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Start fresh')),
          NeonButton('LOAD DEMO', onTap: () => Navigator.pop(c, true)),
        ],
      ),
    );
    app.onboarded = true;
    demo == true ? app.seedDemo() : app.save();
  }

  @override
  Widget build(BuildContext context) {
    const pages = [HomeTab(), StatsTab(), SocialTab(), ProfileTab()];
    return Scaffold(
      backgroundColor: bg,
      extendBody: true,
      body: NeonBg(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: tab, children: pages),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: RepaintBoundary(
        child: AnimatedBuilder(
          animation: glow,
          builder: (_, _) => GestureDetector(
            onTap: () => startSheet(context),
            child: Container(
              width: 74,
              height: 74,
              margin: const EdgeInsets.only(top: 26),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(colors: [purple, pink, cyan, lime, purple]),
                boxShadow: [
                  BoxShadow(
                    color: pink.withValues(alpha: .4 + .3 * glow.value),
                    blurRadius: 22 + 14 * glow.value,
                    spreadRadius: 1,
                  ),
                  BoxShadow(color: cyan.withValues(alpha: .3 * glow.value), blurRadius: 30),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: pp, begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: ListenableBuilder(
                  listenable: app,
                  builder: (_, _) => Icon(app.active == null ? Icons.add_rounded : Icons.play_arrow_rounded, size: 40, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, bg], stops: [0, .45]),
        ),
        child: Container(
          height: 78,
          margin: EdgeInsets.fromLTRB(12, 0, 12, 10 + MediaQuery.viewPaddingOf(context).bottom),
          decoration: BoxDecoration(
            color: const Color(0xFF12121B),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white10),
            boxShadow: [BoxShadow(color: purple.withValues(alpha: .25), blurRadius: 24)],
          ),
          child: Row(
            children: [
              for (final (i, ic, l) in [
                (0, Icons.home_rounded, 'HOME'),
                (1, Icons.insights_rounded, 'STATS'),
                (-1, null, ''),
                (2, Icons.groups_rounded, 'SOCIAL'),
                (3, Icons.person_rounded, 'PROFILE'),
              ])
                Expanded(
                  child: i < 0
                      ? Padding(
                          padding: const EdgeInsets.only(top: 50),
                          child: ListenableBuilder(
                            listenable: app,
                            builder: (_, _) => Text(app.active == null ? 'START' : 'RESUME', textAlign: TextAlign.center, style: bebas(14, muted)),
                          ),
                        )
                      : InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => tab = i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: tab == i ? 1.2 : 1,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.elasticOut,
                                child: tab == i
                                    ? ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: (r) => const LinearGradient(colors: pp).createShader(r),
                                        child: Icon(ic, size: 26),
                                      )
                                    : Icon(ic, color: muted, size: 24),
                              ),
                              const SizedBox(height: 4),
                              Text(l, style: bebas(13, tab == i ? Colors.white : muted)),
                            ],
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openWorkout(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkoutScreen()));

Future<void> startSheet(BuildContext context) async {
  HapticFeedback.mediumImpact();
  if (app.active != null) return openWorkout(context);
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .9,
      builder: (_, sc) => ListView(
        controller: sc,
        padding: const EdgeInsets.all(16),
        children: [
          GradText("LET'S GET IT", bebas(40)),
          const SizedBox(height: 12),
          NeonButton(
            'EMPTY WORKOUT',
            icon: Icons.bolt_rounded,
            expand: true,
            onTap: () {
              Navigator.pop(c);
              app.startWorkout();
              openWorkout(context);
            },
          ),
          const SizedBox(height: 18),
          title(
            'Routines',
            trailing: TextButton(
              onPressed: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RoutinesScreen()));
              },
              child: const Text('Manage'),
            ),
          ),
          if (app.routines.isEmpty)
            Glass(
              onTap: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PlanGenerator()));
              },
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: lime),
                  const SizedBox(width: 12),
                  Expanded(child: Text('No routines yet. Generate a plan →', style: bebas(20))),
                ],
              ),
            ),
          for (final r in app.routines)
            Glass(
              glow: r == app.nextRoutine ? lime : purple,
              onTap: () {
                Navigator.pop(c);
                app.startWorkout(r);
                openWorkout(context);
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name.toUpperCase(), style: bebas(22)),
                        Text(r.ex.map((e) => app.ex(e.ex).name).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                      ],
                    ),
                  ),
                  if (r == app.nextRoutine) Text('NEXT', style: bebas(16, lime)),
                  const Icon(Icons.play_arrow_rounded, color: pink),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
