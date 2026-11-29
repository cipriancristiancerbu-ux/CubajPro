import 'package:flutter/material.dart';

import '../dialogs.dart';
import '../export.dart';
import '../models.dart';
import '../state.dart';
import '../ui.dart';

class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key, required this.s});
  final AppState s;

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  String month = 'all';
  String sec = 'all';

  AppState get s => widget.s;

  List<WoodList> get filtered => s.lists
      .where((l) => (month == 'all' || monthKey(l.date) == month) && (sec == 'all' || l.sec == sec))
      .toList();

  @override
  Widget build(BuildContext context) {
    final months = s.lists.map((l) => monthKey(l.date)).toSet().toList()..sort((a, b) => b.compareTo(a));
    if (month != 'all' && !months.contains(month)) month = 'all';
    final L = filtered;
    final done = L.where((l) => l.done).toList();
    final vol = done.fold(0.0, (a, l) => a + l.vol);
    final kg = done.fold(0.0, (a, l) => a + l.kg);
    final val = done.fold(0.0, (a, l) => a + l.value);
    final secLabel = sec == 'all' ? s.t('all') : (sec == 'f' ? s.t('tF') : s.sec(sec));
    final monthLabel = month == 'all' ? s.t('allM') : s.monthLabel(month);

    return Column(children: [
      ResultBand(big: s.f3(vol), sub: s.t('fltN', {'n': done.length, 'w': s.fW(kg)}), strong: s.money(val)),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: sawdust, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(46)),
            onPressed: () => newListDialog(context, s),
            child: Text(s.t('newList'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: month,
                isDense: true,
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface),
                items: [
                  DropdownMenuItem(value: 'all', child: Text(s.t('allM'))),
                  for (final m in months) DropdownMenuItem(value: m, child: Text(s.monthLabel(m))),
                ],
                onChanged: (v) => setState(() => month = v ?? 'all'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: L.isEmpty
                  ? null
                  : () => pdfGate(context, s, () => shareReport(context, s, L, s.t('filt', {'m': monthLabel, 's': secLabel}))),
              child: Text(s.t('reportBtn')),
            ),
          ]),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              for (final e in {'all': s.t('all'), 'b': s.t('tB'), 'c': s.t('tC'), 'f': s.t('tF')}.entries)
                ButtonSegment(value: e.key, label: Text(e.value, style: const TextStyle(fontSize: 12))),
            ],
            selected: {sec},
            onSelectionChanged: (v) => setState(() => sec = v.first),
          ),
          const SizedBox(height: 10),
          if (s.lists.isEmpty)
            _empty(s.t('noLists'))
          else if (L.isEmpty)
            _empty(s.t('noFlt'))
          else ...[
            _table(context, L),
            Hint(s.t('lHint')),
          ],
        ]),
      ),
    ]);
  }

  Widget _empty(String t) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(t, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
      );

  Widget _table(BuildContext context, List<WoodList> L) {
    final line = Theme.of(context).colorScheme.onSurface;
    const hs = TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12);
    Widget cell(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 12), child: Center(child: w));
    Color secColor(String k) => k == 'b' ? const Color(0xFF8A5A12) : (k == 'c' ? spruce : marker);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Table(
      border: TableBorder.all(color: line, width: 1),
      columnWidths: const {
        0: FixedColumnWidth(30),
        1: FlexColumnWidth(2.6),
        2: FlexColumnWidth(1.5),
        3: FlexColumnWidth(1.7),
        4: FlexColumnWidth(1.6),
        5: FlexColumnWidth(1.4),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: const BoxDecoration(color: spruce),
          children: [
            for (final h in [s.t('nr'), s.t('lthName'), s.t('lthVol'), s.t('value'), s.t('lthDate'), s.t('section')])
              cell(Text(h, style: hs, textAlign: TextAlign.center)),
          ],
        ),
        for (var i = 0; i < L.length; i++)
          TableRow(
            children: [
              _tap(L[i], cell(Text('${i + 1}', style: const TextStyle(fontSize: 13)))),
              _tap(
                L[i],
                cell(Column(children: [
                  Text(L[i].name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  if (!L[i].done) Text(s.t('inwork'), style: const TextStyle(fontSize: 10.5, color: marker, fontWeight: FontWeight.w600)),
                ])),
              ),
              _tap(L[i], cell(Text('${s.f2(L[i].vol)} m³', style: const TextStyle(fontSize: 11)))),
              _tap(L[i], cell(Text(L[i].done ? s.money(L[i].value) : '–', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)))),
              _tap(L[i], cell(Text(showDate(L[i].date), style: const TextStyle(fontSize: 11)))),
              _tap(
                L[i],
                cell(Text(L[i].sec == 'f' ? s.t('tF') : s.sec(L[i].sec),
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
                        color: isDark && L[i].sec != 'f' ? sawdust : secColor(L[i].sec)))),
              ),
            ],
          ),
      ],
    );
  }

  Widget _tap(WoodList l, Widget child) => TableRowInkWell(onTap: () => listDetails(context, s, l), child: child);
}
