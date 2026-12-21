import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../data/services/jahez_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/tokens.dart';

/// Five stars and an optional note, shown once an order has been handed over.
class RateOrderCard extends StatefulWidget {
  const RateOrderCard({super.key, required this.order});
  final Order order;

  @override
  State<RateOrderCard> createState() => _RateOrderCardState();
}

class _RateOrderCardState extends State<RateOrderCard> {
  final _note = TextEditingController();
  int _stars = 0;
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      final note = _note.text.trim();
      await context.read<JahezRepository>().rate(widget.order, _stars, note.isEmpty ? null : note);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e is ApiException ? e.message : AppLocalizations.of(context).errorLoad)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final rated = widget.order.rating;

    return AnimatedSize(
      duration: Jz.motion(context, 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: Jz.surface,
          borderRadius: BorderRadius.circular(Jz.radiusMd),
          border: Border.all(color: Jz.line),
        ),
        child: rated != null
            ? Row(
                children: [
                  Stars(value: rated.toDouble(), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(l.ratedThanks, style: text.bodyMedium?.copyWith(color: Jz.muted)),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.rateTitle, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: l.rateStars(i),
                          visualDensity: VisualDensity.compact,
                          onPressed: _sending ? null : () => setState(() => _stars = i),
                          icon: Icon(
                            i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: i <= _stars ? Jz.saffron : Jz.line,
                            size: 34,
                          ),
                        ),
                    ],
                  ),
                  if (_stars > 0) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _note,
                      maxLength: 300,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: l.rateNoteHint,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(Jz.radiusSm)),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton(
                        onPressed: _sending ? null : _send,
                        child: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(l.rateSend),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Read-only stars, with half stars.
class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.size = 14});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          value >= i
              ? Icons.star_rounded
              : value >= i - 0.5
              ? Icons.star_half_rounded
              : Icons.star_outline_rounded,
          size: size,
          color: Jz.saffron,
        ),
    ],
  );
}
