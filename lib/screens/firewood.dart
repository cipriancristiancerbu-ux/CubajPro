import 'package:flutter/material.dart';

import '../config.dart';
import '../data.dart';
import '../dialogs.dart';
import '../models.dart';
import '../state.dart';
import '../ui.dart';

/// Lemn de foc: steri × coeficient = m³ masă.
class FirewoodScreen extends StatefulWidget {
  const FirewoodScreen({super.key, required this.s});
  final AppState s;

  @override
  State<FirewoodScreen> createState() => _FirewoodScreenState();
}

class _FirewoodScreenState extends State<FirewoodScreen> {
  AppState get s => widget.s;
  String sp = 'Fag';
  int fk = 0;
  final hum = TextEditingController();
  final k = TextEditingController();
  final st = TextEditingController();
  final a = TextEditingController();
  final b = TextEditingController();
  final h = TextEditingController();

  @override
  void initState() {
    super.initState();
    hum.text = s.fN(defaultMoisture(sp));
    k.text = s.fN(firewoodFactors[fk][2]);
  }

  @override
  void dispose() {
    for (final c in [hum, k, st, a, b, h]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _steri {
    final x = pn(a.text), y = pn(b.text), z = pn(h.text);
    if (x > 0 && y > 0 && z > 0) return x * y * z;
    return pn(st.text);
  }

  double get _k => clampFactor(fk, pn(k.text));

  void _add() {
    final steri = _steri, kk = _k, v = steri * kk;
    if (v <= 0) return toast(context, s.t('errF'));
    final l = s.openList('f');
    if (l == null) {
      newListDialog(context, s, sec: 'f');
      return;
    }
    if (!s.canAddRow(l)) {
      proGate(context, s, s.t('proRows', {'n': Config.freeRows}));
      return;
    }
    s.addItem(
      l,
      Item(
        id: uid(), type: 'f', sp: sp, u: pn(hum.text) > 0 ? pn(hum.text) : defaultMoisture(sp),
        n: 1, v: v, st: steri, k: kk, fk: fk,
      ),
    );
    toast(context, s.t('added', {'x': s.f3(v)}));
    for (final c in [st, a, b, h]) {
      c.clear();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final f = firewoodFactors[fk];
    final fixed = f[0] == f[1];
    final l = s.openList('f');
    void up(_) => setState(() {});
    const sp8 = SizedBox(width: 8);
    return Column(children: [
      ResultBand(
        big: s.f3(_steri * _k),
        sub: l == null ? s.t('noList') : '${l.name} · ${s.f3(l.vol)} m³',
        strong: s.money(l?.value ?? 0),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(10), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                CurBar(s: s, sec: 'f', onNew: () => newListDialog(context, s, sec: 'f')),
                const SizedBox(height: 12),
                SpeciesRow(s: s, value: sp, hum: hum, onSpecies: (v) => setState(() => sp = v)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      // ignore: deprecated_member_use
                      value: fk,
                      isDense: true,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: s.t('fk')),
                      style: TextStyle(fontSize: 13.5, color: Theme.of(context).colorScheme.onSurface),
                      items: [
                        for (var i = 0; i < firewoodFactors.length; i++)
                          DropdownMenuItem(value: i, child: Text(s.t('fk$i'), overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() {
                        fk = v ?? 0;
                        k.text = s.fN(firewoodFactors[fk][2]);
                      }),
                    ),
                  ),
                  sp8,
                  SizedBox(
                    width: 92,
                    child: Focus(
                      onFocusChange: (has) {
                        if (!has) setState(() => k.text = s.fN(_k));
                      },
                      child: NumField(c: k, label: s.t('coef'), readOnly: fixed, onChanged: up),
                    ),
                  ),
                ]),
                Hint(fixed
                    ? s.t('fixed', {'m': s.fN(f[2])})
                    : s.t('range', {'a': s.fN(f[0]), 'b': s.fN(f[1]), 'm': s.fN(f[2])})),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(flex: 8, child: NumField(c: st, label: s.t('steri'), hint: '10', onChanged: up, onSubmit: _add)),
                  sp8,
                  Expanded(
                    flex: 14,
                    child: SizedBox(
                      height: 44,
                      child: FilledButton(onPressed: _add, child: Text(s.t('addF'), textAlign: TextAlign.center)),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(s.t('stack'), style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: NumField(c: a, label: 'L', onChanged: up)),
                  sp8,
                  Expanded(child: NumField(c: b, label: 'l', onChanged: up)),
                  sp8,
                  Expanded(child: NumField(c: h, label: 'H', onChanged: up)),
                ]),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: marker, minimumSize: const Size.fromHeight(46)),
                  onPressed: () => finishDialog(context, s, 'f'),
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
