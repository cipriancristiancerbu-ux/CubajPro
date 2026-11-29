import 'package:flutter/material.dart';

import '../config.dart';
import '../data.dart';
import '../dialogs.dart';
import '../models.dart';
import '../state.dart';
import '../ui.dart';

/// Cherestea: lungime (m) × lățime (cm) × grosime (cm) × bucăți.
class LumberScreen extends StatefulWidget {
  const LumberScreen({super.key, required this.s});
  final AppState s;

  @override
  State<LumberScreen> createState() => _LumberScreenState();
}

class _LumberScreenState extends State<LumberScreen> {
  AppState get s => widget.s;
  String sp = 'Molid';
  bool unedged = false;
  final hum = TextEditingController();
  final len = TextEditingController(text: '4');
  final w = TextEditingController();
  final g = TextEditingController();
  final n = TextEditingController(text: '1');
  final p = TextEditingController();
  final wFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    hum.text = s.fN(defaultMoisture(sp));
  }

  @override
  void dispose() {
    for (final c in [hum, len, w, g, n, p]) {
      c.dispose();
    }
    wFocus.dispose();
    super.dispose();
  }

  double get _vol {
    final cnt = pn(n.text).round().clamp(1, 100000).toInt();
    return pn(len.text) * pn(w.text) / 100 * pn(g.text) / 100 * cnt;
  }

  void _add() {
    final v = _vol;
    if (v <= 0) return toast(context, s.t('errC'));
    final l = s.openList('c');
    if (l == null) {
      newListDialog(context, s, sec: 'c');
      return;
    }
    if (!s.canAddRow(l)) {
      proGate(context, s, s.t('proRows', {'n': Config.freeRows}));
      return;
    }
    s.addItem(
      l,
      Item(
        id: uid(), type: 'c', sp: sp, u: pn(hum.text) > 0 ? pn(hum.text) : defaultMoisture(sp),
        n: pn(n.text).round().clamp(1, 100000).toInt(), v: v,
        len: pn(len.text), w: pn(w.text), g: pn(g.text), unedged: unedged,
        p: s.pro ? pn(p.text) : 0,
      ),
    );
    toast(context, s.t('added', {'x': s.f3(v)}));
    // După adăugare: rămân lungimea și specia; restul se golește.
    w.clear();
    g.clear();
    n.text = '1';
    if (s.pro) p.clear();
    wFocus.requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!s.pro) {
      if (p.text != '0') p.text = '0';
    } else if (p.text == '0') {
      p.clear();
    }
    final l = s.openList('c');
    void up(_) => setState(() {});
    const sp8 = SizedBox(width: 8);
    return Column(children: [
      ResultBand(
        big: s.f3(_vol),
        sub: l == null ? s.t('noList') : '${l.name} · ${s.f3(l.vol)} m³',
        strong: s.money(l?.value ?? 0),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(10), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                CurBar(s: s, sec: 'c', onNew: () => newListDialog(context, s, sec: 'c')),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    ButtonSegment(value: false, label: Text(s.t('edged'), style: const TextStyle(fontSize: 12.5))),
                    ButtonSegment(value: true, label: Text(s.t('unedged'), style: const TextStyle(fontSize: 12.5))),
                  ],
                  selected: {unedged},
                  onSelectionChanged: (v) => setState(() => unedged = v.first),
                ),
                const SizedBox(height: 10),
                SpeciesRow(s: s, value: sp, hum: hum, onSpecies: (v) => setState(() => sp = v)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: NumField(c: len, label: s.t('len'), onChanged: up)),
                  sp8,
                  Expanded(child: NumField(c: w, focus: wFocus, label: s.t(unedged ? 'widM' : 'wid'), hint: '15', onChanged: up)),
                  sp8,
                  Expanded(child: NumField(c: g, label: s.t('thk'), hint: s.fN(2.5), onChanged: up, onSubmit: _add)),
                ]),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  SizedBox(width: 62, child: NumField(c: n, label: s.t('pcs'), integer: true, onChanged: up)),
                  sp8,
                  Expanded(
                    flex: 9,
                    child: NumField(
                      c: p,
                      label: s.t('pm3') + (s.pro ? '' : ' 🔒'),
                      hint: s.cs,
                      readOnly: !s.pro,
                      onTap: s.pro ? null : () => proGate(context, s, s.t('proPrice')),
                    ),
                  ),
                  sp8,
                  Expanded(
                    flex: 13,
                    child: SizedBox(
                      height: 44,
                      child: FilledButton(onPressed: _add, child: Text(s.t('addC'), textAlign: TextAlign.center)),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Text(s.t('qLen'), style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 4),
                QuickChips(s: s, values: quickLengths, unit: 'm', onPick: (v) => setState(() => len.text = v)),
                const SizedBox(height: 8),
                Text(s.t('qThk'), style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 4),
                QuickChips(s: s, values: quickThickness, unit: 'cm', small: true, onPick: (v) => setState(() => g.text = v)),
                Hint(s.t(unedged ? 'hintCn' : 'hintC')),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: marker, minimumSize: const Size.fromHeight(46)),
                  onPressed: () => finishDialog(context, s, 'c'),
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
