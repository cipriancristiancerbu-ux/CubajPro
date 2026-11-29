import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'state.dart';
import 'ui.dart' show toast;

const _green = PdfColor.fromInt(0xFF123A2C);
const _yellow = PdfColor.fromInt(0xFFF2C14E);
const _zebra = PdfColor.fromInt(0xFFF6F8F6);

pw.ThemeData? _theme;

Future<pw.ThemeData> _pdfTheme() async {
  return _theme ??= pw.ThemeData.withFont(
    base: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf')),
    bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf')),
  );
}

String _safe(String n) {
  final r = n.replaceAll(RegExp(r'[\\/:*?"<>|]+'), ' ').trim();
  return r.isEmpty ? 'CubajPro' : r;
}

String _now() {
  final d = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

pw.Widget _header(String title, String sub) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          color: _green,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: pw.Text('CubajPro', style: const pw.TextStyle(color: _yellow, fontWeight: pw.FontWeight.bold, fontSize: 10)),
        ),
        pw.SizedBox(height: 10),
        pw.Text(title, style: const pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text(sub, style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700)),
        pw.SizedBox(height: 10),
      ],
    );

pw.Widget _footer(AppState s, pw.Context ctx) => pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(s.t('gen', {'d': _now()}), style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
        pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
      ],
    );

pw.Widget _table(List<String> head, List<List<String>> rows, Set<int> right) => pw.TableHelper.fromTextArray(
      headers: head,
      data: rows,
      border: pw.TableBorder.all(color: PdfColors.grey400, width: .3),
      headerStyle: const pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 8),
      headerDecoration: const pw.BoxDecoration(color: _green),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellHeight: 15,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      oddRowDecoration: const pw.BoxDecoration(color: _zebra),
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: {for (final i in right) i: pw.Alignment.centerRight},
      headerAlignments: {for (final i in right) i: pw.Alignment.centerRight},
    );

pw.Widget _line(String a, String b, {bool bold = false}) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.SizedBox(
        width: 220,
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(a, style: pw.TextStyle(fontSize: bold ? 11 : 9.5, fontWeight: bold ? pw.FontWeight.bold : null)),
          pw.Text(b, style: pw.TextStyle(fontSize: bold ? 11 : 9.5, fontWeight: bold ? pw.FontWeight.bold : null)),
        ]),
      ),
    );

/// PDF pentru o listă.
Future<void> sharePdfList(BuildContext c, AppState s, WoodList l) async {
  toast(c, s.t('pdfGen'));
  final pv = l.sec != 'f';
  final head = [s.t('nr'), s.t('sp'), s.t('detail'), s.t('pcsH'), 'm³', s.t('hum'), 'Kg',
    if (pv) '${s.t('price')} ${s.cs}/m³',
    if (pv) '${s.t('value')} ${s.cs}'];
  List<String> row(int i) {
    final x = l.items[i];
    final p = l.priceOf(x);
    return [
      '${i + 1}', s.spN(x.sp), s.dimLong(x), '${x.n}', s.f3(x.v), s.fN(x.u), s.f0(x.kg),
      if (pv) p > 0 ? s.f2(p) : '–',
      if (pv) p > 0 ? s.f2(x.v * p) : '–',
    ];
  }

  final rows = <List<String>>[
    for (var i = 0; i < l.items.length; i++) row(i),
    ['', 'TOTAL', '', '${l.pieces}', s.f3(l.vol), '', s.f0(l.kg), if (pv) '', if (pv) s.f2(l.value)],
  ];
  final doc = pw.Document(theme: await _pdfTheme());
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
    footer: (ctx) => _footer(s, ctx),
    build: (ctx) => [
      _header(l.name, '${s.sec(l.sec)} · ${showDate(l.date)}${l.done ? '' : ' · ${s.t('inwork')}'}'),
      _table(head, rows, {0, 3, 4, 5, 6, 7, 8}),
      pw.SizedBox(height: 14),
      _line('${s.t('total')} m³', '${s.f3(l.vol)} m³'),
      if (l.sec == 'f') _line(s.t('steri'), s.f2(l.steri)),
      _line(s.t('wt'), s.fW(l.kg)),
      if (l.price > 0 && !l.hasItemPrices) _line(s.t('price'), '${s.f2(l.price)} ${s.pu(l.sec)}'),
      if (l.value > 0) _line(s.t('value'), s.money(l.value), bold: true),
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: '${_safe(l.name)}.pdf');
}

/// PDF raport pentru listele filtrate.
Future<void> shareReport(BuildContext c, AppState s, List<WoodList> lists, String filterLabel) async {
  toast(c, s.t('pdfGen'));
  final done = lists.where((l) => l.done).toList();
  final rows = <List<String>>[
    for (var i = 0; i < lists.length; i++)
      [
        '${i + 1}',
        lists[i].name + (lists[i].done ? '' : ' (${s.t('inwork')})'),
        s.sec(lists[i].sec),
        showDate(lists[i].date),
        s.f2(lists[i].vol),
        s.f0(lists[i].kg),
        lists[i].done ? s.f2(lists[i].value) : '–',
      ],
    ['', 'TOTAL', '', '',
      s.f2(lists.fold(0.0, (a, l) => a + l.vol)),
      s.f0(lists.fold(0.0, (a, l) => a + l.kg)),
      s.f2(done.fold(0.0, (a, l) => a + l.value))],
  ];
  final doc = pw.Document(theme: await _pdfTheme());
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
    footer: (ctx) => _footer(s, ctx),
    build: (ctx) => [
      _header(s.t('report'), filterLabel),
      _table([s.t('nr'), s.t('lthName'), s.t('section'), s.t('lthDate'), 'm³', 'Kg', '${s.t('value')} ${s.cs}'],
          rows, {0, 4, 5, 6}),
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: '${_safe('${s.t('report')} $filterLabel')}.pdf');
}

/// Trimite rezumatul listei pe WhatsApp (sau prin meniul de partajare, dacă WhatsApp lipsește).
Future<void> shareWhatsApp(AppState s, WoodList l) async {
  final text = '${s.summary(l)}\n\n${s.t('sentWith')}';
  var ok = false;
  try {
    ok = await launchUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {}
  if (!ok) await SharePlus.instance.share(ShareParams(text: text, subject: l.name));
}

/// CSV (se deschide în Excel) trimis prin meniul de partajare.
Future<void> shareCsv(AppState s, WoodList l) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/${_safe(l.name)}.csv');
  await f.writeAsString('﻿${s.csv(l)}');
  await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'text/csv')], subject: l.name));
}
