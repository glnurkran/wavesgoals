import 'dart:math';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import 'emissions.dart';

/// Oturumu örnek bir gemi ve dünden geriye 45 günlük uydurma kayıtla doldurur.
/// Örnek oturum cihaza kaydedilmez.
void loadDemoSession({DateTime? now}) {
  final today = now ?? DateTime.now();
  final random = Random(7); // Her açılışta aynı örnek
  UserSession()
    ..clear()
    ..isDemo = true
    ..imoNumber = '9074729'
    ..shipName = tr('Örnek Gemi', 'Sample Ship')
    ..shipType = ShipType.bulkCarrier
    ..fuelType = FuelType.hfo
    ..capacity = 60000
    ..dailyFuelTons = 27
    ..dailyDistanceNm = 320
    ..records = [
      for (var day = 45; day >= 1; day--)
        DailyRecord(
          date: DateTime(today.year, today.month, today.day - day),
          fuel: FuelType.hfo,
          engine: LngEngine.ottoMedium,
          // Yakıt zamanla azalır; her dokuz günde bir gemi limandadır.
          fuelTons: day % 9 == 0
              ? 4
              : (24 + day * 0.17 + random.nextInt(30) / 10).roundToDouble(),
          distanceNm: day % 9 == 0 ? 0 : 310 + random.nextInt(5) * 5.0,
        ),
    ];
}
