import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import 'number_controller.dart';

/// Karbon fiyatını sorar; vazgeçilirse null döner.
Future<double?> showCarbonPriceDialog(BuildContext context) =>
    showDialog<double>(
      context: context,
      builder: (_) => const _CarbonPriceDialog(),
    );

class _CarbonPriceDialog extends StatefulWidget {
  const _CarbonPriceDialog();

  @override
  State<_CarbonPriceDialog> createState() => _CarbonPriceDialogState();
}

class _CarbonPriceDialogState extends State<_CarbonPriceDialog> {
  final _controller = NumberController(UserSession().carbonPrice);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final price = _controller.number;
    if (price == null || price > 1000) {
      setState(
        () => _error = context.tr(
          '0 ile ${formatNumber(1000)} arasında bir fiyat girin',
          'Enter a price between 0 and ${formatNumber(1000)}',
        ),
      );
      return;
    }
    Navigator.pop(context, price);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(context.tr('Karbon Fiyatı', 'Carbon Price')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: context.tr('€ / ton CO₂', '€ / t CO₂'),
          errorText: _error,
          errorMaxLines: 2,
          helperText: context.tr(
            'EU ETS izinlerinin piyasa fiyatı her gün değişir. Başlangıç değeri ${formatNumber(defaultCarbonPrice)} €.',
            'The market price of EU ETS allowances changes daily. The default is €${formatNumber(defaultCarbonPrice)}.',
          ),
          helperMaxLines: 4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Vazgeç', 'Cancel')),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(context.tr('Kaydet', 'Save')),
        ),
      ],
    );
  }
}
