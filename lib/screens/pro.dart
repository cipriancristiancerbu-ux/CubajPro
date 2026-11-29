import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data.dart';
import '../services.dart';
import '../state.dart';
import '../ui.dart';

/// Ecranul abonamentului Pro (Google Play / App Store).
class ProScreen extends StatelessWidget {
  const ProScreen({super.key, required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final fb = fallbackPrices[s.cur] ?? fallbackPrices['RON']!;
    final pm = billing.product(Config.subMonthly);
    final py = billing.product(Config.subYearly);
    final priceM = pm?.price ?? s.money(fb[0]);
    final priceY = py?.price ?? s.money(fb[1]);

    Widget plan(String title, String price, String per, List<String> items, {bool pro = false}) => Card(
          color: pro ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1D2A17) : const Color(0xFFFFFAEB)) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: pro ? sawdust : Theme.of(context).dividerColor, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text.rich(TextSpan(children: [
                TextSpan(text: price, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                TextSpan(text: per, style: const TextStyle(fontSize: 14)),
              ])),
              const SizedBox(height: 6),
              for (final i in items)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(pro ? Icons.check_circle : Icons.check, size: 16, color: pro ? spruce : null),
                    const SizedBox(width: 6),
                    Expanded(child: Text(i, style: const TextStyle(fontSize: 13.5))),
                  ]),
                ),
            ]),
          ),
        );

    Future<void> buy(String id) async {
      if (!billing.available || billing.product(id) == null) {
        toast(context, s.t('storeNo'));
        return;
      }
      await billing.buy(id);
    }

    return ListView(padding: const EdgeInsets.all(12), children: [
      plan(s.t('free'), s.money(0), '', s.tl('freeItems')),
      plan('Pro', priceM, s.t('perMonth'), s.tl('proItems'), pro: true),
      if (!s.pro && (billing.hasTrial(Config.subMonthly) || billing.hasTrial(Config.subYearly)))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(s.t('trial'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: spruce)),
        ),
      if (s.pro) ...[
        Card(
          child: ListTile(
            leading: const Icon(Icons.verified, color: spruce),
            title: Text(s.t('proActive')),
            subtitle: Text(s.t('manage')),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openUrl(Config.manageSubscriptionsUrl),
          ),
        ),
      ] else ...[
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: sawdust, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(50)),
          onPressed: () => buy(Config.subMonthly),
          child: Text('${s.t('subscribe')} · ${s.t('monthly')} $priceM', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: () => buy(Config.subYearly),
          child: Text('${s.t('subscribe')} · ${s.t('yearly')} $priceY', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
      const SizedBox(height: 8),
      TextButton(
        onPressed: () {
          toast(context, s.t('restoring'));
          billing.restore();
        },
        child: Text(s.t('restore')),
      ),
      // Cerințe Google Play și Apple: condițiile abonamentului și linkuri legale lângă butoanele de plată.
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(s.t('subTerms'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, height: 1.35)),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        TextButton(onPressed: () => openUrl(Config.termsUrl), child: Text(s.t('terms'))),
        const Text('·'),
        TextButton(onPressed: () => openUrl(Config.privacyUrl), child: Text(s.t('privacyShort'))),
      ]),
    ]);
  }
}

/// Deschide o pagină în browser (politică, termeni, gestionare abonament).
Future<void> openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}
