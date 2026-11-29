import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';

import 'ads.dart';
import 'config.dart';
import 'data.dart';
import 'export.dart';
import 'models.dart';
import 'screens/pro.dart' show openUrl;
import 'services.dart';
import 'state.dart';
import 'ui.dart';

const _gap = SizedBox(height: 12);
const _w8 = SizedBox(width: 8);

Future<void> proGate(BuildContext c, AppState s, String what) => showDialog<void>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('proT')),
        content: Text(s.t('proMsg', {'x': what})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('close'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              s.go(4);
            },
            child: Text(s.t('seePro')),
          ),
        ],
      ),
    );

Future<void> newListDialog(BuildContext c, AppState s, {String sec = 'b'}) async {
  final name = TextEditingController();
  var sel = sec;
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(s.t('newT')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: s.t('lName'), hintText: s.t('lNameP')),
            ),
            _gap,
            Text(s.t('section'), style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final k in ['b', 'c', 'f'])
                  ButtonSegment(value: k, label: Text(s.sec(k), style: const TextStyle(fontSize: 12))),
              ],
              selected: {sel},
              onSelectionChanged: (v) => set(() => sel = v.first),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('saveStart'))),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final n = name.text.trim().isEmpty ? '${s.sec(sel)} ${s.lists.length + 1}' : name.text.trim();
  s.newList(n, sel);
  s.go(AppState.tabOf(sel));
  if (c.mounted) toast(c, s.t('created', {'x': n}));
}

Future<void> finishDialog(BuildContext c, AppState s, String sec) async {
  final l = s.openList(sec);
  if (l == null) return newListDialog(c, s, sec: sec);
  if (l.items.isEmpty) {
    toast(c, s.t('empty'));
    return;
  }
  final name = TextEditingController(text: l.name);
  final price = TextEditingController(text: l.price > 0 ? s.fN(l.price) : '');
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      final v = l.valueWith(pn(price.text));
      final tot = '${sec == 'f' ? '${s.f2(l.steri)} ${s.t('stU')} · ' : ''}${s.f3(l.vol)} m³ · ${s.fW(l.kg)}';
      return AlertDialog(
        title: Text(s.t('finish')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${s.t('total')}: $tot', style: const TextStyle(fontWeight: FontWeight.w600)),
              _gap,
              TextField(controller: name, decoration: InputDecoration(labelText: s.t('lName'))),
              _gap,
              NumField(
                c: price,
                label: '${s.t('price')} (${s.pu(sec)})${l.hasItemPrices ? ' ${s.t('priceRest')}' : ''}',
                hint: '900',
                onChanged: (_) => set(() {}),
              ),
              _gap,
              Text('${s.t('value')}: ${s.money(v)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: marker),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('saveTo')),
          ),
        ],
      );
    }),
  );
  if (ok != true) return;
  s.finish(l, name.text, pn(price.text));
  void end() {
    s.go(0);
    if (c.mounted) toast(c, s.t('saved'));
    maybeAskReview(s);
  }

  if (Ads.shouldShowInterstitial(s, sec)) {
    s.lastAdDay = todayIso();
    s.changed();
    Ads.showInterstitial(end);
  } else {
    end();
  }
}

/// Cere o notă în magazin (Google Play / App Store) o singură dată, după câteva liste finalizate.
Future<void> maybeAskReview(AppState s) async {
  if (s.reviewAsked || s.finishes < Config.reviewAfterLists) return;
  s.reviewAsked = true;
  s.changed();
  try {
    final r = InAppReview.instance;
    if (await r.isAvailable()) await r.requestReview();
  } catch (_) {}
}

/// Export PDF: în Pro direct; în varianta gratuită cu o reclamă cu recompensă sau trecere la Pro.
Future<void> pdfGate(BuildContext c, AppState s, VoidCallback action) async {
  if (s.pro) {
    action();
    return;
  }
  final choice = await showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(s.t('rewardT')),
      content: Text(s.t('rewardMsg')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, 'pro'), child: Text(s.t('goPro'))),
        FilledButton.icon(
          icon: const Icon(Icons.play_circle_outline),
          onPressed: () => Navigator.pop(ctx, 'ad'),
          label: Text(s.t('watchAd')),
        ),
      ],
    ),
  );
  if (!c.mounted) return;
  if (choice == 'pro') {
    s.go(4);
  } else if (choice == 'ad') {
    Ads.showRewarded(
      onReward: action,
      onUnavailable: () {
        if (c.mounted) toast(c, s.t('adNotReady'));
      },
    );
  }
}

Future<void> editItemDialog(BuildContext c, AppState s, WoodList l, Item x) async {
  TextEditingController tc(String v) => TextEditingController(text: v);
  var sp = x.sp;
  final hasD2 = (x.d2 ?? 0) > 0;
  final u = tc(s.fN(x.u)), len = tc(s.fN(x.len ?? 0)), d = tc(s.fN(x.d ?? 0)), d2 = tc(s.fN(x.d2 ?? 0));
  final w = tc(s.fN(x.w ?? 0)), g = tc(s.fN(x.g ?? 0)), n = tc('${x.n}');
  final p = tc(s.pro ? (x.p > 0 ? s.fN(x.p) : '') : '0');
  final st = tc(s.fN(x.st ?? 0)), k = tc(s.fN(x.k ?? 0));

  final res = await showDialog<String>(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(s.t('editT')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 6),
            SpeciesRow(s: s, value: sp, hum: u, onSpecies: (v) => set(() => sp = v)),
            _gap,
            if (x.type == 'c') ...[
              Row(children: [
                Expanded(child: NumField(c: len, label: s.t('len'))),
                _w8,
                Expanded(child: NumField(c: w, label: s.t('wid'))),
                _w8,
                Expanded(child: NumField(c: g, label: s.t('thk'))),
              ]),
              _gap,
              Row(children: [
                Expanded(child: NumField(c: n, label: s.t('pcs'), integer: true)),
                _w8,
                Expanded(child: NumField(c: p, label: s.t('pm3'), readOnly: !s.pro)),
              ]),
            ],
            if (x.type == 'b') ...[
              Row(children: [
                Expanded(child: NumField(c: len, label: s.t('len'))),
                _w8,
                Expanded(child: NumField(c: d, label: s.t(hasD2 ? 'd1' : 'dMid'))),
              ]),
              if (hasD2) ...[_gap, NumField(c: d2, label: s.t('d2'))],
              _gap,
              NumField(c: n, label: s.t('pcs'), integer: true),
            ],
            if (x.type == 'f')
              Row(children: [
                Expanded(child: NumField(c: st, label: s.t('steri'))),
                _w8,
                Expanded(child: NumField(c: k, label: s.t('coef'))),
              ]),
          ]),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: marker),
            onPressed: () => Navigator.pop(ctx, 'del'),
            child: Text(s.t('del')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'ok'), child: Text(s.t('save'))),
        ],
      ),
    ),
  );
  if (!c.mounted) return;
  if (res == 'del') {
    final undo = s.removeItem(l, x);
    toast(c, s.t('rowDel'), undo: undo, undoLabel: s.t('undo'));
    return;
  }
  if (res != 'ok') return;

  final y = Item.fromJson(x.toJson());
  y.sp = sp;
  y.u = pn(u.text) > 0 ? pn(u.text) : defaultMoisture(sp);
  switch (y.type) {
    case 'c':
      y.len = pn(len.text);
      y.w = pn(w.text);
      y.g = pn(g.text);
      y.n = max(1, pn(n.text).round());
      if (s.pro) y.p = pn(p.text);
    case 'b':
      y.len = pn(len.text);
      y.d = pn(d.text).floorToDouble();
      if (hasD2) y.d2 = pn(d2.text).floorToDouble();
      y.n = max(1, pn(n.text).round());
    default:
      y.st = pn(st.text);
      final kk = pn(k.text);
      y.k = y.fk != null ? clampFactor(y.fk!, kk) : kk;
  }
  y.recompute();
  if (!(y.v > 0)) {
    toast(c, s.t('errC'));
    return;
  }
  final i = l.items.indexOf(x);
  if (i < 0) return;
  l.items[i] = y;
  s.changed();
  toast(c, s.t('updated'));
}

Future<void> listDetails(BuildContext c, AppState s, WoodList l) {
  return showModalBottomSheet<void>(
    context: c,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final bySp = <String, double>{};
      for (final x in l.items) {
        bySp[x.sp] = (bySp[x.sp] ?? 0) + x.v;
      }
      final info = StringBuffer('${s.sec(l.sec)} · ${showDate(l.date)}\n${s.f3(l.vol)} m³ · ${s.t('wt')} ${s.fW(l.kg)}');
      if (l.sec == 'f') info.write(' · ${s.f2(l.steri)} ${s.t('stU')}');
      if (l.done) {
        info.write(' · ${s.money(l.value)}');
        if (l.price > 0 && !l.hasItemPrices) info.write(' (${s.f2(l.price)} ${s.pu(l.sec)})');
      } else {
        info.write(' · ${s.t('inwork')}');
      }
      Widget btn(String label, VoidCallback f, {bool locked = false, Color? color}) => Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 4)),
              onPressed: f,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                if (locked) const Lock(),
              ]),
            ),
          );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .85),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(info.toString()),
                if (s.pro && bySp.length > 1)
                  Hint(bySp.entries.map((e) => '${s.spN(e.key)}: ${s.f3(e.value)} m³').join(' · ')),
                const SizedBox(height: 8),
                ItemsTable(s: s, l: l),
                const SizedBox(height: 12),
                Row(children: [
                  btn(s.t('copySum'), () {
                    Clipboard.setData(ClipboardData(text: s.summary(l)));
                    toast(c, s.t('copied'));
                  }),
                  _w8,
                  btn('PDF', () => pdfGate(c, s, () => sharePdfList(c, s, l))),
                  _w8,
                  btn('CSV', () => s.pro ? shareCsv(s, l) : proGate(c, s, s.t('proCsv')), locked: !s.pro),
                ]),
                const SizedBox(height: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  icon: const Icon(Icons.chat),
                  label: const Text('WhatsApp', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  onPressed: () => shareWhatsApp(s, l),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  btn(s.t(l.done ? 'reopen' : 'cont'), () {
                    Navigator.pop(ctx);
                    final other = s.reopen(l);
                    if (other != null) {
                      toast(c, s.t('finishFirst', {'x': other}));
                    } else {
                      s.go(AppState.tabOf(l.sec));
                    }
                  }),
                  _w8,
                  btn(s.t('delList'), () {
                    Navigator.pop(ctx);
                    final undo = s.removeList(l);
                    toast(c, s.t('listDel'), undo: undo, undoLabel: s.t('undo'));
                  }, color: marker),
                ]),
              ]),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> settingsSheet(BuildContext c, AppState s) {
  return showModalBottomSheet<void>(
    context: c,
    showDragHandle: true,
    builder: (ctx) => ListenableBuilder(
      listenable: s,
      builder: (ctx, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.t('settings'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              _gap,
              Text(s.t('lang'), style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'ro', label: Text('Română')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {s.lang},
                onSelectionChanged: (v) => s.setLang(v.first),
              ),
              _gap,
              Text(s.t('currency'), style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'RON', label: Text('RON (lei)')),
                  ButtonSegment(value: 'EUR', label: Text('EUR (€)')),
                  ButtonSegment(value: 'USD', label: Text(r'USD ($)')),
                ],
                selected: {s.cur},
                onSelectionChanged: (v) => s.setCur(v.first),
              ),
              Hint(s.t('humHint')),
              const Divider(height: 28),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: Text(s.t('restore')),
                onPressed: () {
                  toast(c, s.t('restoring'));
                  billing.restore();
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.privacy_tip_outlined),
                label: Text(s.t('adPrivacy')),
                onPressed: Ads.privacyOptions,
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextButton(onPressed: () => openUrl(Config.privacyUrl), child: Text(s.t('privacy'), textAlign: TextAlign.center)),
                ),
                Expanded(
                  child: TextButton(onPressed: () => openUrl(Config.termsUrl), child: Text(s.t('terms'), textAlign: TextAlign.center)),
                ),
              ]),
              if (kDebugMode) ...[
                const SizedBox(height: 10),
                TextButton(onPressed: () => s.setPro(!s.pro), child: Text(s.t('debugPro'))),
              ],
            ]),
          ),
        ),
      ),
    ),
  );
}
