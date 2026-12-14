import 'dart:io';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../store.dart';
import '../ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context) async {
    final f = File('${(await getTemporaryDirectory()).path}/ironpulse_export.csv');
    await f.writeAsString(app.csv());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'text/csv')],
        subject: 'IRONPULSE export',
      ),
    );
  }

  Future<bool> _confirm(BuildContext context, String msg) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(msg),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Yes', style: TextStyle(color: pink)),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      Widget sw(String t, String sub, bool v, void Function(bool) f) => SwitchListTile(
        title: Text(t),
        subtitle: Text(sub, style: small),
        value: v,
        activeThumbColor: pink,
        onChanged: (x) {
          f(x);
          app.save();
        },
      );
      Widget group(String t, List<Widget> c, [List<Color> col = pp]) => Glass(
        padding: const EdgeInsets.symmetric(vertical: 8),
        glow: col.last,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: title(t, colors: col),
            ),
            ...c,
          ],
        ),
      );
      return Screen(
        'Settings',
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            group('Profile', [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextFormField(
                  initialValue: app.name,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  onFieldSubmitted: (v) => {app.name = v.trim().isEmpty ? 'Athlete' : v.trim(), app.save()},
                ),
              ),
              ListTile(
                title: const Text('Weekly goal'),
                trailing: DropdownButton<int>(
                  value: app.weeklyGoal,
                  items: [for (var i = 1; i <= 7; i++) DropdownMenuItem(value: i, child: Text('$i workouts'))],
                  onChanged: (v) => {app.weeklyGoal = v!, app.save()},
                ),
              ),
            ]),
            group('Workout', [
              ListTile(
                title: const Text('Units'),
                trailing: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('KG')),
                    ButtonSegment(value: true, label: Text('LB')),
                  ],
                  selected: {app.lb},
                  onSelectionChanged: (s) => {app.lb = s.first, app.save()},
                ),
              ),
              ListTile(
                title: const Text('Default rest timer'),
                trailing: DropdownButton<int>(
                  value: app.restSec,
                  items: [
                    for (final s in [30, 60, 90, 120, 150, 180, 240, 300]) DropdownMenuItem(value: s, child: Text('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}')),
                  ],
                  onChanged: (v) => {app.restSec = v!, app.save()},
                ),
              ),
              sw('Timer sound', 'Beep when rest is over', app.sound, (v) => app.sound = v),
              sw('Haptics', 'Vibrate on rest end and PRs', app.haptics, (v) => app.haptics = v),
            ], cl),
            group(
              'Connections',
              [
                sw('Health Connect / Google Fit', 'Coming soon: needs Health Connect setup. Toggle saved only.', app.health, (v) => app.health = v),
                sw('Smartwatch (Wear OS)', 'Coming soon: companion app not built yet. Toggle saved only.', app.watch, (v) => app.watch = v),
                ListTile(
                  leading: const Icon(Icons.widgets_rounded, color: lime),
                  title: const Text('Home screen widget'),
                  subtitle: Text('Long-press your home screen → Widgets → IRONPULSE', style: small),
                  trailing: TextButton(
                    onPressed: () => HomeWidget.requestPinWidget(androidName: 'IronPulseWidget').catchError((_) {}),
                    child: const Text('ADD'),
                  ),
                ),
              ],
              const [cyan, lime],
            ),
            group(
              'Data',
              [
                ListTile(
                  leading: const Icon(Icons.file_download_rounded, color: cyan),
                  title: const Text('Export CSV'),
                  subtitle: Text('All sets, works offline', style: small),
                  onTap: () => _export(context),
                ),
                ListTile(
                  leading: const Icon(Icons.science_rounded, color: purple),
                  title: const Text('Load demo data'),
                  onTap: () async {
                    if (await _confirm(context, 'Replace everything with demo data?')) {
                      app.resetAll();
                      app.seedDemo();
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: pink),
                  title: const Text('Reset all data', style: TextStyle(color: pink)),
                  onTap: () async {
                    if (await _confirm(context, 'Delete all workouts, routines, measurements and photos?')) app.resetAll();
                  },
                ),
              ],
              const [pink, orange],
            ),
            Center(child: Text('IRONPULSE v1.0 · data stays on your device', style: small)),
          ],
        ),
      );
    },
  );
}
