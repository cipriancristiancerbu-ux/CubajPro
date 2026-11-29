import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads.dart';
import 'billing.dart';
import 'config.dart';
import 'screens/home.dart';
import 'services.dart';
import 'state.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final s = AppState();
  await s.load();
  billing = Billing(s);
  runApp(CubajApp(s: s));
  // Abonamentul și reclamele pornesc după ce aplicația e deja pe ecran.
  billing.init();
  Ads.init().then((_) => s.changed());
}

class CubajApp extends StatelessWidget {
  const CubajApp({super.key, required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => MaterialApp(
        title: Config.appName,
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        locale: Locale(s.lang),
        home: HomeScreen(s: s),
      ),
    );
  }
}
