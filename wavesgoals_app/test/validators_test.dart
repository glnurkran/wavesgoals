import 'package:flutter_test/flutter_test.dart';
import 'package:wavesgoals/l10n/app_language.dart';
import 'package:wavesgoals/utils/validators.dart';

void main() {
  test('IMO numarası: 7 hane ve kontrol basamağı', () {
    expect(validateImo('9074729'), isNull);
    expect(validateImo(' 9074729 '), isNull);
    for (final bad in [
      null,
      '',
      'abcde',
      'abcdefg',
      '907472',
      '90747290',
      '9245678',
    ]) {
      expect(validateImo(bad), isNotNull, reason: '$bad');
    }
  });

  test('E-posta biçimi', () {
    expect(validateEmail('kaptan@ornek.com.tr'), isNull);
    for (final bad in [
      null,
      '',
      '@',
      'a@',
      '@b.com',
      'a@b',
      'a b@c.com',
      'a@b..com',
    ]) {
      expect(validateEmail(bad), isNotNull, reason: '$bad');
    }
  });

  test('Pozitif sayı: virgül ve nokta kabul, geçersizler null', () {
    expect(parsePositiveNumber('60,5'), 60.5);
    expect(parsePositiveNumber('60.5'), 60.5);
    expect(parsePositiveNumber('180'), 180);
    expect(parsePositiveNumber('60.000'), 60000);
    expect(parsePositiveNumber('1.000,5'), 1000.5);
    expect(parsePositiveNumber('0.125'), 0.125);
    for (final bad in ['', '0', '0,0', '-50', 'abc', '1e5', '1.00,5', 'NaN']) {
      expect(parsePositiveNumber(bad), isNull, reason: bad);
    }
  });

  test('İngilizce yazımda virgül binlik, nokta ondalıktır', () {
    double? parse(String text) =>
        parsePositiveNumber(text, language: AppLanguage.en);
    expect(parse('60,000'), 60000);
    expect(parse('1,000.5'), 1000.5);
    expect(parse('60.000'), 60);
    expect(parse('60,5'), 60.5);
    expect(parse('1.000,5'), isNull);
  });
}
