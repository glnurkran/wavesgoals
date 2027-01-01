import 'package:flutter/material.dart';

import '../models/user_session.dart';
import '../widgets/ship_fields.dart';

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

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    UserSession().shipName = _nameController.text.trim();
    _shipFieldsKey.currentState!.save();
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE3F5FA),
      appBar: AppBar(
        title: const Text('Gemi Bilgileri'),
        backgroundColor: const Color(0xFF0D1B2A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: roundedInputDecoration(
                  'Gemi İsmi',
                  Icons.directions_boat_outlined,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Gemi ismi zorunludur'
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
                child: const Text('Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
