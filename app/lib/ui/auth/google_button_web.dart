import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as gsi;
import 'package:material_ui/material_ui.dart';

bool get googleButtonSupported => true;

/// Google's own "Continue with Google" button (on the web it must be Google's button).
/// When the person picks an account, Google gives us an ID token, which the server verifies.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.clientId, required this.onIdToken, required this.onError});

  final String clientId;
  final Future<void> Function(String idToken) onIdToken;
  final void Function(Object error) onError;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  static Future<void>? _init;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init ??= GoogleSignIn.instance.initialize(clientId: widget.clientId);
    _init!.then((_) {
      if (!mounted) return;
      _events = GoogleSignIn.instance.authenticationEvents.listen(_onEvent, onError: widget.onError);
      setState(() => _ready = true);
    }, onError: widget.onError);
  }

  Future<void> _onEvent(GoogleSignInAuthenticationEvent e) async {
    if (e is! GoogleSignInAuthenticationEventSignIn) return;
    final token = e.user.authentication.idToken;
    if (token == null) {
      widget.onError(StateError('No ID token from Google'));
      return;
    }
    await widget.onIdToken(token);
    // The app keeps its own session; forget Google's so the button offers the account picker next time.
    unawaited(GoogleSignIn.instance.signOut());
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox(height: 44);
    return LayoutBuilder(
      builder: (context, c) => SizedBox(
        height: 44,
        child: gsi.renderButton(
          configuration: gsi.GSIButtonConfiguration(
            text: gsi.GSIButtonText.continueWith,
            shape: gsi.GSIButtonShape.pill,
            size: gsi.GSIButtonSize.large,
            theme: gsi.GSIButtonTheme.outline,
            minimumWidth: c.maxWidth.clamp(200, 400).toDouble(),
            locale: Localizations.localeOf(context).languageCode,
          ),
        ),
      ),
    );
  }
}
