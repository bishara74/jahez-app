import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../../l10n/app_localizations.dart';
import '../core/jahez_mark.dart';
import '../core/tokens.dart';

/// Opened by the link in a password reset email (…/?reset=TOKEN).
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});
  final String token;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_password.text.length < 8) {
      setState(() => _error = l.passwordHint);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthSession>().resetPassword(widget.token, _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: AlignmentDirectional.centerStart, child: JahezMark(size: 48)),
                  const SizedBox(height: 20),
                  Text(l.newPasswordTitle, style: Jz.display(30)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    autofocus: true,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => _save(),
                    decoration: InputDecoration(
                      labelText: l.newPassword,
                      helperText: l.passwordHint,
                      errorText: _error,
                      errorMaxLines: 3,
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Jz.radiusSm)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(l.savePassword),
                  ),
                  TextButton(
                    onPressed: _busy ? null : context.read<AuthSession>().dismissReset,
                    style: TextButton.styleFrom(foregroundColor: Jz.ink),
                    child: Text(l.cancel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
