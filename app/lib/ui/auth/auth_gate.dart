import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../core/jahez_mark.dart';
import '../shell.dart';
import 'reset_password_screen.dart';
import 'welcome_screen.dart';

/// Shows the welcome screen, a password reset, or the app, depending on the session.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthSession>();
    final Widget child = switch (session.status) {
      _ when session.resetToken != null => ResetPasswordScreen(token: session.resetToken!),
      AuthStatus.starting => const Scaffold(body: Center(child: JahezMark(size: 64))),
      AuthStatus.signedOut => const WelcomeScreen(),
      AuthStatus.signedIn => const Shell(),
    };
    return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: child);
  }
}
