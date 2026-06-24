class CurrencyUtils {
  static const Map<String, Map<String, String>> _data = {
    'USD': {'nameAr': 'دولار أمريكي', 'nameEn': 'US Dollar', 'flag': '🇺🇸'},
    'EUR': {'nameAr': 'يورو', 'nameEn': 'Euro', 'flag': '🇪🇺'},
    'TRY': {'nameAr': 'ليرة تركية', 'nameEn': 'Turkish Lira', 'flag': '🇹🇷'},
    'SAR': {'nameAr': 'ريال سعودي', 'nameEn': 'Saudi Riyal', 'flag': '🇸🇦'},
    'AED': {'nameAr': 'درهم إماراتي', 'nameEn': 'UAE Dirham', 'flag': '🇦🇪'},
    'EGP': {'nameAr': 'جنيه مصري', 'nameEn': 'Egyptian Pound', 'flag': '🇪🇬'},
    'LYD': {'nameAr': 'دينار ليبي', 'nameEn': 'Libyan Dinar', 'flag': '🇱🇾'},
    'JOD': {'nameAr': 'دينار أردني', 'nameEn': 'Jordanian Dinar', 'flag': '🇯🇴'},
    'KWD': {'nameAr': 'دينار كويتي', 'nameEn': 'Kuwaiti Dinar', 'flag': '🇰🇼'},
    'GBP': {'nameAr': 'جنيه إسترليني', 'nameEn': 'British Pound', 'flag': '🇬🇧'},
    'QAR': {'nameAr': 'ريال قطري', 'nameEn': 'Qatari Riyal', 'flag': '🇶🇦'},
    'BHD': {'nameAr': 'دينار بحريني', 'nameEn': 'Bahraini Dinar', 'flag': '🇧🇭'},
    'SEK': {'nameAr': 'كرون سويدي', 'nameEn': 'Swedish Krona', 'flag': '🇸🇪'},
    'CAD': {'nameAr': 'دولار كندي', 'nameEn': 'Canadian Dollar', 'flag': '🇨🇦'},
    'OMR': {'nameAr': 'ريال عماني', 'nameEn': 'Omani Rial', 'flag': '🇴🇲'},
    'NOK': {'nameAr': 'كرون نرويجي', 'nameEn': 'Norwegian Krone', 'flag': '🇳🇴'},
    'DKK': {'nameAr': 'كرون دنماركي', 'nameEn': 'Danish Krone', 'flag': '🇩🇰'},
    'DZD': {'nameAr': 'دينار جزائري', 'nameEn': 'Algerian Dinar', 'flag': '🇩🇿'},
    'MAD': {'nameAr': 'درهم مغربي', 'nameEn': 'Moroccan Dirham', 'flag': '🇲🇦'},
    'TND': {'nameAr': 'دينار تونسي', 'nameEn': 'Tunisian Dinar', 'flag': '🇹🇳'},
    'RUB': {'nameAr': 'روبل روسي', 'nameEn': 'Russian Ruble', 'flag': '🇷🇺'},
    'MYR': {'nameAr': 'رينغيت ماليزي', 'nameEn': 'Malaysian Ringgit', 'flag': '🇲🇾'},
    'BRL': {'nameAr': 'ريال برازيلي', 'nameEn': 'Brazilian Real', 'flag': '🇧🇷'},
    'NZD': {'nameAr': 'دولار نيوزيلندي', 'nameEn': 'New Zealand Dollar', 'flag': '🇳🇿'},
    'CHF': {'nameAr': 'فرنك سويسري', 'nameEn': 'Swiss Franc', 'flag': '🇨🇭'},
    'AUD': {'nameAr': 'دولار أسترالي', 'nameEn': 'Australian Dollar', 'flag': '🇦🇺'},
    'ZAR': {'nameAr': 'راند جنوب أفريقيا', 'nameEn': 'South African Rand', 'flag': '🇿🇦'},
    'IQD': {'nameAr': 'دينار عراقي', 'nameEn': 'Iraqi Dinar', 'flag': '🇮🇶'},
    'IRR': {'nameAr': 'ريال إيراني', 'nameEn': 'Iranian Rial', 'flag': '🇮🇷'},
    'SGD': {'nameAr': 'دولار سنغافوري', 'nameEn': 'Singapore Dollar', 'flag': '🇸🇬'},
  };

  static String getNameAr(String code) {
    return _data[code]?['nameAr'] ?? code;
  }

  static String getName(String code, String locale) {
    if (locale == 'ar') {
      return _data[code]?['nameAr'] ?? code;
    }
    return _data[code]?['nameEn'] ?? code;
  }

  static String getFlag(String code) {
    return _data[code]?['flag'] ?? '🌐';
  }
}
