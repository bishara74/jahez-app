import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/jahez_repository.dart';
import '../../data/services/jahez_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import 'cart_model.dart';

/// Enter or pick a promo code. The code is checked on the server, and checked again
/// whenever the bag, points or pickup/delivery choice changes.
class PromoField extends StatefulWidget {
  const PromoField({super.key, required this.cart});
  final CartModel cart;

  @override
  State<PromoField> createState() => _PromoFieldState();
}

class _PromoFieldState extends State<PromoField> {
  final _controller = TextEditingController();
  bool _open = false;
  bool _checking = false;
  String? _error;
  String? _basis;

  /// Counts checks, so a slow answer for an older bag is ignored.
  int _checks = 0;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.cart.promoCode ?? '';
    _basis = widget.cart.promoBasis;
    widget.cart.addListener(_onCart);
  }

  @override
  void dispose() {
    widget.cart.removeListener(_onCart);
    _controller.dispose();
    super.dispose();
  }

  void _onCart() {
    final basis = widget.cart.promoBasis;
    if (basis == _basis) return;
    _basis = basis;
    final code = widget.cart.promoCode;
    if (code != null && !widget.cart.isEmpty) _apply(code, quiet: true);
  }

  Future<void> _apply(String raw, {bool quiet = false}) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty) return;
    final cart = widget.cart;
    final repo = context.read<JahezRepository>();
    final basis = cart.promoBasis;
    final check = ++_checks;
    // The bag changed while this was in flight: a newer check has the right answer.
    bool stale() => !mounted || check != _checks || cart.isEmpty;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final quote = await repo.checkPromo(code, cart.subtotal, cart.redeemPoints, cart.fulfillment);
      if (stale()) return;
      if (basis != cart.promoBasis) return await _apply(code, quiet: quiet);
      cart.setPromo(code, quote);
      _controller.text = code;
      setState(() => _open = false);
    } catch (e) {
      if (stale()) return;
      // The code stopped applying (say the bag dropped under the minimum): take it off and say why.
      cart.setPromo(null, null);
      setState(() {
        _open = true;
        _error = e is ApiException ? e.message : AppLocalizations.of(context).errorLoad;
      });
      if (quiet) _controller.text = code;
    } finally {
      if (mounted && check == _checks) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cart = widget.cart;
    final quote = cart.promo;
    final offers = context.select<JahezRepository, List<String>>((r) => [for (final o in r.offers) o.code]);

    if (quote != null) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        decoration: BoxDecoration(
          color: Jz.saffron.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(Jz.radiusSm),
          border: Border.all(color: Jz.saffron.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_offer_outlined, color: Jz.ink, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quote.code, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    context.tr(quote.descriptionEn, quote.descriptionAr),
                    style: text.bodySmall?.copyWith(color: Jz.muted),
                  ),
                ],
              ),
            ),
            Text(
              '−${shekels(quote.discount)}',
              textDirection: TextDirection.ltr,
              style: text.titleSmall?.copyWith(color: Jz.pomegranate),
            ),
            IconButton(
              tooltip: l.promoRemove,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                cart.setPromo(null, null);
                _controller.clear();
                setState(() => _error = null);
              },
            ),
          ],
        ),
      );
    }

    if (!_open) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => setState(() => _open = true),
          icon: const Icon(Icons.local_offer_outlined, size: 18),
          label: Text(l.promoAdd),
          style: TextButton.styleFrom(padding: const EdgeInsetsDirectional.only(end: 12)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.promoTitle, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              // A node of its own: merged with the title, the field would hide Apply and the codes from screen readers.
              child: Semantics(
                container: true,
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _apply,
                  decoration: InputDecoration(
                    hintText: l.promoHint,
                    errorText: _error,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _checking ? null : () => _apply(_controller.text),
                child: _checking
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l.promoApply),
              ),
            ),
          ],
        ),
        if (offers.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final code in offers)
                ActionChip(
                  label: Text(code, style: const TextStyle(fontWeight: FontWeight.w600)),
                  avatar: const Icon(Icons.add, size: 16),
                  onPressed: _checking ? null : () => _apply(code),
                  backgroundColor: Jz.surface,
                  side: const BorderSide(color: Jz.line),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
