import 'package:material_ui/material_ui.dart';

/// Google sign-in is offered on the web build; desktop builds sign in with email.
bool get googleButtonSupported => false;

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.clientId, required this.onIdToken, required this.onError});

  final String clientId;
  final Future<void> Function(String idToken) onIdToken;
  final void Function(Object error) onError;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
