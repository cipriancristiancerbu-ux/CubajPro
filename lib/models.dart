import 'dart:math';

import 'data.dart';

double _d(Object? v) => v == null ? 0 : (v as num).toDouble();
double? _dn(Object? v) => v == null ? null : (v as num).toDouble();

/// O poziție dintr-o listă (buștean, cherestea sau lemn de foc).
class Item {
  Item({
    required this.id,
    required this.type,
    required this.sp,
    required this.u,
    required this.n,
    required this.v,
    this.len,
    this.d,
    this.d2,
    this.w,
    this.g,
    this.st,
    this.k,
    this.fk,
    this.unedged = false,
    this.p = 0,
  });

  final String id;
  final String type; // 'b', 'c', 'f'
  String sp;
  double u; // umiditate %
  int n; // bucăți
  double v; // m³ (masă)
  double? len; // lungime m
  double? d; // diametru cm (mijloc sau capăt 1)
  double? d2; // diametru capăt 2 (Smalian)
  double? w; // lățime cm
  double? g; // grosime cm
  double? st; // steri
  double? k; // coeficient ster
  int? fk; // index sortiment lemn de foc
  bool unedged;
  double p; // preț pe poziție (Pro, cherestea)

  double get kg => v * density(sp, u);

  /// Recalculează volumul după modificarea dimensiunilor.
  void recompute() {
    switch (type) {
      case 'b':
        final l = len ?? 0, a = d ?? 0;
        if (d2 != null && d2! > 0) {
          v = l * (area(a) + area(d2!)) / 2 * n;
        } else {
          v = area(a) * l * n;
        }
      case 'c':
        v = (len ?? 0) * (w ?? 0) / 100 * (g ?? 0) / 100 * n;
      default:
        v = (st ?? 0) * (k ?? 0);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id, 't': type, 'sp': sp, 'u': u, 'n': n, 'v': v,
        'L': len, 'd': d, 'd2': d2, 'w': w, 'g': g, 'st': st, 'k': k,
        'fk': fk, 'nt': unedged, 'p': p,
      };

  factory Item.fromJson(Map<String, dynamic> j) {
    final sp = j['sp'] as String? ?? 'Molid';
    return Item(
      id: j['id'] as String? ?? uid(),
      type: j['t'] as String? ?? 'c',
      sp: sp,
      u: _dn(j['u']) ?? defaultMoisture(sp),
      n: (j['n'] as num?)?.toInt() ?? 1,
      v: _d(j['v']),
      len: _dn(j['L']),
      d: _dn(j['d']),
      d2: _dn(j['d2']),
      w: _dn(j['w']),
      g: _dn(j['g']),
      st: _dn(j['st']),
      k: _dn(j['k']),
      fk: (j['fk'] as num?)?.toInt(),
      unedged: j['nt'] as bool? ?? false,
      p: _d(j['p']),
    );
  }
}

/// O listă de cubaj.
class WoodList {
  WoodList({
    required this.id,
    required this.name,
    required this.sec,
    required this.items,
    this.done = false,
    this.price = 0,
    required this.date,
  });

  final String id;
  String name;
  final String sec; // 'b', 'c', 'f'
  final List<Item> items;
  bool done;
  double price; // preț general pe m³
  String date; // yyyy-MM-dd

  double get vol => items.fold(0.0, (s, x) => s + x.v);
  double get kg => items.fold(0.0, (s, x) => s + x.kg);
  double get steri => items.fold(0.0, (s, x) => s + (x.st ?? 0));
  int get pieces => items.fold(0, (s, x) => s + x.n);
  bool get hasItemPrices => items.any((x) => x.p > 0);

  /// Valoarea = m³ × preț (la toate secțiunile, inclusiv lemn de foc).
  double valueWith(double p) => items.fold(0.0, (s, x) => s + x.v * (x.p > 0 ? x.p : p));
  double get value => valueWith(price);

  /// Prețul aplicat unei poziții (propriu sau general).
  double priceOf(Item x) => x.p > 0 ? x.p : price;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'sec': sec, 'done': done, 'price': price,
        'date': date, 'items': items.map((e) => e.toJson()).toList(),
      };

  factory WoodList.fromJson(Map<String, dynamic> j) => WoodList(
        id: j['id'] as String? ?? uid(),
        name: j['name'] as String? ?? '',
        sec: j['sec'] as String? ?? 'b',
        done: j['done'] as bool? ?? false,
        price: _d(j['price']),
        date: j['date'] as String? ?? todayIso(),
        items: (j['items'] as List? ?? [])
            .map((e) => Item.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

double area(double dCm) => pi * pow(dCm / 100, 2) / 4;

final _rnd = Random();
String uid() => DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    _rnd.nextInt(1 << 20).toRadixString(36);

String todayIso() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// yyyy-MM-dd → dd.MM.yyyy
String showDate(String iso) {
  final p = iso.split('-');
  return p.length == 3 ? '${p[2]}.${p[1]}.${p[0]}' : iso;
}

/// yyyy-MM-dd → yyyy-MM
String monthKey(String iso) => iso.length >= 7 ? iso.substring(0, 7) : iso;

/// Citește un număr scris cu virgulă sau punct.
double pn(String s) =>
    double.tryParse(s.trim().replaceAll(' ', '').replaceAll(',', '.')) ?? 0;
