import 'package:flutter/material.dart';

import '../ads.dart';
import '../dialogs.dart';
import '../state.dart';
import '../ui.dart';
import 'firewood.dart';
import 'lists.dart';
import 'logs.dart';
import 'lumber.dart';
import 'pro.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final pages = [
      ListsScreen(s: s),
      LogsScreen(s: s),
      LumberScreen(s: s),
      FirewoodScreen(s: s),
      ProScreen(s: s),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: spruce,
        foregroundColor: Colors.white,
        toolbarHeight: 50,
        titleSpacing: 16,
        title: const Text.rich(TextSpan(children: [
          TextSpan(text: 'Cubaj', style: TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: 'Pro', style: TextStyle(fontWeight: FontWeight.w700, color: sawdust)),
        ])),
        actions: [
          // Butonul spre abonament: galben, vizibil pe bara verde.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Material(
              color: sawdust,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => s.go(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(s.pro ? Icons.verified : Icons.workspace_premium, size: 18, color: spruce),
                    const SizedBox(width: 5),
                    Text(s.pro ? 'PRO' : s.t('premium'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: spruce)),
                  ]),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: s.t('settings'),
            icon: const Icon(Icons.more_vert),
            onPressed: () => settingsSheet(context, s),
          ),
        ],
      ),
      body: IndexedStack(index: s.tab, children: pages),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (!s.pro && Ads.ready) const SafeArea(top: false, bottom: false, child: BannerBox()),
        NavigationBar(
          height: 62,
          selectedIndex: s.tab,
          onDestinationSelected: s.go,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.list_alt), label: s.t('tL')),
            NavigationDestination(icon: const Icon(Icons.radio_button_checked), label: s.t('tB')),
            NavigationDestination(icon: const Icon(Icons.view_stream), label: s.t('tC')),
            NavigationDestination(icon: const Icon(Icons.local_fire_department_outlined), label: s.t('tF')),
            NavigationDestination(icon: const Icon(Icons.workspace_premium_outlined), label: s.t('tP')),
          ],
        ),
      ]),
    );
  }
}
