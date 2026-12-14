import 'package:flutter/material.dart';

import '../art.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'body.dart';
import 'history.dart';
import 'home.dart';
import 'library.dart';
import 'routines.dart';
import 'settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: NeonBg(
      child: SafeArea(
        child: Column(
          children: [
            const BackButton(),
            const Expanded(child: ProfileTab()),
          ],
        ),
      ),
    ),
  );
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final lvl = app.level.$1, ri = ranks.indexOf(app.rank), ach = app.achievements;
      var i = 0;
      return ListView(
        cacheExtent: 1500,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
        children: [
          Row(
            children: [
              GradText(tr('PROFILE'), bebas(40)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.settings_rounded), onPressed: () => push(context, const SettingsScreen())),
            ],
          ),
          SpringIn(
            i++,
            Glass(
              glow: rankColors[ri].last,
              child: Column(
                children: [
                  RankBadge(ri, size: 130),
                  const SizedBox(height: 10),
                  Text(app.name.toUpperCase(), style: bebas(40)),
                  GradText('${tr(app.rank.name).toUpperCase()} · ${tr('LEVEL')} $lvl', bebas(24), colors: rankColors[ri]),
                  const SizedBox(height: 14),
                  const XpBar(badge: false),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Stat(tr('Total XP'), app.xp.toDouble(), compact: true),
                      Stat(tr('Workouts'), app.workouts.length.toDouble(), colors: pp),
                      Stat(tr('PRs'), app.workouts.fold(0, (a, w) => a + w.prs).toDouble(), colors: fire),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SpringIn(
            i++,
            Glass(
              child: Column(
                children: [
                  title(tr('Rank ladder')),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final (k, r) in ranks.indexed)
                        Column(
                          children: [
                            RankBadge(k, size: 54, locked: lvl < r.minLevel),
                            const SizedBox(height: 4),
                            Text(tr(r.name).toUpperCase(), style: bebas(15, lvl >= r.minLevel ? Colors.white : muted)),
                            Text('LV ${r.minLevel}', style: small.copyWith(fontSize: 9)),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SpringIn(
            i++,
            Glass(
              glow: cyan,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title(tr('Monthly challenges'), colors: cl),
                  for (final c in app.challenges)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(c.title.toUpperCase(), style: bebas(20, c.pct >= 1 ? lime : Colors.white))),
                              Text('${fmtK(c.value)} / ${fmtK(c.target)}', style: small),
                              const SizedBox(width: 8),
                              Text('+${c.xp} XP', style: bebas(16, gold)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          bar(c.pct, colors: c.pct >= 1 ? const [lime, lime] : cl),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SpringIn(
            i++,
            Glass(
              glow: gold,
              child: Column(
                children: [
                  title(
                    tr('Achievements'),
                    colors: fire,
                    trailing: Text('${ach.where((a) => a.done).length}/${ach.length}', style: bebas(20, gold)),
                  ),
                  GridView.count(
  padding: EdgeInsets.zero,
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: .82,
                    children: [
                      for (final a in ach)
                        Tooltip(
                          message: a.desc,
                          triggerMode: TooltipTriggerMode.tap,
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: a.done ? const LinearGradient(colors: fire) : null,
                                  color: a.done ? null : faint,
                                ),
                                child: Icon(a.done ? a.icon : Icons.lock_outline_rounded, color: a.done ? Colors.white : muted),
                              ),
                              const SizedBox(height: 6),
                              Text(a.title.toUpperCase(), textAlign: TextAlign.center, maxLines: 2, style: bebas(14, a.done ? Colors.white : muted)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          for (final (ic, l, w) in [
            (Icons.history_rounded, tr('Workout history'), const HistoryScreen() as Widget),
            (Icons.list_alt_rounded, tr('Routines'), const RoutinesScreen()),
            (Icons.menu_book_rounded, tr('Exercise library'), const LibraryScreen()),
            (Icons.monitor_weight_rounded, tr('Body & photos'), const BodyScreen()),
            (Icons.settings_rounded, tr('Settings'), const SettingsScreen()),
          ])
            Glass(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () => push(context, w),
              child: Row(
                children: [
                  Icon(ic, color: cyan),
                  const SizedBox(width: 14),
                  Expanded(child: Text(l.toUpperCase(), style: bebas(20))),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
        ],
      );
    },
  );
}
