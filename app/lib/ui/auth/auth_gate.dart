import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../../data/repositories/jahez_repository.dart';
import '../core/jahez_mark.dart';
import '../driver/driver_screen.dart';
import '../manager/manager_shell.dart';
import '../shell.dart';
import '../staff/staff_screen.dart';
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
      AuthStatus.signedIn when session.user?.isManager == true => const _WhenLoaded(child: ManagerShell()),
      AuthStatus.signedIn when session.user?.isStaff == true => const _WhenLoaded(child: StaffScreen()),
      AuthStatus.signedIn when session.user?.isDriver == true => const _WhenLoaded(child: DriverScreen()),
      AuthStatus.signedIn => const Shell(),
    };
    return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: child);
  }
}

/// Staff and driver tools need the branches and menu first.
class _WhenLoaded extends StatelessWidget {
  const _WhenLoaded({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<JahezRepository>().state;
    return state == LoadState.ready ? child : const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
