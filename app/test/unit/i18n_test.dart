import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/i18n.dart';
import 'package:test/test.dart';

void main() {
  group('i18n', () {
    test('Should compile', () {
      // The following test will fail if the i18n file is either not compiled
      // or there are compile-time errors.
      expect(AppLocale.en.translations.general.accept, 'Accept');
    });

    test('All locales should be supported by Flutter', () {
      for (final locale in AppLocale.values) {
        expect(kMaterialSupportedLanguages, contains(locale.languageCode));
      }
    });

    test('Should use Russian plural forms', () async {
      await initI18n();
      final t = await AppLocale.ru.build();
      final subTitle = t.receivePage.subTitle;
      expect(subTitle(n: 1), 'хочет отправить вам 1 файл');
      expect(subTitle(n: 3), 'хочет отправить вам 3 файла');
      expect(subTitle(n: 5), 'хочет отправить вам 5 файлов');
      expect(subTitle(n: 11), 'хочет отправить вам 11 файлов');
      expect(subTitle(n: 21), 'хочет отправить вам 21 файл');
    });
  });
}
