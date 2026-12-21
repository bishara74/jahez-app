import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../cart/cart_model.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';

/// Opens the ordering assistant: a bottom sheet on phones, a dialog on wide screens.
/// [prompt] sends a first message straight away (used by the example chips on the menu).
Future<void> showAssistant(BuildContext context, {String? prompt}) {
  final wide = MediaQuery.sizeOf(context).width >= 900;
  final sheet = AssistantPanel(initialPrompt: prompt);
  if (wide) {
    return showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Jz.limestone,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Jz.radiusLg)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720), child: sheet),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Jz.limestone,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Jz.radiusLg))),
    clipBehavior: Clip.antiAlias,
    builder: (context) => FractionallySizedBox(heightFactor: 0.9, child: sheet),
  );
}

class AssistantPanel extends StatefulWidget {
  const AssistantPanel({super.key, this.initialPrompt});
  final String? initialPrompt;

  @override
  State<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<AssistantPanel> {
  final _messages = <ChatMessage>[];
  final _added = <int>{};
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPrompt;
    if (p != null) WidgetsBinding.instance.addPostFrameCallback((_) => _send(p));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _busy) return;
    final repo = context.read<JahezRepository>();
    final locale = context.isArabic ? 'ar' : 'en';
    final l = AppLocalizations.of(context);
    setState(() {
      _messages.add(ChatMessage('user', t));
      _busy = true;
      _input.clear();
    });
    _toBottom();
    try {
      final reply = await repo.askAssistant(_messages, locale);
      if (!mounted) return;
      setState(() => _messages.add(ChatMessage('assistant', reply.text, items: reply.items, source: reply.source)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _messages.add(ChatMessage('assistant', l.assistantError)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _toBottom();
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: Jz.motion(context, 300),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _addToBag(int index) {
    final repo = context.read<JahezRepository>();
    final cart = context.read<CartModel>();
    for (final line in _messages[index].items) {
      cart.add(repo.item(line.menuItemId), line.quantity);
    }
    setState(() => _added.add(index));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final text = Theme.of(context).textTheme;
    final examples = [l.askPrompt1, l.askPrompt2, l.askPrompt3, l.askPrompt4];

    return Material(
      color: Jz.limestone,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 4),
            child: Row(
              children: [
                const _StitchDots(animate: false),
                const SizedBox(width: 10),
                Expanded(child: Text(l.askJahez, style: Jz.display(24))),
                if (_messages.isNotEmpty)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _messages.clear();
                            _added.clear();
                          }),
                    child: Text(l.newChat),
                  ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      Text(l.assistantEmpty, style: text.bodyLarge?.copyWith(color: Jz.muted, height: 1.5)),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final e in examples)
                            ActionChip(
                              label: Text(e),
                              onPressed: () => _send(e),
                              backgroundColor: Jz.surface,
                              side: const BorderSide(color: Jz.line),
                            ),
                        ],
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: _messages.length + (_busy ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) return const _Typing();
                      final m = _messages[i];
                      return m.fromUser
                          ? _UserBubble(text: m.text)
                          : _AssistantBubble(
                              message: m,
                              added: _added.contains(i),
                              onAdd: m.items.isEmpty ? null : () => _addToBag(i),
                            );
                    },
                  ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 6 + MediaQuery.viewInsetsOf(context).bottom),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    enabled: !_busy,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    maxLength: 300,
                    decoration: InputDecoration(
                      hintText: l.askHint,
                      counterText: '',
                      filled: true,
                      fillColor: Jz.surface,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Jz.radiusMd),
                        borderSide: const BorderSide(color: Jz.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Jz.radiusMd),
                        borderSide: const BorderSide(color: Jz.line),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: l.send,
                  onPressed: _busy ? null : () => _send(_input.text),
                  style: IconButton.styleFrom(backgroundColor: Jz.ink, minimumSize: const Size(52, 52)),
                  // Mirrors itself in right-to-left layouts.
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              repo.ai.enabled ? l.aiBy(_shortModel(repo.ai.model ?? '')) : l.aiOffline,
              style: text.labelSmall?.copyWith(color: Jz.muted),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

String _shortModel(String id) => id.contains('/') ? id.split('/').last : id;

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Container(
      margin: const EdgeInsetsDirectional.only(start: 48, top: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Jz.ink,
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(18),
          topEnd: Radius.circular(18),
          bottomStart: Radius.circular(18),
          bottomEnd: Radius.circular(4),
        ),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white)),
    ),
  );
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({required this.message, required this.added, required this.onAdd});
  final ChatMessage message;
  final bool added;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.read<JahezRepository>();
    final text = Theme.of(context).textTheme;
    final lines = [for (final i in message.items) (repo.item(i.menuItemId), i.quantity)];
    final total = lines.fold<double>(0, (s, e) => s + e.$1.price * e.$2);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsetsDirectional.only(end: 32, top: 6, bottom: 6),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Jz.surface,
          borderRadius: BorderRadiusDirectional.only(
            topStart: Radius.circular(18),
            topEnd: Radius.circular(18),
            bottomStart: Radius.circular(4),
            bottomEnd: Radius.circular(18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.text, style: text.bodyLarge?.copyWith(height: 1.45)),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (final (item, qty) in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      EmojiTile(
                        emoji: item.emoji,
                        photoId: item.id,
                        color: Jz.brandColor(repo.brand(item.brandId).color),
                        size: 40,
                        radius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '$qty × ${context.tr(item.nameEn, item.nameAr)}',
                          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(shekels(item.price * qty), style: text.bodyMedium?.copyWith(color: Jz.muted)),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: Jz.motion(context, 250),
                layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
                child: SizedBox(
                  key: ValueKey(added),
                  width: double.infinity,
                  child: added
                      ? OutlinedButton.icon(
                          key: const ValueKey('added'),
                          onPressed: null,
                          icon: const Icon(Icons.check_rounded),
                          label: Text(l.addedToBag),
                        )
                      : FilledButton(
                          key: const ValueKey('add'),
                          onPressed: onAdd,
                          child: Text(l.addToBagTotal(shekels(total))),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(color: Jz.surface, borderRadius: BorderRadius.circular(18)),
      child: const _StitchDots(animate: true),
    ),
  );
}

/// Three saffron cross-stitches; while waiting they are "sewn" one after another.
class _StitchDots extends StatefulWidget {
  const _StitchDots({required this.animate});
  final bool animate;

  @override
  State<_StitchDots> createState() => _StitchDotsState();
}

class _StitchDotsState extends State<_StitchDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.animate && Jz.motion(context, 1) != Duration.zero && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Opacity(
              opacity: widget.animate ? 0.3 + 0.7 * math.max(0, math.sin((_c.value - i / 3) * math.pi * 2)) : 1,
              child: const CustomPaint(size: Size(10, 10), painter: _CrossPainter()),
            ),
          ),
      ],
    ),
  );
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Jz.saffron
      ..strokeWidth = size.width * 0.28
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), p);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
