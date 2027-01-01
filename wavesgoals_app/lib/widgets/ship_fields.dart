import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import 'number_controller.dart';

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
  ShipType? _shipType = UserSession().shipType;
  FuelType? _fuelType = UserSession().fuelType;
  LngEngine _lngEngine = UserSession().lngEngine;
  final _capacityController = NumberController(UserSession().capacity);

  /// Oturumdakinden farklı, henüz kaydedilmemiş bir değer var mı?
  bool get isDirty {
    final session = UserSession();
    final capacity = _capacityController.number;
    return _shipType != session.shipType ||
        _fuelType != session.fuelType ||
        _lngEngine != session.lngEngine ||
        capacity != session.capacity ||
        (capacity == null && _capacityController.text.trim().isNotEmpty);
  }

  /// Bugüne kadarki en büyük gemiler yaklaşık 565.000 DWT ve 250.000 GT'dir.
  String? _validateCapacity(String text, String unit) {
    final value = parsePositiveNumber(text);
    if (value == null) {
      return context.tr(
        'Örneğin 60.000 gibi bir sayı giriniz',
        'Enter a number such as 60,000',
      );
    }
    final limit = unit == 'GT' ? 300000.0 : 600000.0;
    if (value < 100 || value > limit) {
      return context.tr(
        '100 ile ${formatNumber(limit)} $unit arasında olmalı',
        'Must be between 100 and ${formatNumber(limit)} $unit',
      );
    }
    return null;
  }

  void save() {
    final type = _shipType!;
    UserSession()
      ..shipType = type
      ..fuelType = _fuelType
      ..lngEngine = _lngEngine
      ..capacity = type.hasCii ? _capacityController.number : null;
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
            context.tr('Gemi Türü', 'Ship Type'),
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
          validator: (value) => value == null
              ? context.tr('Lütfen gemi türünü seçiniz', 'Select a ship type')
              : null,
        ),
        const SizedBox(height: 15),
        if (unit != null) ...[
          TextFormField(
            controller: _capacityController,
            textInputAction: TextInputAction.next,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: roundedInputDecoration(
              unit == 'GT'
                  ? context.tr('Gros Tonaj (GT)', 'Gross Tonnage (GT)')
                  : context.tr(
                      'Taşıma Kapasitesi (DWT)',
                      'Deadweight Capacity (DWT)',
                    ),
              Icons.scale_outlined,
            ),
            validator: (value) => _validateCapacity(value ?? '', unit),
          ),
          const SizedBox(height: 15),
        ],
        DropdownButtonFormField<FuelType>(
          isExpanded: true,
          initialValue: _fuelType,
          decoration: roundedInputDecoration(
            context.tr('Yakıt Türü', 'Fuel Type'),
            Icons.local_gas_station_outlined,
          ),
          items: [
            for (final fuel in FuelType.values)
              DropdownMenuItem(value: fuel, child: Text(fuel.name)),
          ],
          onChanged: (value) => setState(() => _fuelType = value),
          validator: (value) => value == null
              ? context.tr('Lütfen yakıt türünü seçiniz', 'Select a fuel type')
              : null,
        ),
        if (_fuelType == FuelType.lng) ...[
          const SizedBox(height: 15),
          DropdownButtonFormField<LngEngine>(
            isExpanded: true,
            initialValue: _lngEngine,
            decoration:
                roundedInputDecoration(
                  context.tr('LNG Motor Türü', 'LNG Engine Type'),
                  Icons.settings_outlined,
                ).copyWith(
                  helperText: context.tr(
                    'Metan kaçağı EU ETS maliyetini etkiler. Bilmiyorsanız değiştirmeyin.',
                    'Methane slip affects the EU ETS cost. Leave as is if unsure.',
                  ),
                  helperMaxLines: 3,
                ),
            items: [
              for (final engine in LngEngine.values)
                DropdownMenuItem(value: engine, child: Text(engine.label)),
            ],
            onChanged: (value) => setState(() => _lngEngine = value!),
          ),
        ],
      ],
    );
  }
}
