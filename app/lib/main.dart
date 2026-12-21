import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'data/repositories/sumac_repository.dart';
import 'data/services/api_service.dart';
import 'data/services/demo_service.dart';
import 'l10n/app_localizations.dart';
import 'ui/cart/cart_model.dart';
import 'ui/core/app_settings.dart';
import 'ui/core/tokens.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the two typefaces before the first frame so text is measured once,
  // with the right font. Gives up after a few seconds if offline.
  try {
    await GoogleFonts.pendingFonts([
      Sumac.display(16),
      Sumac.display(16, weight: FontWeight.w700),
      GoogleFonts.ibmPlexSansArabic(),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w500),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w600),
      GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.w700),
    ]).timeout(const Duration(seconds: 4));
  } catch (_) {}
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettings()),
        ChangeNotifierProvider(create: (_) => CartModel()),
        ChangeNotifierProvider(
          create: (_) => SumacRepository(api: ApiService(AppConfig.apiBaseUrl), demo: DemoService())..load(),
        ),
      ],
      child: const SumacApp(),
    ),
  );
}

class SumacApp extends StatelessWidget {
  const SumacApp({super.key});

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
      home: const Shell(),
    );
  }
}
