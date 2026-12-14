import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

Widget avatar(String emoji, {double size = 44, List<Color> colors = pp}) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: LinearGradient(colors: colors),
  ),
  child: Text(emoji, style: TextStyle(fontSize: size * .5)),
);

class SocialTab extends StatelessWidget {
  const SocialTab({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              GradText(tr('SQUAD'), bebas(40)),
              const Spacer(),
              Text(tr('OFFLINE DEMO'), style: bebas(14, muted)),
            ],
          ),
        ),
        TabBar(
          tabs: [
            Tab(text: tr('FEED')),
            Tab(text: tr('LEADERBOARD')),
            Tab(text: tr('FRIENDS')),
          ],
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: app,
            builder: (_, _) => const TabBarView(children: [_Feed(), _Board(), _Friends()]),
          ),
        ),
      ],
    ),
  );
}

class _Feed extends StatelessWidget {
  const _Feed();
  @override
  Widget build(BuildContext context) {
    final items = app.feed;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final f = items[i], mine = app.myReactions[f.id], me = f.who == app.name;
        return SpringIn(
          min(i, 6),
          Glass(
            glow: me ? lime : [purple, pink, cyan][i % 3],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    avatar(f.emoji, colors: me ? cl : pp),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(me ? tr('You') : f.who, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(ago(f.date), style: small),
                        ],
                      ),
                    ),
                    if (f.prs > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(colors: fire),
                        ),
                        child: Text('${f.prs} PR', style: bebas(16)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(f.title.toUpperCase(), style: bebas(28)),
                Row(
                  children: [
                    for (final (v, l) in [(fmtK(app.disp(f.volume)), app.unit), ('${f.sets}', 'sets'), ('${f.minutes}', 'min')])
                      Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(text: v, style: bebas(24, cyan)),
                              TextSpan(text: ' $l', style: small),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (f.top.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('🏋️ ${f.top}', style: small),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final e in reactionEmojis)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            app.react(f.id, e);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: mine == e ? pink.withValues(alpha: .35) : faint,
                              border: Border.all(color: mine == e ? pink : Colors.transparent),
                            ),
                            child: AnimatedScale(
                              scale: mine == e ? 1.15 : 1,
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.elasticOut,
                              child: Text('$e ${(f.reactions[e] ?? 0) + (mine == e ? 1 : 0)}'),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Board extends StatefulWidget {
  const _Board();
  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  String k = 'Weekly volume';
  @override
  Widget build(BuildContext context) {
    final rows = [(tr('You'), '😎', app.myStats[k]!), for (final f in app.friends) (f.name, f.emoji, app.friendStats(f)[k]!)]..sort((a, b) => b.$3.compareTo(a.$3));
    final hi = max(1.0, rows.first.$3);
    String fmt(double v) => k == 'Streak' ? tr('{0} days', [v.round()]) : '${fmtK(app.disp(v))} ${app.unit}';
    return ListView(
      cacheExtent: 1500,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      children: [
        Wrap(
          spacing: 6,
          children: [for (final m in app.myStats.keys) ChoiceChip(label: Text(tr(m)), selected: k == m, onSelected: (_) => setState(() => k = m))],
        ),
        const SizedBox(height: 12),
        for (final (i, r) in rows.indexed)
          SpringIn(
            i,
            Glass(
              key: ValueKey('$k$i'),
              glow: r.$1 == tr('You')
                  ? lime
                  : i == 0
                  ? gold
                  : purple,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text(i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}', style: i < 3 ? const TextStyle(fontSize: 22) : bebas(24, muted))),
                  avatar(r.$2, size: 38, colors: r.$1 == tr('You') ? cl : pp),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        bar(r.$3 / hi, colors: r.$1 == tr('You') ? cl : pp, h: 6),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(fmt(r.$3), style: bebas(20)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Friends extends StatelessWidget {
  const _Friends();

  Future<void> _add(BuildContext context) async {
    final c = TextEditingController();
    final n = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(tr('ADD FRIEND'), style: bebas(28)),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(prefixText: '@', hintText: 'username'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: Text(tr('Add')))],
      ),
    );
    if (n == null || n.isEmpty) return;
    const em = ['🐯', '🦅', '🐉', '🦈', '🔥', '🚀', '🐻', '💎'];
    app.friends.add(Friend(n, em[n.hashCode.abs() % em.length], n.hashCode.abs() % 100000));
    app.save();
  }

  @override
  Widget build(BuildContext context) => ListView(
    cacheExtent: 1500,
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
    children: [
      NeonButton(tr('ADD FRIEND'), icon: Icons.person_add_alt_1_rounded, expand: true, onTap: () => _add(context)),
      const SizedBox(height: 8),
      Text(tr('Friends are simulated on-device until a sync server is connected.'), style: small.copyWith(fontSize: 11), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      for (final f in app.friends)
        Glass(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              avatar(f.emoji),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(tr('🔥 {0} day streak · {1} this week', [app.friendStats(f)['Streak']!.round(), '${fmtK(app.disp(app.friendStats(f)['Weekly volume']!))} ${app.unit}']), style: small),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.person_remove_rounded, color: muted),
                onPressed: () {
                  app.friends.remove(f);
                  app.save();
                },
              ),
            ],
          ),
        ),
    ],
  );
}
