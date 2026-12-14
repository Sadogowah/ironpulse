import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: ListenableBuilder(
      listenable: app,
      builder: (_, _) => Screen(
        tr('Body & photos'),
        const TabBarView(children: [_Measure(), _Photos()]),
        bottom: TabBar(
          tabs: [
            Tab(text: tr('MEASUREMENTS')),
            Tab(text: tr('PHOTOS')),
          ],
        ),
      ),
    ),
  );
}

class _Measure extends StatefulWidget {
  const _Measure();
  @override
  State<_Measure> createState() => _MeasureState();
}

class _MeasureState extends State<_Measure> {
  String k = 'weight';
  String u(String key) => key == 'weight'
      ? app.unit
      : app.lb
      ? 'in'
      : 'cm';
  double conv(String key, double v) => key == 'weight'
      ? app.disp(v)
      : app.lb
      ? v / 2.54
      : v;
  double back(String key, double v) => key == 'weight'
      ? app.fromDisp(v)
      : app.lb
      ? v * 2.54
      : v;

  Future<void> _log() async {
    final vals = <String, double>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('LOG MEASUREMENTS'), style: bebas(28)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in bodyMetrics)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: tr(m), suffixText: u(m)),
                    onChanged: (v) {
                      final d = double.tryParse(v.replaceAll(',', '.'));
                      d == null ? vals.remove(m) : vals[m] = back(m, d);
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Save')))],
      ),
    );
    if (ok == true && vals.isNotEmpty) {
      app.body.add(BodyLog(DateTime.now(), vals));
      app.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = app.metric(k);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          children: [for (final m in bodyMetrics) ChoiceChip(label: Text(tr(m).toUpperCase()), selected: k == m, onSelected: (_) => setState(() => k = m))],
        ),
        const SizedBox(height: 12),
        Glass(
          key: ValueKey(k),
          glow: lime,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (data.isNotEmpty)
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (r) => const LinearGradient(colors: cl).createShader(r),
                      child: Roll(conv(k, data.last.$2), bebas(60), dec: 1),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(left: 6, bottom: 6),
                    child: Text(u(k).toUpperCase(), style: bebas(22, muted)),
                  ),
                  const Spacer(),
                  if (data.length > 1) Text('${data.last.$2 >= data.first.$2 ? '+' : ''}${app.num(conv(k, data.last.$2) - conv(k, data.first.$2))} ${u(k)}', style: bebas(22, cyan)),
                ],
              ),
              const SizedBox(height: 12),
              areaChart([for (final d in data) conv(k, d.$2)], labels: [for (final d in data) dateStr(d.$1)], colors: k == 'waist' ? pp : cl),
            ],
          ),
        ),
        NeonButton(tr('LOG TODAY'), icon: Icons.add_rounded, expand: true, onTap: _log),
        const SizedBox(height: 16),
        for (final b in app.body.reversed.take(20))
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                SizedBox(width: 60, child: Text(dateStr(b.d).toUpperCase(), style: bebas(18, cyan))),
                Expanded(child: Text(b.m.entries.map((e) => '${e.key} ${app.num(conv(e.key, e.value))}').join(' · '), style: small)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Photos extends StatefulWidget {
  const _Photos();
  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  int? a, b;
  double split = .5;

  Future<void> _add(ImageSource s) async {
    final x = await ImagePicker().pickImage(source: s, maxWidth: 1600, imageQuality: 85);
    if (x != null) await app.addPhoto(x.path);
  }

  @override
  Widget build(BuildContext context) {
    final ps = app.photos..sort((x, y) => x.d.compareTo(y.d));
    final before = ps.isEmpty ? null : ps[(a ?? 0).clamp(0, ps.length - 1)], after = ps.isEmpty ? null : ps[(b ?? ps.length - 1).clamp(0, ps.length - 1)];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: NeonButton(tr('CAMERA'), icon: Icons.photo_camera_rounded, onTap: () => _add(ImageSource.camera)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: NeonButton(tr('GALLERY'), icon: Icons.photo_library_rounded, colors: cl, onTap: () => _add(ImageSource.gallery)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (ps.length < 2)
          Glass(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(tr('Add at least 2 photos to unlock the before/after slider. Same pose, same light, every 2–4 weeks.'), textAlign: TextAlign.center, style: small),
            ),
          )
        else
          Glass(
            glow: pink,
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                title(tr('Before / after')),
                AspectRatio(
                  aspectRatio: 3 / 4,
                  child: LayoutBuilder(
                    builder: (_, c) => GestureDetector(
                      onHorizontalDragUpdate: (d) => setState(() => split = (split + d.delta.dx / c.maxWidth).clamp(0, 1)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(File(after!.path), fit: BoxFit.cover),
                            ClipRect(
                              clipper: _Left(split),
                              child: Image.file(File(before!.path), fit: BoxFit.cover),
                            ),
                            Positioned(
                              left: c.maxWidth * split - 2,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 4,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: pp, begin: Alignment.topCenter, end: Alignment.bottomCenter),
                                  boxShadow: [BoxShadow(color: pink, blurRadius: 12)],
                                ),
                              ),
                            ),
                            Positioned(
                              left: c.maxWidth * split - 20,
                              top: c.maxHeight / 2 - 20,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: pp),
                                ),
                                child: const Icon(Icons.compare_arrows_rounded),
                              ),
                            ),
                            Positioned(left: 10, top: 10, child: Text('${tr('BEFORE')} · ${dateStr(before.d)}', style: bebas(18))),
                            Positioned(right: 10, top: 10, child: Text('${tr('AFTER')} · ${dateStr(after.d)}', style: bebas(18))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(tr('Long-press a photo below to set BEFORE, tap to set AFTER'), style: small.copyWith(fontSize: 11)),
              ],
            ),
          ),
        if (ps.isNotEmpty) title(tr('Timeline'), colors: cl),
        for (final (i, p) in ps.reversed.indexed)
          SpringIn(
            i,
            GestureDetector(
              onTap: () => setState(() => b = ps.indexOf(p)),
              onLongPress: () => setState(() => a = ps.indexOf(p)),
              child: Glass(
                padding: const EdgeInsets.all(8),
                glow: p == before
                    ? pink
                    : p == after
                    ? lime
                    : purple,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(p.path), width: 80, height: 100, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dateStr(p.d).toUpperCase(), style: bebas(24)),
                          Text(
                            p == before
                                ? tr('BEFORE')
                                : p == after
                                ? tr('AFTER')
                                : tr('{0} days ago', [DateTime.now().difference(p.d).inDays]),
                            style: small,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: pink),
                      onPressed: () {
                        app.photos.remove(p);
                        a = b = null;
                        app.save();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Left extends CustomClipper<Rect> {
  final double f;
  _Left(this.f);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * f, s.height);
  @override
  bool shouldReclip(_Left o) => o.f != f;
}
