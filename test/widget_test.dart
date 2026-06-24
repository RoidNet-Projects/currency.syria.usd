import 'package:flutter_test/flutter_test.dart';
import 'package:usd/features/home/domain/models/currency_utils.dart';

void main() {
  test('CurrencyUtils name and flag translation test', () {
    // Verify Arabic translations
    expect(CurrencyUtils.getName('USD', 'ar'), 'دولار أمريكي');
    expect(CurrencyUtils.getName('EUR', 'ar'), 'يورو');

    // Verify English translations
    expect(CurrencyUtils.getName('USD', 'en'), 'US Dollar');
    expect(CurrencyUtils.getName('EUR', 'en'), 'Euro');

    // Verify flags
    expect(CurrencyUtils.getFlag('USD'), '🇺🇸');
    expect(CurrencyUtils.getFlag('EUR'), '🇪🇺');
  });
}
