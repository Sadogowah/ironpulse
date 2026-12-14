import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'workout.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final ws = app.sorted;
          return Screen(
            tr('Workout history'),
            ws.isEmpty
                ? Center(child: Text(tr('No workouts yet'), style: small))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                    itemCount: ws.length,
                    itemBuilder: (_, i) {
                      final w = ws[i];
                      return Glass(
                        glow: w.prs > 0 ? gold : purple,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutDetail(w))),
                        child: Row(children: [
                          SizedBox(width: 62, child: Text(dateStr(w.start).toUpperCase(), style: bebas(22, cyan))),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(w.name.toUpperCase(), style: bebas(22), overflow: TextOverflow.ellipsis),
                              Text('${w.duration.inMinutes} min · ${w.sets} ${tr('sets')} · ${fmtK(app.disp(w.volume))} ${app.unit}', style: small),
                            ]),
                          ),
                          if (w.prs > 0) Text('${w.prs} 🏆', style: bebas(20, gold)),
                          const Icon(Icons.chevron_right_rounded, color: muted),
                        ]),
                      );
                    },
                  ),
          );
        },
      );
}

class WorkoutDetail extends StatelessWidget {
  final Workout w;
  const WorkoutDetail(this.w, {super.key});
  @override
  Widget build(BuildContext context) => Screen(
        w.name,
        ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          Text('${dateStr(w.start)} · ${w.duration.inMinutes} min · ${fmtK(app.disp(w.volume))} ${app.unit}', style: small),
          const SizedBox(height: 12),
          for (final e in w.ex)
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.ex(e.ex).name.toUpperCase(), style: bebas(22, cyan)),
                if (e.note.isNotEmpty) Text(e.note, style: small),
                for (final (i, s) in e.sets.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      SizedBox(width: 28, child: Text(s.t == 'N' ? '${i + 1}' : s.t, style: bebas(18, s.t == 'N' ? Colors.white : gold))),
                      Text('${app.num(app.disp(s.kg))} ${app.unit} × ${s.reps}', style: bebas(20)),
                      if (s.rpe != null) Text('   RPE ${app.num(s.rpe!)}', style: small),
                      const Spacer(),
                      Text('1RM ${app.num(app.disp(s.e1rm))}', style: small),
                    ]),
                  ),
              ]),
            ),
          Row(children: [
            Expanded(child: NeonButton(tr('SHARE'), icon: Icons.ios_share_rounded, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryScreen(w))))),
            const SizedBox(width: 10),
            Expanded(
              child: NeonButton(tr('Delete').toUpperCase(), icon: Icons.delete_outline_rounded, colors: const [pink, orange], onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(content: Text(tr('Delete workout?')), actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel'))),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Delete'), style: const TextStyle(color: pink))),
                  ]),
                );
                if (ok == true) {
                  app.workouts.remove(w);
                  app.save();
                  if (context.mounted) Navigator.pop(context);
                }
              }),
            ),
          ]),
        ]),
      );
}
