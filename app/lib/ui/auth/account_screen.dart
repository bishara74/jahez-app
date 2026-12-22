import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_models.dart';
import '../../data/auth/auth_session.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';

/// The signed-in person's account: name, sign-in method, password, language and signing out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const AccountScreen());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = context.watch<AuthSession>();
    final user = session.user;
    if (user == null) return const SizedBox.shrink();
    final theme = Theme.of(context);

    Future<void> leave(Future<void> Function() action) async {
      Navigator.of(context).popUntil((r) => r.isFirst);
      await action();
    }

    final method = session.offline
        ? l.offlineDemo
        : user.google
        ? l.signedInGoogle
        : user.demo
        ? null
        : l.signedInEmail;
    final role = switch (user.role) {
      UserRole.customer => l.roleCustomer,
      UserRole.staff => l.roleStaff,
      UserRole.manager => l.roleManager,
      UserRole.driver => l.roleDriver,
      UserRole.admin => l.roleAdmin,
    };

    return Scaffold(
      appBar: pageBar(context, content: 600, title: l.account),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      UserAvatar(user: user, size: 64),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.name, style: Jz.display(26)),
                            if (user.email != null)
                              Text(user.email!, style: theme.textTheme.bodyMedium?.copyWith(color: Jz.muted)),
                            const SizedBox(height: 6),
                            Wrap(spacing: 6, runSpacing: 6, children: [_Tag(role), if (method != null) _Tag(method)]),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (user.demo) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Jz.saffron.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(Jz.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.demoAccountNote, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => leave(() async {
                              session.openSignUp = true;
                              await session.signOut();
                            }),
                            child: Text(l.createOwnAccount),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _Section(
                    children: [
                      if (!user.demo && !session.offline)
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: Text(l.nameLabel),
                          subtitle: Text(user.name),
                          trailing: const Icon(Icons.edit_outlined, size: 20),
                          onTap: () => _editName(context, user),
                        ),
                      if (!user.demo && !session.offline)
                        ListTile(
                          leading: const Icon(Icons.lock_outline),
                          title: Text(user.hasPassword ? l.changePassword : l.setPassword),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _changePassword(context, user),
                        ),
                      ListTile(
                        leading: const Icon(Icons.translate),
                        title: Text(l.language),
                        trailing: Text(l.switchLanguage, style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: context.read<AppSettings>().toggleLanguage,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Section(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.logout),
                        title: Text(l.signOut),
                        onTap: () => leave(session.signOut),
                      ),
                      if (!session.offline)
                        ListTile(
                          leading: const Icon(Icons.devices_outlined, color: Jz.pomegranate),
                          title: Text(l.signOutEverywhere, style: const TextStyle(color: Jz.pomegranate)),
                          onTap: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text(l.signOutEverywhere),
                                content: Text(l.signOutEverywhereBody),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
                                  FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.signOut)),
                                ],
                              ),
                            );
                            if (ok == true && context.mounted) await leave(session.signOutEverywhere);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context, AppUser user) async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController(text: user.name);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.nameLabel),
        content: TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: Text(l.save)),
        ],
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    try {
      await context.read<AuthSession>().rename(name);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, l.nameSaved));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, '$e'));
    }
  }

  Future<void> _changePassword(BuildContext context, AppUser user) async {
    final l = AppLocalizations.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _PasswordDialog(hasPassword: user.hasPassword),
    );
    if (done == true && context.mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, l.passwordChanged));
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.hasPassword});
  final bool hasPassword;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_next.text.length < 8) {
      setState(() => _error = l.passwordHint);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthSession>().changePassword(widget.hasPassword ? _current.text : null, _next.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.hasPassword ? l.changePassword : l.setPassword),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.hasPassword) ...[
            TextField(
              controller: _current,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(labelText: l.currentPassword),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _next,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(labelText: l.newPassword, helperText: l.passwordHint, errorText: _error),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.save)),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Jz.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Jz.radiusMd),
      side: const BorderSide(color: Jz.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: ListTile.divideTiles(context: context, color: Jz.line, tiles: children).toList(),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Jz.ink.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(99)),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium),
  );
}

/// The person's initial on an olive disc ringed with saffron, used in headers.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.size = 44, this.onTap, this.tooltip});
  final AppUser user;
  final double size;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final disc = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Jz.ink,
        shape: BoxShape.circle,
        border: Border.all(color: Jz.saffron, width: size / 22),
      ),
      child: Text(
        user.initial,
        style: TextStyle(fontSize: size * 0.42, height: 1.2, color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
    if (onTap == null) return disc;
    return Tooltip(
      message: tooltip ?? '',
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: disc),
      ),
    );
  }
}
