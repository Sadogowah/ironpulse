import 'package:flutter/material.dart';

import '../art.dart';
import '../main.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'body.dart';
import 'history.dart';
import 'planner.dart';
import 'stats.dart';
import 'library.dart';
import 'profile.dart';
import 'routines.dart';

void push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class XpBar extends StatelessWidget {
  final bool badge;
  const XpBar({super.key, this.badge = true});
  @override
  Widget build(BuildContext context) {
    final (lvl, x, need) = app.level;
    final ri = ranks.indexOf(app.rank);
    return Row(
      children: [
        if (badge) ...[RankBadge(ri, size: 58), const SizedBox(width: 14)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GradText('LVL $lvl', bebas(28), colors: rankColors[ri]),
                  const SizedBox(width: 8),
                  Text(tr(app.rank.name).toUpperCase(), style: bebas(20, muted)),
                  const Spacer(),
                  Text('$x / $need XP', style: small),
                ],
              ),
              const SizedBox(height: 8),
              bar(x / need, colors: cl, h: 10),
            ],
          ),
        ),
      ],
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final tips = app.coachTips(), heatMap = app.weekHeat, sets = app.muscleSets(weekStart(DateTime.now()));
      final h = DateTime.now().hour;
      var i = 0;
      return ListView(
        cacheExtent: 1500,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
        children: [
          SpringIn(
            i++,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        h < 12
                            ? tr('GOOD MORNING')
                            : h < 18
                            ? tr('GOOD AFTERNOON')
                            : tr('GOOD EVENING'),
                        style: small.copyWith(letterSpacing: 2),
                      ),
                      GradText(app.name.toUpperCase(), bebas(44)),
                    ],
                  ),
                ),
                Glass(
                  glow: orange,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Flame(size: 34, lit: app.streak > 0),
                      const SizedBox(width: 6),
                      Column(
                        children: [
                          Roll(app.streak.toDouble(), bebas(30)),
                          Text(tr('DAY STREAK'), style: small.copyWith(fontSize: 9)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SpringIn(i++, Glass(onTap: () => push(context, const ProfileScreen()), child: const XpBar())),
          SpringIn(
            i++,
            TodayCard(onStart: () {
              if (app.active == null) app.startWorkout(app.today);
              openWorkout(context);
            }),
          ),
          SpringIn(
            i++,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Glass(
                    glow: cyan,
                    child: Column(
                      children: [
                        Text(tr('THIS WEEK'), style: bebas(18, muted)),
                        const SizedBox(height: 10),
                        Ring(
                          app.thisWeek / app.goal,
                          size: 116,
                          colors: cl,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Roll(app.thisWeek.toDouble(), bebas(42)),
                              Text(tr('OF {0}', [app.goal]), style: small),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Glass(
                    glow: pink,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('PROGRAM'), style: bebas(18, muted)),
                        const SizedBox(height: 6),
                        GradText(tr('WEEK {0}', [app.programWeek]), bebas(40)),
                        const SizedBox(height: 4),
                        Text(
                          app.deloadEvery == 0
                              ? tr('No deload weeks')
                              : app.isDeloadWeek
                              ? tr('Deload week now')
                              : tr('Deload in {0} weeks', [app.deloadEvery - app.programWeek % app.deloadEvery]),
                          style: small,
                        ),
                        const SizedBox(height: 14),
                        NeonButton(tr('FREE WORKOUT'), icon: Icons.bolt_rounded, expand: true, colors: pp, onTap: () {
                          if (app.active == null) app.startWorkout();
                          openWorkout(context);
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final t in tips.take(2))
            SpringIn(
              i++,
              Glass(
                glow: gold,
                border: const [gold, orange, Colors.white10],
                child: Row(
                  children: [
                    const Icon(Icons.psychology_alt_rounded, color: gold, size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Text(t)),
                  ],
                ),
              ),
            ),
          SpringIn(
            i++,
            Glass(
              child: Column(
                children: [
                  title(tr('Muscle heat · this week')),
                  BodyMap(heat: heatMap, height: 320, info: (m) => tr('{0} SETS', [app.num(sets[m]!)])),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${tr('COLD')} ', style: small),
                      Container(
                        width: 140,
                        height: 6,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: LinearGradient(colors: [for (var t = 0.0; t <= 1; t += .2) heat(t)]),
                        ),
                      ),
                      Text(' ${tr('ON FIRE')}', style: small),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SpringIn(
            i++,
            GridView.count(
  padding: EdgeInsets.zero,
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2,
              crossAxisSpacing: 12,
              children: [
                for (final (ic, l, c, w) in [
                  (Icons.list_alt_rounded, tr('ROUTINES'), pink, const RoutinesScreen() as Widget),
                  (Icons.menu_book_rounded, tr('EXERCISES'), cyan, const LibraryScreen()),
                  (Icons.monitor_weight_rounded, tr('BODY & PHOTOS'), lime, const BodyScreen()),
                  (Icons.auto_awesome_rounded, tr('PLAN GENERATOR'), purple, const PlanGenerator()),
                  (Icons.history_rounded, tr('HISTORY'), gold, const HistoryScreen()),
                  (Icons.emoji_events_rounded, tr('PR BOARD'), orange, const PRBoardScreen()),
                ])
                  Glass(
                    glow: c,
                    padding: const EdgeInsets.all(12),
                    onTap: () => push(context, w),
                    child: Row(
                      children: [
                        Icon(ic, color: c, size: 28),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l, style: bebas(19))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SpringIn(
            i++,
            Glass(
              glow: lime,
              child: Column(
                children: [
                  title(tr('Training days'), colors: cl),
                  CalendarHeat(app.calendar),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
