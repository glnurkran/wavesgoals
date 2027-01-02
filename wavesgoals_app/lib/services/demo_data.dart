import 'dart:math';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import 'emissions.dart';

/// Oturumu örnek bir gemi ve dünden geriye 75 günlük uydurma kayıtla doldurur.
/// Yıl başında kayıtlar ikiye bölünse de bir yılda belgeye yetecek gün kalır.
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
    ..records = [
      for (var day = 75; day >= 1; day--)
        DailyRecord(
          date: DateTime(today.year, today.month, today.day - day),
          fuel: FuelType.hfo,
          engine: LngEngine.ottoMedium,
          // Yakıt zamanla azalır; her dokuz günde bir gemi limandadır.
          fuelTons: day % 9 == 0
              ? 4
              : (22.5 + day * 0.07 + random.nextInt(30) / 10).roundToDouble(),
          distanceNm: day % 9 == 0 ? 0 : 310 + random.nextInt(5) * 5.0,
        ),
    ];
}
