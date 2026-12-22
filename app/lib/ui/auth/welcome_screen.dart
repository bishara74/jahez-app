import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_models.dart';
import '../../data/auth/auth_session.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/jahez_mark.dart';
import '../core/tatreez.dart';
import '../core/tokens.dart';
import 'google_button.dart';

enum _Mode { start, signIn, signUp, forgot }

/// The staff and driver apps are offered as one-tap demos once they ship.
const showRoleDemos = true;

/// First screen for anyone not signed in: a one-tap guest demo, Google, or email.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.startWith});

  /// Opens straight on the sign-up form (used by "Create my account" from a demo account).
  final bool? startWith;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late _Mode _mode = _initialMode();

  _Mode _initialMode() {
    final session = context.read<AuthSession>();
    final signUp = widget.startWith == true || session.openSignUp;
    session.openSignUp = false;
    return signUp ? _Mode.signUp : _Mode.start;
  }

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _notice;
  bool _busy = false;
  bool _slow = false;
  bool _showPassword = false;
  Timer? _slowTimer;

  @override
  void dispose() {
    _slowTimer?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _go(_Mode m) => setState(() {
    _mode = m;
    _error = null;
    _notice = null;
  });

  /// Runs an auth call with a spinner, and after a few seconds explains that the free server is waking up.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _slow = false;
      _error = null;
      _notice = null;
    });
    _slowTimer = Timer(const Duration(seconds: 4), () => mounted ? setState(() => _slow = true) : null);
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = e is TimeoutException ? AppLocalizations.of(context).errorLoad : '$e');
    } finally {
      _slowTimer?.cancel();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final session = context.read<AuthSession>();
    final l = AppLocalizations.of(context);
    switch (_mode) {
      case _Mode.signIn:
        await _run(() => session.login(_email.text, _password.text));
      case _Mode.signUp:
        await _run(() => session.register(_name.text, _email.text, _password.text));
      case _Mode.forgot:
        await _run(() async {
          await session.forgotPassword(_email.text);
          if (mounted) setState(() => _notice = l.resetSent);
        });
      case _Mode.start:
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final form = AnimatedSwitcher(
            duration: Jz.motion(context, 220),
            child: KeyedSubtree(key: ValueKey(_mode), child: _content(l)),
          );
          final back = _mode == _Mode.start || _busy ? null : () => _go(_Mode.start);
          if (!wide) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_mode == _Mode.start)
                    const _PhotoHeader()
                  else
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: _TopBar(onBack: back),
                      ),
                    ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 32), child: form),
                    ),
                  ),
                ],
              ),
            );
          }
          return Row(
            children: [
              const Expanded(flex: 5, child: _HeroPanel()),
              Expanded(
                flex: 4,
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _TopBar(onBack: back),
                            const SizedBox(height: 16),
                            form,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _content(AppLocalizations l) {
    final session = context.watch<AuthSession>();
    final theme = Theme.of(context);
    final status = [
      if (_error != null) _Note(text: _error!, error: true),
      if (_notice != null) _Note(text: _notice!),
      if (_busy && _slow) _Note(text: l.wakingServer),
    ];

    if (_mode == _Mode.start) {
      final google = session.config.googleClientId;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: _busy ? null : () => _run(() => session.demo()),
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : Text(l.continueGuest),
          ),
          const SizedBox(height: 8),
          Text(
            l.guestHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: Jz.muted),
          ),
          const SizedBox(height: 20),
          _OrDivider(label: l.orDivider),
          const SizedBox(height: 20),
          if (google != null && googleButtonSupported) ...[
            GoogleSignInButton(
              clientId: google,
              onIdToken: (token) => _run(() => session.google(token)),
              onError: (e) => setState(() => _error = '$e'),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton(onPressed: _busy ? null : () => _go(_Mode.signIn), child: Text(l.signIn)),
          const SizedBox(height: 10),
          TextButton(onPressed: _busy ? null : () => _go(_Mode.signUp), child: Text(l.createAccount)),
          ...status,
          if (showRoleDemos) ...[
            const SizedBox(height: 18),
            const Divider(color: Jz.line, height: 1),
            const SizedBox(height: 14),
            Text(
              l.tryOtherRoles,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(color: Jz.muted),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                _RoleChip(
                  icon: Icons.storefront_outlined,
                  label: l.tryStaff,
                  onTap: _busy ? null : () => _run(() => session.demo(role: UserRole.staff)),
                ),
                _RoleChip(
                  icon: Icons.insights_outlined,
                  label: l.tryManager,
                  onTap: _busy ? null : () => _run(() => session.demo(role: UserRole.manager)),
                ),
                _RoleChip(
                  icon: Icons.delivery_dining_outlined,
                  label: l.tryDriver,
                  onTap: _busy ? null : () => _run(() => session.demo(role: UserRole.driver)),
                ),
              ],
            ),
          ],
        ],
      );
    }

    final title = switch (_mode) {
      _Mode.signIn => l.signIn,
      _Mode.signUp => l.createAccount,
      _Mode.forgot => l.resetTitle,
      _Mode.start => '',
    };
    final action = switch (_mode) {
      _Mode.signIn => l.signIn,
      _Mode.signUp => l.createAccount,
      _Mode.forgot => l.sendLink,
      _Mode.start => '',
    };
    final google = session.config.googleClientId;

    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Jz.display(28)),
            const SizedBox(height: 6),
            if (_mode == _Mode.forgot)
              Text(l.resetBody, style: theme.textTheme.bodyMedium?.copyWith(color: Jz.muted))
            else if (_mode == _Mode.signUp)
              Text(l.welcomeBonus, style: theme.textTheme.bodyMedium?.copyWith(color: Jz.muted)),
            const SizedBox(height: 20),
            if (_mode != _Mode.forgot && google != null && googleButtonSupported) ...[
              GoogleSignInButton(
                clientId: google,
                onIdToken: (token) => _run(() => session.google(token)),
                onError: (e) => setState(() => _error = '$e'),
              ),
              const SizedBox(height: 18),
              _OrDivider(label: l.orDivider),
              const SizedBox(height: 18),
            ],
            if (_mode == _Mode.signUp) ...[
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
                decoration: _field(l.nameLabel, Icons.person_outline),
                validator: (v) => (v ?? '').trim().isEmpty ? l.nameMissing : null,
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: _mode == _Mode.forgot ? TextInputAction.done : TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: _field(l.emailLabel, Icons.alternate_email),
              validator: (v) =>
                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : l.emailInvalid,
              onFieldSubmitted: _mode == _Mode.forgot ? (_) => _submit() : null,
            ),
            if (_mode != _Mode.forgot) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: !_showPassword,
                textInputAction: TextInputAction.done,
                autofillHints: [_mode == _Mode.signUp ? AutofillHints.newPassword : AutofillHints.password],
                decoration: _field(l.passwordLabel, Icons.lock_outline).copyWith(
                  helperText: _mode == _Mode.signUp ? l.passwordHint : null,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _showPassword = !_showPassword),
                    tooltip: _showPassword ? l.hidePassword : l.showPassword,
                    icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  ),
                ),
                validator: (v) => _mode == _Mode.signUp && (v ?? '').length < 8
                    ? l.passwordHint
                    : (v ?? '').isEmpty
                    ? l.passwordMissing
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
            if (_mode == _Mode.signIn)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _busy ? null : () => _go(_Mode.forgot),
                  style: TextButton.styleFrom(foregroundColor: Jz.pomegranate),
                  child: Text(l.forgotPassword),
                ),
              )
            else
              const SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Text(action),
            ),
            ...status,
            const SizedBox(height: 12),
            if (_mode != _Mode.forgot)
              TextButton(
                onPressed: _busy ? null : () => _go(_mode == _Mode.signIn ? _Mode.signUp : _Mode.signIn),
                style: TextButton.styleFrom(foregroundColor: Jz.ink),
                child: Text(_mode == _Mode.signIn ? l.noAccount : l.haveAccount),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(String label, IconData icon) =>
      InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20));
}

class _TopBar extends StatelessWidget {
  const _TopBar({this.onBack});
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            onPressed: onBack,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const BackButtonIcon(),
          )
        else
          const SizedBox(height: 48),
        const Spacer(),
        TextButton(onPressed: context.read<AppSettings>().toggleLanguage, child: Text(l.switchLanguage)),
      ],
    );
  }
}

/// Phones: the food first, with the name and the promise on it.
class _PhotoHeader extends StatelessWidget {
  const _PhotoHeader();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Jz.ink)),
            Positioned.fill(child: Image.asset('assets/food/welcome-phone.webp', fit: BoxFit.cover)),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.25, 0.45, 0.78],
                    colors: [Color(0x9917301F), Color(0x1A17301F), Color(0x3317301F), Color(0xF217301F)],
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const JahezMark(size: 36),
                        const SizedBox(width: 10),
                        Text(l.appTitle, style: Jz.display(24, color: Colors.white)),
                        const Spacer(),
                        TextButton(
                          onPressed: context.read<AppSettings>().toggleLanguage,
                          style: TextButton.styleFrom(foregroundColor: Colors.white),
                          child: Text(l.switchLanguage),
                        ),
                      ],
                    ),
                    const SizedBox(height: 132),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.welcomeTitle, style: Jz.display(30, color: Colors.white)),
                          const SizedBox(height: 8),
                          Text(
                            l.welcomeBody,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const ColoredBox(
          color: Jz.ink,
          child: ClipRect(
            child: TatreezBand(height: 22, color: Jz.pomegranate, accent: Jz.saffron),
          ),
        ),
      ],
    );
  }
}

/// Desktop: an olive panel with the mark, the promise, and an embroidered band.
class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Jz.ink),
        Image.asset('assets/food/welcome-spread.webp', fit: BoxFit.cover, cacheWidth: 1400),
        // Ink wash: the photo shows through at the top, the words sit on near-solid ink.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.4, 0.72],
              colors: [Color(0x3317301F), Color(0x4D17301F), Color(0xF217301F)],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(56, 48, 56, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const JahezMark(size: 48),
                          const SizedBox(width: 14),
                          Text(l.appTitle, style: Jz.display(28, color: Colors.white)),
                        ],
                      ),
                      const Spacer(),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Text(l.welcomeTitle, style: Jz.display(48, color: Colors.white)),
                      ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Text(
                          l.welcomeBody,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: Colors.white.withValues(alpha: 0.78), height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
              const ClipRect(
                child: TatreezBand(height: 40, color: Jz.pomegranate, accent: Jz.saffron),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider(color: Jz.line)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Jz.muted)),
      ),
      const Expanded(child: Divider(color: Jz.line)),
    ],
  );
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 18, color: Jz.ink),
    label: Text(label),
    onPressed: onTap,
    backgroundColor: Jz.surface,
    side: const BorderSide(color: Jz.outline),
    shape: const StadiumBorder(),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: (error ? Jz.pomegranate : Jz.saffron).withValues(alpha: error ? 0.08 : 0.18),
        borderRadius: BorderRadius.circular(Jz.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(error ? Icons.error_outline : Icons.info_outline, size: 18, color: error ? Jz.pomegranate : Jz.ink),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    ),
  );
}
