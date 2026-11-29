import 'package:flutter/material.dart';

import '../config.dart';
import '../data.dart';
import '../dialogs.dart';
import '../models.dart';
import '../state.dart';
import '../ui.dart';

/// Bușteni: Huber (diametru la mijloc) sau Smalian (Pro).
class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key, required this.s});
  final AppState s;

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  AppState get s => widget.s;
  String sp = 'Molid';
  bool smalian = false;
  final hum = TextEditingController();
  final len = TextEditingController(text: '4');
  final d = TextEditingController();
  final d2 = TextEditingController();
  final bark = TextEditingController(text: '0');
  final n = TextEditingController(text: '1');
  final dFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    hum.text = s.fN(defaultMoisture(sp));
  }

  @override
  void dispose() {
    for (final c in [hum, len, d, d2, bark, n]) {
      c.dispose();
    }
    dFocus.dispose();
    super.dispose();
  }

  ({double v, double len, double d, double d2, int n}) _calc() {
    final l = pn(len.text);
    final cnt = pn(n.text).round().clamp(1, 100000).toInt();
    final b = s.pro ? pn(bark.text) : 0.0;
    final a = (pn(d.text) - b).floorToDouble();
    if (a <= 0 || l <= 0) return (v: 0.0, len: l, d: a, d2: 0.0, n: cnt);
    if (smalian && s.pro) {
      final c = (pn(d2.text) - b).floorToDouble();
      if (c <= 0) return (v: 0.0, len: l, d: a, d2: c, n: cnt);
      return (v: l * (area(a) + area(c)) / 2 * cnt, len: l, d: a, d2: c, n: cnt);
    }
    return (v: area(a) * l * cnt, len: l, d: a, d2: 0.0, n: cnt);
  }

  void _add() {
    final r = _calc();
    if (r.v <= 0) return toast(context, s.t('errB'));
    final l = s.openList('b');
    if (l == null) {
      newListDialog(context, s, sec: 'b');
      return;
    }
    if (!s.canAddRow(l)) {
      proGate(context, s, s.t('proRows', {'n': Config.freeRows}));
      return;
    }
    s.addItem(
      l,
      Item(
        id: uid(), type: 'b', sp: sp, u: pn(hum.text) > 0 ? pn(hum.text) : defaultMoisture(sp),
        n: r.n, v: r.v, len: r.len, d: r.d, d2: r.d2 > 0 ? r.d2 : null,
      ),
    );
    toast(context, s.t('added', {'x': s.f3(r.v)}));
    d.clear();
    d2.clear();
    n.text = '1';
    dFocus.requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!s.pro && smalian) smalian = false;
    final r = _calc();
    final l = s.openList('b');
    void up(_) => setState(() {});
    return Column(children: [
      ResultBand(
        big: s.f3(r.v),
        sub: l == null ? s.t('noList') : '${l.name} · ${s.f3(l.vol)} m³',
        strong: s.money(l?.value ?? 0),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(10), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                CurBar(s: s, sec: 'b', onNew: () => newListDialog(context, s, sec: 'b')),
                const SizedBox(height: 12),
                SpeciesRow(s: s, value: sp, hum: hum, onSpecies: (v) => setState(() => sp = v)),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    ButtonSegment(value: false, label: Text(s.t('huber'), style: const TextStyle(fontSize: 12.5))),
                    ButtonSegment(
                      value: true,
                      label: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(s.t('smal'), style: const TextStyle(fontSize: 12.5)),
                        if (!s.pro) const Lock(),
                      ]),
                    ),
                  ],
                  selected: {smalian},
                  onSelectionChanged: (v) {
                    if (v.first && !s.pro) {
                      proGate(context, s, s.t('proSmal'));
                      return;
                    }
                    setState(() => smalian = v.first);
                  },
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: NumField(c: len, label: s.t('len'), onChanged: up)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NumField(c: d, focus: dFocus, label: s.t(smalian ? 'd1' : 'dMid'), hint: '32', onChanged: up, onSubmit: _add),
                  ),
                ]),
                if (smalian) ...[
                  const SizedBox(height: 10),
                  NumField(c: d2, label: s.t('d2'), onChanged: up, onSubmit: _add),
                ],
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    flex: 9,
                    child: NumField(
                      c: bark,
                      label: s.t('bark') + (s.pro ? '' : ' 🔒'),
                      readOnly: !s.pro,
                      onTap: s.pro ? null : () => proGate(context, s, s.t('proBark')),
                      onChanged: up,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(width: 62, child: NumField(c: n, label: s.t('pcs'), integer: true, onChanged: up)),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 13,
                    child: SizedBox(
                      height: 44,
                      child: FilledButton(onPressed: _add, child: Text(s.t('addB'), textAlign: TextAlign.center)),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                QuickChips(s: s, values: quickLengths, unit: 'm', onPick: (v) => setState(() => len.text = v)),
                Hint(s.t('hintB')),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: marker, minimumSize: const Size.fromHeight(46)),
                  onPressed: () => finishDialog(context, s, 'b'),
                  child: Text(s.t('finish'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
          if (l != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: ItemsTable(
                  s: s,
                  l: l,
                  onTap: (x) => editItemDialog(context, s, l, x),
                  onDelete: (x) {
                    final undo = s.removeItem(l, x);
                    toast(context, s.t('rowDel'), undo: undo, undoLabel: s.t('undo'));
                  },
                ),
              ),
            ),
        ]),
      ),
    ]);
  }
}
