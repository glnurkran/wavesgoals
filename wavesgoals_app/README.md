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
> akışlar çalışır durumdadır; skor IMO'nun CII formülüyle günlük veriden tahmin edilir ve
> sunucu yoktur; hesaplar yalnızca cihazda saklanır. Ayrıntılar için
> [Mevcut Durum](#-mevcut-durum) bölümüne bakın.

## 📌 Proje Vizyonu

**WavesGoals**, denizcilik sektörünün karbonsuzlaşma hedeflerini (IMO 2030/2050, EU ETS, CII)
desteklemek için tasarlanmış bir operasyonel karar destek ve skorlama uygulamasıdır. Gemi
işletmecilerine yakıt tüketimi verisinden yola çıkarak emisyon, EU ETS maliyeti ve
çevresel performans skoru (**Marine Impact Score – MIS**) sunar; bu skoru liman teşvikleri,
sigorta ve sertifikasyon süreçleriyle ilişkilendirir.

---

## 🚀 Problem ve Çözüm

### Problem
- **Karmaşık regülasyonlar:** EU ETS ve CII gibi yeni karbon vergisi ve emisyon kurallarının takibi zor ve çoğunlukla manueldir.
- **Yüksek operasyonel maliyetler:** Yanlış yakıt seçimi ve verimsiz rotalar ciddi maliyet kaybına yol açar.
- **Veri güvenliği:** Denizcilik verileri siber saldırılara ve manipülasyona açıktır (IMO MSC.428(98)).

### Çözüm
- **Marine Impact Score (MIS):** Yakıt, mesafe ve kapasiteye göre gemiyi CII'nin A–E sınıflarına yerleştiren skorlama.
- **Ekonomik optimizasyon:** Yakıt tipi ve hız seçeneklerine göre emisyon ve EU ETS maliyeti senaryoları.
- **Paylaşılabilir çıktı:** Skorun PDF sertifika olarak dışa aktarılması.

---

## 🛠 Özellikler ve Ekranlar

| Ekran | Dosya | Ne yapar? |
|---|---|---|
| Açılış (Splash) | `lib/screens/splash_screen.dart` | 1 sn marka ekranı; açık oturum varsa ana ekrana, yoksa girişe yönlendirir. |
| Giriş | `lib/screens/login_screen.dart` | IMO numarası ve şifre; "Örnek veriyle dene" hesap açmadan, kaydedilmeyen örnek bir gemiyle gezdirir. |
| Kayıt | `lib/screens/register_screen.dart` | IMO (kontrol basamağı doğrulanır), e-posta, gemi adı, gemi tipi, kapasite ve yakıt türü ile kayıt. |
| Gemi Bilgileri | `lib/screens/ship_details_screen.dart` | Skor için gereken gemi bilgilerini girme ve düzenleme. |
| Kişiselleştirme | `lib/screens/onboarding_screen.dart` | Ana ekranın ayrıntı düzeyi: Sade (skor, emisyon, maliyet, öneri), Dengeli (+ A–E çizelgesi), Detaylı (+ hesap adımları ve regülasyon). Profilden değiştirilir. |
| Ana menü | `lib/screens/home_shell.dart` | Ana Ekran, Analiz, Geçmiş ve Profil sekmeleri; telefonda altta, geniş ekranda solda. |
| Dashboard | `lib/screens/dashboard_screen.dart` | Günlük yakıt ve mesafeden CO₂ emisyonu, EU ETS maliyeti, CII sınıfı ve MIS skoru hesaplar; verimlilik önerileri, deniz yaşamı farkındalığı ve regülasyon özeti. |
| Geçmiş ve Yıllık CII | `lib/screens/history_screen.dart` | Günlük kayıtlar (ekle, düzenle, sil), skor grafiği, yıl toplamları ve kayıtlardan hesaplanan yıllık CII sınıfı. |
| Stratejik Analiz | `lib/screens/calculator_screen.dart` | Mesafe, yakıt, hız stratejisi ve sefer kapsamına göre emisyon, EU ETS maliyeti, CII sınıfı ve standart hıza göre fark; yakıt türlerinin eşit enerjide kıyası. |
| Yakıt Güvenliği Listesi | `lib/screens/insurance_risk_screen.dart` | Kullanıcının işaretlediği güvenlik maddelerinden tamamlanma oranı ve paylaşılabilir PDF raporu. |
| Yeşil Liman Programları | `lib/screens/port_incentives_screen.dart` | Rotterdam (ESI) ve Singapur (Green Port Programme) indirimlerinin resmi koşulları ve bağlantıları; kayıtlı yakıta uyan Singapur satırı. |
| Skor Belgesi | `lib/screens/certificate_screen.dart` | Sınıf, skor, tarih ve hesapta kullanılan verilerle PDF belge; en az C sınıfı gerekir (`pdf` + `printing`). |
| Profil | `lib/screens/profile_screen.dart` | Oturumdaki gemi bilgileri ve çıkış. |

### Dil desteği

Uygulama Türkçe açılır; giriş, kayıt, ana ekran ve profildeki **TR | EN** düğmesi bütün metinleri,
sayı biçimini ve PDF'leri anında değiştirir. Metinler yan yana yazılır:
`context.tr('Kaydet', 'Save')` (`lib/l10n/app_language.dart`). `test/layout_test.dart` her ekranı iki
dilde ve farklı ekran boyutlarında açar; taşma veya çevrilmemiş metin varsa test düşer.

### Hesaplama yöntemi (`lib/services/emissions.dart`)

Dashboard ve Stratejik Analiz aynı fonksiyonları kullanır.

- CO₂ (ton) = yakıt × katsayı. HFO 3,114, MGO/MDO 3,206, LNG 2,750, metanol 1,375.
- Gerçekleşen CII = CO₂ (g) / (kapasite × deniz mili). Kapasite DWT, ro-ro ve yolcu gemilerinde GT'dir.
- Gereken CII = a × kapasite^-c × (1 − yıllık azaltım oranı). Oran 2026 için %11, 2027 için %13,625, 2030 için %21,5.
- Sınıf, gerçekleşen / gereken oranının gemi tipine ait sınırlarla karşılaştırılmasıyla bulunur.

| CII sınıfı | MIS |
|---|---|
| A | 85–100 |
| B | 70–84 |
| C (gereken değeri karşılar) | 50–69 |
| D | 30–49 |
| E | 0–29 |

MIS puan aralıkları WavesGoals'a özgüdür; A–E sınıfları IMO'nundur.

- EU ETS maliyeti = sera gazı (CO₂e) × sefer payı (AB içi %100, AB–AB dışı %50, AB dışı %0) × yıllık pay (2024 %40, 2025 %70, 2026'dan itibaren %100) × karbon fiyatı. Fiyat 85 € ile başlar ve profilden değiştirilir; güncel piyasa fiyatı kendiliğinden gelmez. 5.000 GT altı kapsam dışıdır; DWT ile girilen gemilerin GT'si bilinmediği için kapsamda sayılırlar.
- 2026'dan itibaren CO₂e, metan (×28) ve azot oksidi (×265) de içerir. Katsayılar ve LNG motor türüne göre metan kaçağı [(AB) 2015/757 Ek I](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:02015R0757-20250101)'den alınır.
- Gerçekleşen CII, gerekenin 0,2 katından az veya 5 katından fazlaysa veriler tutarsız sayılır ve skor verilmez. Günlük üst sınırlar 500 ton yakıt ve 1.000 deniz milidir.
- Yıllık CII = yılın kayıtlarındaki toplam CO₂ / (kapasite × toplam deniz mili). Limanda geçen günlerin yakıtı da sayılır.
- Hız stratejisi: aynı mesafede tüketim hızın karesiyle değişir (%10 yavaş ≈ %19 az yakıt). Bu da genel bir yaklaşımdır.

**Sınırlar:** Resmi CII bir yılın toplam verisiyle ve 5.000 GT üzeri gemilere verilir; uygulama günlük
veriden tahmin yapar ve düzeltme faktörlerini uygulamaz. Römorkör, balıkçı ve "Diğer" gemilere skor
verilmez. Skor yalnızca CO₂'ye bakar (IMO kuralı); metan ve azot oksit EU ETS maliyetinde ve yakıt
kıyasında sayılır. Yakıtların üretim emisyonu dahil değildir.

Kaynaklar: IMO [MEPC.353(78)](https://wwwcdn.imo.org/localresources/en/OurWork/Environment/Documents/Air%20pollution/MEPC.353\(78\).pdf),
[MEPC.354(78)](https://wwwcdn.imo.org/localresources/en/OurWork/Environment/Documents/Air%20pollution/MEPC.354\(78\).pdf),
[MEPC.391(81)](https://wwwcdn.imo.org/localresources/en/OurWork/Environment/Documents/annex/MEPC%2081/Annex%2010.pdf),
[MEPC.400(83)](https://wwwcdn.imo.org/localresources/en/OurWork/Environment/Documents/MEPC%2083-17-Add.1%20-%20Annex%204.pdf),
[MEPC.308(73)](https://wwwcdn.imo.org/localresources/en/KnowledgeCentre/IndexofIMOResolutions/MEPCDocuments/MEPC.308\(73\).pdf);
AB Komisyonu [EU ETS denizcilik SSS](https://climate.ec.europa.eu/areas-action/transport-decarbonisation/reducing-emissions-shipping-sector/faq-maritime-transport-eu-emissions-trading-system-ets_en).

---

## 📊 Mevcut Durum

| Bileşen | Durum |
|---|---|
| Arayüz akışı (Splash → Giriş/Kayıt → Dashboard → modüller) | ✅ Çalışıyor |
| MIS, CO₂ ve EU ETS hesapları | ✅ Çalışıyor (IMO katsayılarıyla, günlük veriden tahmin; karbon fiyatı varsayımdır) |
| PDF sertifika üretimi ve paylaşımı | ✅ Çalışıyor |
| Kimlik doğrulama | ✅ Cihazda: şifre PBKDF2 özetiyle kontrol edilir, oturum açık kalır. ⚠️ Sunucu yok; hesap başka cihazdan açılamaz, unutulan şifre sıfırlanamaz |
| Güvenlik raporu | ✅ PDF üretilir; uygulama raporu kimseye göndermez, yanıtlar kullanıcının beyanıdır |
| Veri güvenliği | ⚠️ Veriler yalnızca cihazda; şifre özeti dışında ek şifreleme veya güvenlik denetimi yok |
| Yapay zekâ | ❌ Yok; hesaplar sabit formüllerledir |
| Liman programları | ✅ Resmi sayfalardan (1 Ocak 2027'de kontrol edildi); elle güncellenir |

---

## 🏗 Teknik Mimari

- **Framework:** Flutter 3.38 / Dart 3.10 (Android, iOS, Web, Windows, macOS, Linux)
- **Durum yönetimi:** `StatefulWidget` + tekil (singleton) `UserSession` modeli
- **Kalıcı veri:** `AccountStore` (`shared_preferences`); hesap, gemi bilgileri, son girilen değerler, güvenlik listesi ve dil
- **Paketler:** `pdf`, `printing` (belge ve rapor), `url_launcher` (resmi sayfalar), `shared_preferences` (kalıcı veri), `crypto` (şifre özeti)
- **Tasarım:** Material 3, deniz mavisi tonlarında özel tema (`lib/main.dart`)

```
wavesgoals_app/
├── lib/
│   ├── main.dart                # Uygulama girişi ve tema
│   ├── models/user_session.dart # Açık oturumun verisi
│   ├── services/                # Hesaplama, hesap saklama ve PDF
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

### Test ve kod analizi

```bash
flutter analyze
flutter test
```

Her push ve pull request'te bu iki komut GitHub Actions ile otomatik çalışır
(`.github/workflows/flutter.yml`).

---

## 📈 Yol Haritası

- [ ] Sunucu tabanlı hesap ve eşitleme (ör. Firebase Auth + Firestore); değişecek yer `lib/services/account_store.dart`
- [ ] Rota haritası
- [ ] Karbon fiyatının otomatik güncellenmesi
- [ ] **AI-Route:** Hava ve deniz durumuna göre rota optimizasyonu
- [ ] **IoT entegrasyonu:** Gemi sensörlerinden canlı telemetri
- [ ] **Doğrulanabilir sertifika:** QR / imza ile doğrulanabilen PDF raporlar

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
