import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'data.dart';
import 'i18n.dart';
import 'i18n_more.dart';
import 'models.dart';

/// Starea aplicației: liste, setări, Pro. Se salvează local pe telefon.
class AppState extends ChangeNotifier {
  List<WoodList> lists = [];
  Map<String, String> open = {}; // secțiune → id listă în lucru
  String lang = 'ro';
  String cur = 'RON';
  bool pro = false;
  int tab = 0; // 0 Liste, 1 Bușteni, 2 Cherestea, 3 Foc, 4 Pro
  String firstUse = todayIso(); // prima pornire
  int finishes = 0; // liste finalizate în total
  String lastAdDay = ''; // ziua ultimei reclame pe tot ecranul
  bool reviewAsked = false;

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString('state');
    if (raw == null) {
      _save(); // reține data primei porniri
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      lists = (j['lists'] as List? ?? [])
          .map((e) => WoodList.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      open = Map<String, String>.from(j['open'] as Map? ?? {});
      lang = j['lang'] as String? ?? 'ro';
      if (!languages.containsKey(lang)) lang = 'ro';
      cur = j['cur'] as String? ?? 'RON';
      if (!currencies.containsKey(cur)) cur = 'RON';
      pro = j['pro'] as bool? ?? false;
      firstUse = j['firstUse'] as String? ?? firstUse;
      finishes = (j['finishes'] as num?)?.toInt() ?? 0;
      lastAdDay = j['lastAdDay'] as String? ?? '';
      reviewAsked = j['reviewAsked'] as bool? ?? false;
    } catch (_) {
      // date corupte: pornim curat, fără să blocăm aplicația
    }
  }

  void _save() {
    _prefs?.setString(
      'state',
      jsonEncode({
        'lists': lists.map((l) => l.toJson()).toList(),
        'open': open,
        'lang': lang,
        'cur': cur,
        'pro': pro,
        'firstUse': firstUse,
        'finishes': finishes,
        'lastAdDay': lastAdDay,
        'reviewAsked': reviewAsked,
      }),
    );
  }

  void changed() {
    _save();
    notifyListeners();
  }

  // ---------- texte și formate ----------
  String t(String k, [Map<String, Object>? a]) {
    var v = i18n[lang]?[k] ?? i18nMore[lang]?[k] ?? i18n['en']![k] ?? i18n['ro']![k] ?? k;
    a?.forEach((x, y) => v = v.replaceAll('{$x}', '$y'));
    return v.replaceAll('{store}', Config.storeName);
  }

  List<String> tl(String k) => t(k).split('|');

  String get _loc => lang == 'en' ? 'en_US' : lang;
  String fN(num v) => NumberFormat('0.##', _loc).format(v);
  String f0(num v) => NumberFormat('#,##0', _loc).format(v);
  String f2(num v) => NumberFormat('#,##0.00', _loc).format(v);
  String f3(num v) => NumberFormat('#,##0.000', _loc).format(v);
  String fW(num kg) => kg >= 1000 ? '${f2(kg / 1000)} t' : '${f0(kg)} kg';
  String get cs => switch (cur) {
        'RON' => lang == 'ro' ? 'lei' : 'RON',
        'EUR' => '€',
        'PLN' => 'zł',
        _ => r'$',
      };
  String money(num v) => cur == 'USD' ? '\$${f2(v)}' : '${f2(v)} $cs';
  String sec(String s) => t({'b': 'secB', 'c': 'secC', 'f': 'secF'}[s] ?? 'secB');
  String spN(String sp) => lang == 'ro' ? sp : (speciesNames[lang]?[sp] ?? speciesEn[sp] ?? sp);
  /// Prețul e mereu pe m³ (inclusiv la lemn de foc).
  String pu(String s) => '$cs/m³';
  String monthLabel(String ym) {
    final p = ym.split('-');
    if (p.length != 2) return ym;
    final m = int.tryParse(p[1]) ?? 1;
    return '${tl('months')[(m - 1).clamp(0, 11)]} ${p[0]}';
  }

  /// Dimensiuni scurte pentru tabel.
  String dimShort(Item x) {
    switch (x.type) {
      case 'b':
        return '${fN(x.len ?? 0)} m · Ø${fN(x.d ?? 0)}${(x.d2 ?? 0) > 0 ? '/${fN(x.d2!)}' : ''}';
      case 'c':
        return '${x.unedged ? 'N ' : ''}${fN(x.len ?? 0)}×${fN(x.w ?? 0)}×${fN(x.g ?? 0)}';
      default:
        return '${fN(x.st ?? 0)} st × ${fN(x.k ?? 0)}';
    }
  }

  /// Dimensiuni complete, cu unități (rezumat, PDF, CSV).
  String dimLong(Item x) {
    switch (x.type) {
      case 'b':
        return 'L ${f2(x.len ?? 0)} m · Ø ${fN(x.d ?? 0)}${(x.d2 ?? 0) > 0 ? '/${fN(x.d2!)}' : ''} cm';
      case 'c':
        return '${x.unedged ? '${t('netiv')} ' : ''}${f2(x.len ?? 0)} m × ${f2(x.w ?? 0)} cm × ${fN(x.g ?? 0)} cm';
      default:
        return '${f2(x.st ?? 0)} ${t('stU')} × ${fN(x.k ?? 0)}';
    }
  }

  // ---------- liste ----------
  WoodList? openList(String s) {
    final id = open[s];
    if (id == null) return null;
    for (final l in lists) {
      if (l.id == id && !l.done) return l;
    }
    return null;
  }

  WoodList newList(String name, String s) {
    final l = WoodList(id: uid(), name: name, sec: s, items: [], date: todayIso());
    lists.insert(0, l);
    open[s] = l.id;
    changed();
    return l;
  }

  bool canAddRow(WoodList l) => pro || Config.freeRows == 0 || l.items.length < Config.freeRows;

  void addItem(WoodList l, Item it) {
    l.items.add(it);
    changed();
  }

  /// Șterge o poziție și întoarce o funcție de anulare.
  VoidCallback removeItem(WoodList l, Item it) {
    final i = l.items.indexOf(it);
    l.items.removeAt(i);
    changed();
    return () {
      l.items.insert(i.clamp(0, l.items.length).toInt(), it);
      changed();
    };
  }

  void finish(WoodList l, String name, double price) {
    if (name.trim().isNotEmpty) l.name = name.trim();
    l.price = price;
    l.done = true;
    l.date = todayIso();
    open.remove(l.sec);
    finishes++;
    changed();
  }

  /// Redeschide o listă. Întoarce numele listei care trebuie finalizată întâi, dacă există.
  String? reopen(WoodList l) {
    final o = openList(l.sec);
    if (o != null && o != l) {
      if (o.items.isEmpty) {
        lists.remove(o);
      } else {
        return o.name;
      }
    }
    l.done = false;
    open[l.sec] = l.id;
    changed();
    return null;
  }

  VoidCallback removeList(WoodList l) {
    final i = lists.indexOf(l);
    final wasOpen = open[l.sec] == l.id;
    lists.removeAt(i);
    if (wasOpen) open.remove(l.sec);
    changed();
    return () {
      lists.insert(i.clamp(0, lists.length).toInt(), l);
      if (wasOpen) open[l.sec] = l.id;
      changed();
    };
  }

  // ---------- setări ----------
  void setLang(String v) {
    lang = v;
    changed();
  }

  void setCur(String v) {
    cur = v;
    changed();
  }

  void setPro(bool v) {
    if (pro == v) return;
    pro = v;
    changed();
  }

  void go(int i) {
    tab = i;
    notifyListeners();
  }

  static int tabOf(String s) => {'b': 1, 'c': 2, 'f': 3}[s] ?? 0;

  // ---------- texte pentru export ----------
  String summary(WoodList l) {
    final b = StringBuffer('${l.name} (${sec(l.sec)}) – ${showDate(l.date)}\n');
    for (var i = 0; i < l.items.length; i++) {
      final x = l.items[i];
      b.write('${i + 1}. ${spN(x.sp)}: ${dimLong(x)}, ${x.n} ${t('pcsS')} = ${f3(x.v)} m³ · ${fN(x.u)}% · ${fW(x.kg)}');
      if (x.p > 0) b.write(' × ${f2(x.p)} $cs/m³ = ${money(x.v * x.p)}');
      b.write('\n');
    }
    b.write('TOTAL: ${f3(l.vol)} m³ · ${fW(l.kg)}');
    if (l.sec == 'f') b.write(' / ${f2(l.steri)} ${t('stU')}');
    if (l.value > 0) {
      if (l.price > 0 && !l.hasItemPrices) b.write(' · ${f2(l.price)} ${pu(l.sec)}');
      b.write(' · ${t('VAL')} ${money(l.value)}');
    }
    return b.toString();
  }

  String csv(WoodList l) {
    String q(Object o) => '"${'$o'.replaceAll('"', '""')}"';
    final h = t('csvH').split(';');
    h[5] = '${h[5]} $cur';
    h[6] = '${h[6]} $cur';
    final rows = <List<Object>>[h];
    for (var i = 0; i < l.items.length; i++) {
      final x = l.items[i];
      final p = l.priceOf(x);
      rows.add([
        i + 1, spN(x.sp), dimLong(x), x.n, x.v.toStringAsFixed(3),
        p > 0 ? p.toStringAsFixed(2) : '',
        p > 0 ? (x.v * p).toStringAsFixed(2) : '',
        fN(x.u), x.kg.round(),
      ]);
    }
    rows.add(['', 'TOTAL', '', l.pieces, l.vol.toStringAsFixed(3), '', l.value.toStringAsFixed(2), '', l.kg.round()]);
    return rows.map((r) => r.map(q).join(';')).join('\n');
  }
}
