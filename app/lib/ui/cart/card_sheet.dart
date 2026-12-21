import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../l10n/app_localizations.dart';
import '../core/tokens.dart';

/// Card brand from the first digits, as printed on the card.
String cardBrand(String digits) {
  if (digits.startsWith('4')) return 'visa';
  if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(digits)) return 'mastercard';
  if (RegExp(r'^3[47]').hasMatch(digits)) return 'amex';
  return 'card';
}

/// The Luhn checksum every real card number passes.
bool luhnValid(String digits) {
  if (digits.length < 12 || digits.length > 19) return false;
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    var d = digits.codeUnitAt(digits.length - 1 - i) - 48;
    if (i.isOdd) {
      d *= 2;
      if (d > 9) d -= 9;
    }
    sum += d;
  }
  return sum % 10 == 0;
}

/// Opens the card form and returns the saved card, or null if dismissed.
Future<SavedCard?> showCardSheet(BuildContext context) => showModalBottomSheet<SavedCard>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Jz.limestone,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) => const _CardSheet(),
);

class _CardSheet extends StatefulWidget {
  const _CardSheet();

  @override
  State<_CardSheet> createState() => _CardSheetState();
}

class _CardSheetState extends State<_CardSheet> {
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _form = GlobalKey<FormState>();

  String get _digits => _number.text.replaceAll(' ', '');

  @override
  void initState() {
    super.initState();
    _number.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    super.dispose();
  }

  void _fillTest() {
    _number.text = '4242 4242 4242 4242';
    final next = DateTime.now().add(const Duration(days: 400));
    _expiry.text = '${next.month.toString().padLeft(2, '0')}/${(next.year % 100).toString().padLeft(2, '0')}';
    _cvc.text = '123';
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final digits = _digits;
    final brand = cardBrand(digits);
    final last4 = digits.substring(digits.length - 4);
    // Stands in for the token a real card form (Lahza, Stripe Elements) returns. The number stays here.
    Navigator.of(context).pop(SavedCard(brand: brand, last4: last4, token: 'tok_${brand}_$last4'));
  }

  String? _checkExpiry(String? v) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v ?? '');
    if (m == null) return AppLocalizations.of(context).cardInvalidExpiry;
    final month = int.parse(m[1]!);
    final year = 2000 + int.parse(m[2]!);
    if (month < 1 || month > 12) return AppLocalizations.of(context).cardInvalidExpiry;
    final endOfMonth = DateTime(year, month + 1);
    return endOfMonth.isAfter(DateTime.now()) ? null : AppLocalizations.of(context).cardInvalidExpiry;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final brand = cardBrand(_digits);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.addCard, style: Jz.display(26)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Jz.saffron.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(Jz.radiusSm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.science_outlined, size: 18, color: Jz.ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.cardTestNote, style: text.bodySmall?.copyWith(height: 1.4)),
                        TextButton(
                          onPressed: _fillTest,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 36),
                            foregroundColor: Jz.pomegranate,
                          ),
                          child: Text(l.cardUseTest),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _number,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.creditCardNumber],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, _GroupFormatter()],
              decoration: InputDecoration(
                labelText: l.cardNumber,
                prefixIcon: const Icon(Icons.credit_card),
                suffixIcon: brand == 'card'
                    ? null
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: Center(widthFactor: 1, child: _BrandMark(brand: brand)),
                      ),
              ),
              validator: (_) => luhnValid(_digits) ? null : l.cardInvalidNumber,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _expiry,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.creditCardExpirationDate],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, _ExpiryFormatter()],
                    decoration: InputDecoration(labelText: l.cardExpiry),
                    validator: _checkExpiry,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cvc,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    autofillHints: const [AutofillHints.creditCardSecurityCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    decoration: InputDecoration(labelText: l.cardCvc),
                    validator: (v) => (v ?? '').length >= 3 ? null : l.cardInvalidCvc,
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.lock_outline, size: 16, color: Jz.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l.cardKeptLocally, style: text.bodySmall?.copyWith(color: Jz.muted)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _save, child: Text(l.cardSave)),
          ],
        ),
      ),
    );
  }
}

/// A small wordmark-style badge for the card brand (plain text, not the networks' logos).
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.brand});
  final String brand;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Jz.ink, borderRadius: BorderRadius.circular(6)),
    child: Text(
      brandLabel(brand).toUpperCase(),
      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8),
    ),
  );
}

/// 4242424242424242 -> 4242 4242 4242 4242 (max 19 digits).
class _GroupFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    final capped = digits.length > 19 ? digits.substring(0, 19) : digits;
    final out = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i > 0 && i % 4 == 0) out.write(' ');
      out.write(capped[i]);
    }
    final s = out.toString();
    return TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}

/// 1227 -> 12/27.
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('/', '');
    final capped = digits.length > 4 ? digits.substring(0, 4) : digits;
    final s = capped.length > 2 ? '${capped.substring(0, 2)}/${capped.substring(2)}' : capped;
    return TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}
