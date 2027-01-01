import 'package:flutter/material.dart';

import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import '../utils/validators.dart';

/// Formlarda ortak kullanılan yuvarlak köşeli alan görünümü.
InputDecoration roundedInputDecoration(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFF023E8A)),
    filled: true,
    fillColor: Colors.white.withOpacity(0.9),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: Colors.transparent),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: Color(0xFF023E8A), width: 2),
    ),
  );
}

/// Skor hesabı için gereken gemi türü, kapasite ve yakıt alanları.
/// Oturumdaki değerlerle açılır; form doğrulanınca [ShipFieldsState.save]
/// ile oturuma yazılır.
class ShipFields extends StatefulWidget {
  const ShipFields({super.key});

  @override
  State<ShipFields> createState() => ShipFieldsState();
}

class ShipFieldsState extends State<ShipFields> {
  ShipType? _shipType = ShipType.byLabel(UserSession().shipType);
  FuelType? _fuelType = FuelType.byName(UserSession().fuelType);
  late final _capacityController = TextEditingController(
    text: switch (UserSession().capacity) {
      null => '',
      final capacity => formatInput(capacity),
    },
  );

  void save() {
    final type = _shipType!;
    UserSession()
      ..shipType = type.label
      ..fuelType = _fuelType!.name
      ..capacity = type.hasCii
          ? parsePositiveNumber(_capacityController.text)
          : null;
  }

  @override
  void dispose() {
    _capacityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = _shipType?.capacityUnit;
    return Column(
      children: [
        DropdownButtonFormField<ShipType>(
          isExpanded: true,
          initialValue: _shipType,
          decoration: roundedInputDecoration(
            'Gemi Türü',
            Icons.category_outlined,
          ),
          items: [
            for (final type in ShipType.values)
              DropdownMenuItem(value: type, child: Text(type.label)),
          ],
          onChanged: (value) => setState(() {
            // DWT ve GT farklı ölçülerdir; eski sayı yeni birimde yanlış olur.
            if (value?.capacityUnit != _shipType?.capacityUnit) {
              _capacityController.clear();
            }
            _shipType = value;
          }),
          validator: (value) =>
              value == null ? 'Lütfen gemi türünü seçiniz' : null,
        ),
        const SizedBox(height: 15),
        if (unit != null) ...[
          TextFormField(
            controller: _capacityController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: roundedInputDecoration(
              unit == 'GT' ? 'Gros Tonaj (GT)' : 'Taşıma Kapasitesi (DWT)',
              Icons.scale_outlined,
            ),
            validator: (value) => parsePositiveNumber(value ?? '') == null
                ? 'Örneğin 60.000 gibi bir sayı giriniz'
                : null,
          ),
          const SizedBox(height: 15),
        ],
        DropdownButtonFormField<FuelType>(
          isExpanded: true,
          initialValue: _fuelType,
          decoration: roundedInputDecoration(
            'Yakıt Türü',
            Icons.local_gas_station_outlined,
          ),
          items: [
            for (final fuel in FuelType.values)
              DropdownMenuItem(value: fuel, child: Text(fuel.name)),
          ],
          onChanged: (value) => setState(() => _fuelType = value),
          validator: (value) =>
              value == null ? 'Lütfen yakıt türünü seçiniz' : null,
        ),
      ],
    );
  }
}
