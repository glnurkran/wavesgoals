# 🌊 WavesGoals: Sürdürülebilir Denizcilik için Karar Destek Uygulaması

<p align="center">
  <img src="assets/images/marine_logo.jpeg" alt="WavesGoals logosu" width="140" />
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.38-02569B?logo=flutter" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.10-0175C2?logo=dart" />
  <img alt="Durum" src="https://img.shields.io/badge/durum-prototip-orange" />
</p>

> **Not:** WavesGoals, [GDG BANÜ AppJam] için geliştirilmiş bir **prototiptir**. Arayüz ve
> akışlar çalışır durumdadır; hesaplamalar sadeleştirilmiş katsayılarla yapılır ve
> sunucu, veritabanı ya da gerçek kimlik doğrulama henüz yoktur. Ayrıntılar için
> [Mevcut Durum](#-mevcut-durum) bölümüne bakın.

## 📌 Proje Vizyonu

**WavesGoals**, denizcilik sektörünün karbonsuzlaşma hedeflerini (IMO 2030/2050, EU ETS, CII)
desteklemek için tasarlanmış bir operasyonel karar destek ve skorlama uygulamasıdır. Gemi
işletmecilerine yakıt tüketimi verisinden yola çıkarak emisyon, karbon vergisi tasarrufu ve
çevresel performans skoru (**Marine Impact Score – MIS**) sunar; bu skoru liman teşvikleri,
sigorta ve sertifikasyon süreçleriyle ilişkilendirir.

---

## 🚀 Problem ve Çözüm

### Problem
- **Karmaşık regülasyonlar:** EU ETS ve CII gibi yeni karbon vergisi ve emisyon kurallarının takibi zor ve çoğunlukla manueldir.
- **Yüksek operasyonel maliyetler:** Yanlış yakıt seçimi ve verimsiz rotalar ciddi maliyet kaybına yol açar.
- **Veri güvenliği:** Denizcilik verileri siber saldırılara ve manipülasyona açıktır (IMO MSC.428(98)).

### Çözüm
- **Marine Impact Score (MIS):** Yakıt tüketimine göre gemiyi A+ / A / B / C sınıflarına ayıran skorlama.
- **Ekonomik optimizasyon:** Yakıt tipi ve rota seçeneklerine göre emisyon ve vergi tasarrufu senaryoları.
- **Paylaşılabilir çıktı:** Skorun PDF sertifika olarak dışa aktarılması.

---

## 🛠 Özellikler ve Ekranlar

| Ekran | Dosya | Ne yapar? |
|---|---|---|
| Açılış (Splash) | `lib/screens/splash_screen.dart` | 3 sn marka ekranı, ardından girişe yönlendirir. |
| Giriş | `lib/screens/login_screen.dart` | IMO numarası + şifre formu (form doğrulamalı). |
| Kayıt | `lib/screens/register_screen.dart` | IMO (kontrol basamağı doğrulanır), e-posta, gemi adı, gemi tipi ve yakıt türü ile kayıt. |
| Kişiselleştirme | `lib/screens/onboarding_screen.dart` | Bilgi seviyesi seçimi (Sade / Dengeli / Detaylı). |
| Dashboard | `lib/screens/dashboard_screen.dart` | Günlük yakıt tüketiminden CO₂ tasarrufu, EU ETS tasarrufu ve MIS skoru hesaplar; emisyon trendi, verimlilik önerileri, deniz yaşamı farkındalığı ve sektörel haberler. |
| Stratejik Analiz | `lib/screens/calculator_screen.dart` | Rota mesafesi, yakıt tipi ve navigasyon stratejisine (Eco-Route / Standard / Fastest) göre tüketim, vergi tasarrufu ve CII uyarısı. |
| P&I Sigorta Risk Analizi | `lib/screens/insurance_risk_screen.dart` | Güvenlik kriterlerine göre risk skoru ve sigortacıya rapor gönderme akışı. |
| Yeşil Liman Avantajları | `lib/screens/port_incentives_screen.dart` | MIS eşiğine göre liman indirimleri (Rotterdam, Singapur, Ambarlı). |
| MIS Sertifikası | `lib/screens/certificate_screen.dart` | Gemi bilgisi ve skorla PDF sertifika üretip paylaşır; en az 64 puan (B sınıfı) gerekir (`pdf` + `printing`). |
| Profil | `lib/screens/profile_screen.dart` | Oturumdaki gemi bilgileri ve çıkış. |

### MIS skorlama mantığı (Dashboard)

| Günlük yakıt (ton) | Sınıf | MIS |
|---|---|---|
| ≤ 60 | A+ | 96 |
| ≤ 100 | A | 82 |
| ≤ 160 | B | 64 |
| > 160 | C | 42 |

- CO₂ tasarrufu = yakıt × 3,11 (ton CO₂ / ton yakıt) × %15 (verimlilik varsayımı)
- EU ETS tasarrufu = CO₂ tasarrufu × 85 € (ton başına karbon fiyatı varsayımı)

---

## 📊 Mevcut Durum

| Bileşen | Durum |
|---|---|
| Arayüz akışı (Splash → Giriş/Kayıt → Dashboard → modüller) | ✅ Çalışıyor |
| MIS, CO₂ ve EU ETS hesapları | ✅ Çalışıyor (sabit katsayılarla) |
| PDF sertifika üretimi ve paylaşımı | ✅ Çalışıyor |
| Kimlik doğrulama | ⚠️ Simülasyon: şifre kontrol edilmez, kayıtlar kalıcı değildir (yalnızca bellekte `UserSession`) |
| Sigortacıya rapor gönderme | ⚠️ Simülasyon: gerçek bir gönderim yapılmaz |
| "AI" analiz ve Cyber Shield göstergeleri | ⚠️ Görsel temsil: arka planda model veya şifreleme katmanı yoktur |
| Liman teşvikleri ve haberler | ⚠️ Örnek (statik) veri |
| Canlı haber akışı (`lib/services/news_service.dart`) | 🔌 Yazıldı, henüz bir ekrana bağlanmadı |
| Deniz rotası haritası (`lib/screens/sea_route_screen.dart`) | 🔌 Yazıldı, henüz bir ekrana bağlanmadı |
| `ana_ekran.dart`, `icerik_ekran.dart` | 🔌 Önceki taslak ekranlar, akışta kullanılmıyor |

---

## 🏗 Teknik Mimari

- **Framework:** Flutter 3.38 / Dart 3.10 (Android, iOS, Web, Windows, macOS, Linux)
- **Durum yönetimi:** `StatefulWidget` + tekil (singleton) `UserSession` modeli
- **Paketler:** `pdf`, `printing` (sertifika), `google_maps_flutter` (rota haritası), `http` + `xml` (RSS haber servisi)
- **Tasarım:** Material 3, deniz mavisi tonlarında özel tema (`lib/main.dart`)

```
wavesgoals_app/
├── lib/
│   ├── main.dart                # Uygulama girişi ve tema
│   ├── models/user_session.dart # Oturum verisi (bellekte)
│   ├── services/news_service.dart
│   └── screens/                 # Tüm ekranlar
├── assets/                      # Logo ve arka plan görselleri
└── test/widget_test.dart        # Widget ve birim testleri
```

---

## 🏁 Kurulum

**Gereksinimler:** Flutter SDK 3.38+ (Dart 3.10+), Android Studio veya Xcode.

```bash
git clone https://github.com/glnurkran/wavesgoals.git
cd wavesgoals/wavesgoals_app
flutter pub get
flutter run
```

### Google Maps API anahtarı (yalnızca harita ekranı için)

Anahtar güvenlik nedeniyle depoda tutulmaz. Android için `android/local.properties`
dosyasına ekleyin (bu dosya `.gitignore` kapsamındadır):

```properties
MAPS_API_KEY=buraya_kendi_anahtariniz
```

Alternatif olarak `MAPS_API_KEY` ortam değişkeni de kullanılabilir. Anahtar olmadan uygulama
derlenir ve çalışır; yalnızca harita gösterilmez.

### Test ve kod analizi

```bash
flutter analyze
flutter test
```

Her push ve pull request'te bu iki komut GitHub Actions ile otomatik çalışır
(`.github/workflows/flutter.yml`).

---

## 📈 Yol Haritası

- [ ] Gerçek kimlik doğrulama ve kalıcı veri (ör. Firebase Auth + Firestore)
- [ ] `NewsService` ile canlı denizcilik haber akışının Dashboard'a bağlanması
- [ ] Rota haritası ekranının uygulama akışına eklenmesi
- [ ] Emisyon katsayılarının yakıt tipine göre (HFO, MGO, LNG, metanol) ayrıştırılması ve resmi CII formülüyle hesaplama
- [ ] **AI-Route:** Hava ve deniz durumuna göre rota optimizasyonu
- [ ] **IoT entegrasyonu:** Gemi sensörlerinden canlı telemetri
- [ ] **Doğrulanabilir sertifika:** QR / imza ile doğrulanabilen PDF raporlar
- [ ] Çoklu dil desteği (TR / EN)

---

## 👥 Ekip ve Roller

<!-- TODO: Ekip üyelerinin adlarını ve GitHub kullanıcı adlarını ekleyin. -->

| Ad Soyad | Rol |
|---|---|
| _[İsim Soyisim]_ | Proje Yöneticisi & Denizcilik Regülasyon Uzmanı (CII, EU ETS, IMO kuralları) |
| _[İsim Soyisim]_ | Baş Geliştirici (Flutter mimarisi, UI/UX, algoritmalar) |
| _[İsim Soyisim]_ | Veri Analisti & Siber Güvenlik (emisyon modelleri) |
| _[İsim Soyisim]_ | İş Geliştirme & Sunum (pazar analizi, ROI, sunum) |

---

> **WavesGoals** – *Okyanusları korumak, hedefleri belirlemek.*
>
> [GDG BANÜ AppJam] için geliştirilmiştir.
