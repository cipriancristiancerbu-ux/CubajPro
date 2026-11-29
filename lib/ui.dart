import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'models.dart';
import 'state.dart';

const spruce = Color(0xFF123A2C);
const sawdust = Color(0xFFF2C14E);
const marker = Color(0xFFE4572E);

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: spruce,
    brightness: b,
    primary: dark ? const Color(0xFF7FD1A8) : spruce,
    secondary: sawdust,
    error: marker,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: dark ? const Color(0xFF0C1712) : const Color(0xFFF4F6F3),
    visualDensity: VisualDensity.compact,
    inputDecorationTheme: const InputDecorationTheme(
      isDense: true,
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      labelStyle: TextStyle(fontSize: 13),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    cardTheme: CardThemeData(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: dark ? const Color(0xFF24392E) : const Color(0xFFDBE3DD)),
      ),
    ),
  );
}

void toast(BuildContext c, String m, {VoidCallback? undo, String? undoLabel}) {
  final sm = ScaffoldMessenger.of(c);
  sm.hideCurrentSnackBar();
  sm.showSnackBar(SnackBar(
    content: Text(m),
    duration: Duration(milliseconds: undo == null ? 1600 : 5000),
    action: undo == null ? null : SnackBarAction(label: undoLabel ?? 'Undo', onPressed: undo),
  ));
}

/// Banda verde cu rezultatul mare.
class ResultBand extends StatelessWidget {
  const ResultBand({super.key, required this.big, required this.sub, required this.strong});
  final String big, sub, strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: spruce,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text.rich(TextSpan(children: [
                TextSpan(text: big, style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w700, color: sawdust, height: 1)),
                const TextSpan(text: ' m³', style: TextStyle(fontSize: 18, color: Colors.white)),
              ])),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(sub, textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFFCFE0D6))),
                Text(strong, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Câmp numeric compact.
class NumField extends StatelessWidget {
  const NumField({
    super.key,
    required this.c,
    required this.label,
    this.hint,
    this.focus,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmit,
    this.integer = false,
  });

  final TextEditingController c;
  final String label;
  final String? hint;
  final FocusNode? focus;
  final bool readOnly, integer;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: c,
      focusNode: focus,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(integer ? r'[0-9]' : r'[0-9.,]'))],
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: readOnly ? Theme.of(context).disabledColor : null),
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}

/// Selector specie + umiditate.
class SpeciesRow extends StatelessWidget {
  const SpeciesRow({super.key, required this.s, required this.value, required this.hum, required this.onSpecies, this.onHum});
  final AppState s;
  final String value;
  final TextEditingController hum;
  final ValueChanged<String> onSpecies;
  final ValueChanged<String>? onHum;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: value,
          isDense: true,
          decoration: InputDecoration(labelText: s.t('sp')),
          style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface),
          items: [for (final sp in species) DropdownMenuItem(value: sp, child: Text(s.spN(sp)))],
          onChanged: (v) {
            if (v == null) return;
            hum.text = s.fN(defaultMoisture(v));
            onSpecies(v);
          },
        ),
      ),
      const SizedBox(width: 8),
      SizedBox(width: 92, child: NumField(c: hum, label: s.t('hum'), onChanged: onHum)),
    ]);
  }
}

/// Rând de butoane rapide (lungimi, grosimi).
class QuickChips extends StatelessWidget {
  const QuickChips({super.key, required this.s, required this.values, required this.unit, required this.onPick, this.small = false});
  final AppState s;
  final List<double> values;
  final String unit;
  final ValueChanged<String> onPick;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 5, runSpacing: 5, children: [
      for (final v in values)
        ActionChip(
          label: Text('${s.fN(v)} $unit', style: TextStyle(fontSize: small ? 12 : 13)),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.symmetric(horizontal: small ? 0 : 2),
          onPressed: () => onPick(s.fN(v)),
        ),
    ]);
  }
}

/// Bara listei curente: nume, rânduri, m³, greutate, valoare.
class CurBar extends StatelessWidget {
  const CurBar({super.key, required this.s, required this.sec, required this.onNew});
  final AppState s;
  final String sec;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final l = s.openList(sec);
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).hintColor);
    if (l == null) {
      return Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('noOpen'), style: muted),
            Text(s.sec(sec), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
        ),
        FilledButton.tonal(onPressed: onNew, child: Text(s.t('newList'))),
      ]);
    }
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.t('wip'), style: muted),
          Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ]),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${s.t('rows', {'n': l.items.length})} · ${s.f3(l.vol)} m³ · ${s.fW(l.kg)}',
              style: muted, textAlign: TextAlign.right),
          Text(s.money(l.value), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: marker)),
        ]),
      ),
    ]);
  }
}

/// Tabelul compact al pozițiilor. Rândurile se pot atinge pentru modificare.
class ItemsTable extends StatelessWidget {
  const ItemsTable({super.key, required this.s, required this.l, this.onTap, this.onDelete});
  final AppState s;
  final WoodList l;
  final ValueChanged<Item>? onTap;
  final ValueChanged<Item>? onDelete;

  @override
  Widget build(BuildContext context) {
    if (l.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(child: Text(s.t('noRows'), style: TextStyle(color: Theme.of(context).hintColor))),
      );
    }
    final pv = l.sec == 'c' || l.hasItemPrices;
    final hs = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Theme.of(context).hintColor);
    final ds = TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurface);
    DataColumn col(String t, {bool right = false}) =>
        DataColumn(numeric: right, label: Text(t, style: hs, softWrap: true, maxLines: 2));
    final items = l.items.reversed.toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: false,
          headingRowHeight: 34,
          dataRowMinHeight: 30,
          dataRowMaxHeight: 40,
          horizontalMargin: 4,
          columnSpacing: 9,
          dataTextStyle: ds,
          columns: [
            col(s.t('nr'), right: true),
            col(s.t('sp')),
            col(l.sec == 'c' ? '${s.t('dims')}\n(m×cm×cm)' : s.t('dims')),
            col(s.t('pcsH'), right: true),
            col('m³', right: true),
            col('Kg', right: true),
            if (pv) col('${s.t('price')}\n${s.cs}/m³', right: true),
            if (pv) col('${s.t('value')}\n(${s.cs})', right: true),
            if (onDelete != null) const DataColumn(label: SizedBox()),
          ],
          rows: [
            for (final x in items)
              DataRow(
                onSelectChanged: onTap == null ? null : (_) => onTap!(x),
                cells: [
                  DataCell(Text('${l.items.indexOf(x) + 1}')),
                  DataCell(Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.spN(x.sp)),
                      Text('${s.fN(x.u)}%', style: TextStyle(fontSize: 9.5, color: Theme.of(context).hintColor)),
                    ],
                  )),
                  DataCell(Text(s.dimShort(x))),
                  DataCell(Text('${x.n}')),
                  DataCell(Text(s.f3(x.v))),
                  DataCell(Text(s.f0(x.kg))),
                  if (pv) DataCell(Text(l.priceOf(x) > 0 ? s.f2(l.priceOf(x)) : '–')),
                  if (pv) DataCell(Text(l.priceOf(x) > 0 ? s.f2(x.v * l.priceOf(x)) : '–')),
                  if (onDelete != null)
                    DataCell(IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      color: marker,
                      tooltip: s.t('del'),
                      icon: const Icon(Icons.close),
                      onPressed: () => onDelete!(x),
                    )),
                ],
              ),
          ],
        ),
      ),
      if (onTap != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(s.t('tapEdit'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
        ),
    ]);
  }
}

class Hint extends StatelessWidget {
  const Hint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
      );
}

class Lock extends StatelessWidget {
  const Lock({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(left: 4),
        child: Icon(Icons.lock, size: 13),
      );
}
