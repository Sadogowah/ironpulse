import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n.dart';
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

  Future<void> _backup(BuildContext context) async {
    final f = File('${(await getTemporaryDirectory()).path}/ironpulse_backup_${DateTime.now().toIso8601String().substring(0, 10)}.json');
    await f.writeAsString(jsonEncode(app.toJson()));
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')], subject: 'IRONPULSE backup'));
  }

  Future<void> _restore(BuildContext context) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    try {
      final j = jsonDecode(utf8.decode(await files.first.readAsBytes())) as Map;
      if (!j.containsKey('workouts') || !context.mounted || !await _confirm(context, tr('Replace everything with this backup?'))) return;
      app.restore(j);
      if (context.mounted) toast(context, tr('Backup restored ✓'));
    } catch (_) {
      if (context.mounted) toast(context, tr('That file is not an IRONPULSE backup'));
    }
  }

  Future<bool> _confirm(BuildContext context, String msg) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(msg),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel'))),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('Yes'), style: TextStyle(color: pink)),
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
        tr('Settings'),
        ListView(
          cacheExtent: 1500,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            group(tr('Profile'), [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextFormField(
                  initialValue: app.name,
                  decoration: InputDecoration(labelText: tr('Display name')),
                  onFieldSubmitted: (v) => {app.name = v.trim().isEmpty ? 'Athlete' : v.trim(), app.save()},
                ),
              ),
              ListTile(
                title: Text(tr('Weekly goal')),
                trailing: DropdownButton<int>(
                  value: app.weeklyGoal,
                  items: [for (var i = 1; i <= 7; i++) DropdownMenuItem(value: i, child: Text(tr('{0} workouts', [i])))],
                  onChanged: (v) => {app.weeklyGoal = v!, app.save()},
                ),
              ),
            ]),
            group(tr('Workout'), [
              ListTile(
                title: Text(tr('Language')),
                trailing: DropdownButton<String>(
                  value: lang,
                  items: [for (final e in langs.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                  onChanged: (v) {
                    langNote.value = v!;
                    app.save();
                  },
                ),
              ),
              for (final (lbl, lower) in [(tr('Increase per workout · upper body'), false), (tr('Increase per workout · legs'), true)])
                ListTile(
                  title: Text(lbl),
                  subtitle: Text(tr('Default for every exercise. Change per exercise in routines.'), style: small),
                  trailing: Container(
                    width: 96,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(12)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('+', style: bebas(22, lime)),
                      IntrinsicWidth(child: TextFormField(
                      key: ValueKey('$lower${app.lb}'),
                      initialValue: app.num(app.disp(lower ? app.incLower : app.incUpper)),
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: bebas(22, lime),
                      decoration: const InputDecoration(isDense: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 8)),
                      onChanged: (v) {
                        final d = double.tryParse(v.replaceAll(',', '.'));
                        if (d == null) return;
                        final kg = app.fromDisp(d.clamp(0, 50).toDouble());
                        lower ? app.incLower = kg : app.incUpper = kg;
                        app.save();
                      },
                    )),
                      Text(' ${app.unit.toUpperCase()}', style: bebas(18, muted)),
                    ]),
                  ),
                ),
              ListTile(
                title: Text(tr('Units')),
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
                title: Text(tr('Default rest timer')),
                trailing: DropdownButton<int>(
                  value: app.restSec,
                  items: [
                    for (final s in [30, 60, 90, 120, 150, 180, 240, 300]) DropdownMenuItem(value: s, child: Text('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}')),
                  ],
                  onChanged: (v) => {app.restSec = v!, app.save()},
                ),
              ),
              sw(tr('Timer sound'), tr('Beep when rest is over'), app.sound, (v) => app.sound = v),
              sw(tr('Haptics'), tr('Vibrate on rest end and PRs'), app.haptics, (v) => app.haptics = v),
            ], cl),
            group(
              tr('Connections'),
              [
                sw(tr('Health Connect / Google Fit'), tr('Coming soon: needs Health Connect setup. Toggle saved only.'), app.health, (v) => app.health = v),
                sw(tr('Smartwatch (Wear OS)'), tr('Coming soon: companion app not built yet. Toggle saved only.'), app.watch, (v) => app.watch = v),
                ListTile(
                  leading: const Icon(Icons.widgets_rounded, color: lime),
                  title: Text(tr('Home screen widget')),
                  subtitle: Text(tr('Long-press your home screen → Widgets → IRONPULSE'), style: small),
                  trailing: TextButton(
                    onPressed: () => HomeWidget.requestPinWidget(androidName: 'IronPulseWidget').catchError((_) {}),
                    child: Text(tr('ADD')),
                  ),
                ),
              ],
              const [cyan, lime],
            ),
            group(
              tr('Data'),
              [
                ListTile(leading: const Icon(Icons.backup_rounded, color: lime), title: Text(tr('Back up all data')), subtitle: Text(tr('Save a backup file (Drive, email…) to restore after reinstalling'), style: small), onTap: () => _backup(context)),
                ListTile(leading: const Icon(Icons.restore_rounded, color: lime), title: Text(tr('Restore backup')), onTap: () => _restore(context)),
                ListTile(
                  leading: const Icon(Icons.file_download_rounded, color: cyan),
                  title: Text(tr('Export CSV')),
                  subtitle: Text(tr('All sets, works offline'), style: small),
                  onTap: () => _export(context),
                ),
                ListTile(
                  leading: const Icon(Icons.science_rounded, color: purple),
                  title: Text(tr('Load demo data')),
                  onTap: () async {
                    if (await _confirm(context, tr('Replace everything with demo data?'))) {
                      app.resetAll();
                      app.seedDemo();
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: pink),
                  title: Text(tr('Reset all data'), style: TextStyle(color: pink)),
                  onTap: () async {
                    if (await _confirm(context, tr('Delete all workouts, routines, measurements and photos?'))) app.resetAll();
                  },
                ),
              ],
              const [pink, orange],
            ),
            Center(child: Text(tr('IRONPULSE v1.3.2 · data stays on your device'), style: small)),
          ],
        ),
      );
    },
  );
}
