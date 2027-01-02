import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../widgets/ship_fields.dart';
import '../widgets/content_width.dart';
import '../widgets/confirm_dialog.dart';

/// Kayıt olmadan giriş yapanların da skor alabilmesi için gemi bilgileri.
class ShipDetailsScreen extends StatefulWidget {
  const ShipDetailsScreen({super.key});

  @override
  State<ShipDetailsScreen> createState() => _ShipDetailsScreenState();
}

class _ShipDetailsScreenState extends State<ShipDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shipFieldsKey = GlobalKey<ShipFieldsState>();
  final _nameController = TextEditingController(text: UserSession().shipName);

  /// İlk gönderimden sonra hatalar yazdıkça güncellenir.
  bool _submitted = false;

  Future<void> _leave() async {
    final dirty =
        _nameController.text.trim() != (UserSession().shipName ?? '') ||
        _shipFieldsKey.currentState!.isDirty;
    if (dirty && !await confirmDiscardChanges(context)) return;
    if (mounted) Navigator.pop(context);
  }

  void _save() {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    UserSession().shipName = _nameController.text.trim();
    _shipFieldsKey.currentState!.save();
    AccountStore.save();
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr('Gemi bilgileri kaydedildi.', 'Ship details saved.'),
          ),
        ),
      );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFE3F5FA),
        appBar: AppBar(
          title: Text(context.tr('Gemi Bilgileri', 'Ship Details')),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ContentWidth(
            child: Form(
              key: _formKey,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: roundedInputDecoration(
                      context.tr('Gemi İsmi', 'Ship Name'),
                      Icons.directions_boat_outlined,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? context.tr(
                            'Gemi ismi zorunludur',
                            'Ship name is required',
                          )
                        : null,
                  ),
                  const SizedBox(height: 15),
                  ShipFields(key: _shipFieldsKey),
                  const SizedBox(height: 30),
                  FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF023E8A),
                      minimumSize: const Size(double.infinity, 55),
                    ),
                    child: Text(context.tr('Kaydet', 'Save')),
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
