import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../l10n/app_language.dart';
import '../theme.dart';

/// PDF'i hazırlayıp paylaşma penceresini açar. Hazırlarken bekleme gösterir,
/// olmazsa kullanıcıya söyler.
class PdfButton extends StatefulWidget {
  final String label;
  final String filename;

  /// null ise düğme kapalıdır.
  final Future<Uint8List> Function()? buildPdf;

  const PdfButton({
    super.key,
    required this.label,
    required this.filename,
    required this.buildPdf,
  });

  @override
  State<PdfButton> createState() => _PdfButtonState();
}

class _PdfButtonState extends State<PdfButton> {
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    String? message;
    try {
      final bytes = await widget.buildPdf!();
      await Printing.sharePdf(bytes: bytes, filename: widget.filename);
      // Telefonda paylaşma penceresi açılır; kullanıcı vazgeçmiş olabileceği
      // için başarı mesajı yazılmaz. Tarayıcıda dosya doğrudan iner.
      if (kIsWeb) message = tr('PDF indirildi.', 'PDF downloaded.');
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      message = tr(
        'PDF oluşturulamadı. Lütfen yeniden deneyin.',
        'The PDF could not be created. Please try again.',
      );
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: widget.buildPdf == null || _busy ? null : _share,
      icon: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf),
      label: Text(
        _busy
            ? context.tr('PDF hazırlanıyor…', 'Preparing PDF…')
            : widget.label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 55),
      ),
    );
  }
}
