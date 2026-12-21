import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'config/app_config.dart';
import 'data/auth/auth_session.dart';
import 'data/repositories/jahez_repository.dart';
import 'data/services/api_service.dart';
import 'data/services/demo_service.dart';
import 'data/services/live_socket.dart';
import 'data/services/role_api.dart';
import 'l10n/app_localizations.dart';
import 'ui/cart/cart_model.dart';
import 'ui/core/app_settings.dart';
import 'ui/core/tokens.dart';
import 'ui/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the two typefaces before the first frame so text is measured once,
  // with the right font. Gives up after a few seconds if offline.
  try {
    await GoogleFonts.pendingFonts([
      Jz.display(16),
      Jz.display(16, weight: FontWeight.w700),
      GoogleFonts.ibmPlexSansArabic(),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w500),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w600),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w700),
    ]).timeout(const Duration(seconds: 4));
  } catch (_) {}
  final session = AuthSession(AppConfig.apiBaseUrl, offline: AppConfig.forceDemo);
  final api = ApiService(AppConfig.apiBaseUrl, auth: session);
  final live = LiveSocket(session, AppConfig.apiBaseUrl, enabled: !AppConfig.forceDemo);
  final repo = JahezRepository(api: api, demo: DemoService(), session: session);
  // Order history and points follow the customer's orders as they change.
  Timer? pending;
  live.events.where((e) => e.type == 'order').listen((e) {
    pending?.cancel();
    pending = Timer(const Duration(milliseconds: 300), () {
      repo.refreshOrders().catchError((_) {});
      repo.refreshInbox();
      if (e.data['status'] == 'DELIVERED' || e.data['status'] == 'CANCELLED') repo.refreshLoyalty().catchError((_) {});
    });
  });
  final app = MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppSettings()),
      ChangeNotifierProvider(create: (_) => CartModel(session: session)),
      ChangeNotifierProvider.value(value: session),
      Provider.value(value: RoleApi(api)),
      Provider.value(value: live),
      ChangeNotifierProvider.value(value: repo),
    ],
    child: const JahezApp(),
  );
  if (AppConfig.sentryDsn.isEmpty) {
    runApp(app);
  } else {
    await SentryFlutter.init((o) {
      o.dsn = AppConfig.sentryDsn;
      o.environment = AppConfig.forceDemo ? 'demo' : 'production';
      o.tracesSampleRate = 0.1;
      o.sendDefaultPii = false;
    }, appRunner: () => runApp(SentryWidget(child: app)));
  }
  await session.restore();
}

class JahezApp extends StatelessWidget {
  const JahezApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const AuthGate(),
    );
  }
}
