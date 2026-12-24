# 🌊 WavesGoals

Sürdürülebilir denizcilik için karar destek uygulaması: gemi yakıt tüketiminden emisyon,
EU ETS karbon vergisi tasarrufu ve **Marine Impact Score (MIS)** hesaplayan, sonucu liman
teşvikleri, P&I sigorta analizi ve PDF sertifika ile ilişkilendiren bir Flutter prototipi.

[GDG BANÜ AppJam] için geliştirilmiştir.

## Depo yapısı

| Klasör | İçerik |
|---|---|
| [`flutter_application_1/`](flutter_application_1/) | Flutter uygulaması (kaynak kod, varlıklar, testler) |
| [`.github/workflows/`](.github/workflows/) | Her push ve PR'da `flutter analyze` + `flutter test` çalıştıran CI |

## Hızlı başlangıç

```bash
git clone https://github.com/glnurkran/wavesgoals.git
cd wavesgoals/flutter_application_1
flutter pub get
flutter run
```

Özellikler, mevcut durum, mimari, Google Maps anahtarı kurulumu ve yol haritası için
[uygulama README'sine](flutter_application_1/README.md) bakın.
