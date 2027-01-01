import 'package:flutter/material.dart';

enum AppLanguage { tr, en }

/// Uygulamanın seçili dili. Varsayılan Türkçedir.
final appLanguage = ValueNotifier(AppLanguage.tr);

/// Seçili dildeki metni döndürür. Ekranlarda bunun yerine [LanguageContext.tr]
/// kullanılmalıdır; yoksa dil değişince ekran kendini yenilemez.
String tr(String turkish, String english) =>
    appLanguage.value == AppLanguage.tr ? turkish : english;

/// Dil değiştiğinde alttaki ekranların yenilenmesini sağlar.
class LanguageScope extends InheritedNotifier<ValueNotifier<AppLanguage>> {
  LanguageScope({super.key, required super.child})
    : super(notifier: appLanguage);
}

extension LanguageContext on BuildContext {
  String tr(String turkish, String english) {
    dependOnInheritedWidgetOfExactType<LanguageScope>();
    return appLanguage.value == AppLanguage.tr ? turkish : english;
  }
}
