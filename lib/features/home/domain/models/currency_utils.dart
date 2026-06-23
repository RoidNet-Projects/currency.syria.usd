class CurrencyUtils {
  static const Map<String, Map<String, String>> _data = {
    'USD': {'nameAr': 'دولار أمريكي', 'flag': '🇺🇸'},
    'EUR': {'nameAr': 'يورو', 'flag': '🇪🇺'},
    'TRY': {'nameAr': 'ليرة تركية', 'flag': '🇹🇷'},
    'SAR': {'nameAr': 'ريال سعودي', 'flag': '🇸🇦'},
    'AED': {'nameAr': 'درهم إماراتي', 'flag': '🇦🇪'},
    'EGP': {'nameAr': 'جنيه مصري', 'flag': '🇪🇬'},
    'LYD': {'nameAr': 'دينار ليبي', 'flag': '🇱🇾'},
    'JOD': {'nameAr': 'دينار أردني', 'flag': '🇯🇴'},
    'KWD': {'nameAr': 'دينار كويتي', 'flag': '🇰🇼'},
    'GBP': {'nameAr': 'جنيه إسترليني', 'flag': '🇬🇧'},
    'QAR': {'nameAr': 'ريال قطري', 'flag': '🇶🇦'},
    'BHD': {'nameAr': 'دينار بحريني', 'flag': '🇧🇭'},
    'SEK': {'nameAr': 'كرون سويدي', 'flag': '🇸🇪'},
    'CAD': {'nameAr': 'دولار كندي', 'flag': '🇨🇦'},
    'OMR': {'nameAr': 'ريال عماني', 'flag': '🇴🇲'},
    'NOK': {'nameAr': 'كرون نرويجي', 'flag': '🇳🇴'},
    'DKK': {'nameAr': 'كرون دنماركي', 'flag': '🇩🇰'},
    'DZD': {'nameAr': 'دينار جزائري', 'flag': '🇩🇿'},
    'MAD': {'nameAr': 'درهم مغربي', 'flag': '🇲🇦'},
    'TND': {'nameAr': 'دينار تونسي', 'flag': '🇹🇳'},
    'RUB': {'nameAr': 'روبل روسي', 'flag': '🇷🇺'},
    'MYR': {'nameAr': 'رينغيت ماليزي', 'flag': '🇲🇾'},
    'BRL': {'nameAr': 'ريال برازيلي', 'flag': '🇧🇷'},
    'NZD': {'nameAr': 'دولار نيوزيلندي', 'flag': '🇳🇿'},
    'CHF': {'nameAr': 'فرنك سويسري', 'flag': '🇨🇭'},
    'AUD': {'nameAr': 'دولار أسترالي', 'flag': '🇦🇺'},
    'ZAR': {'nameAr': 'راند جنوب أفريقيا', 'flag': '🇿🇦'},
    'IQD': {'nameAr': 'دينار عراقي', 'flag': '🇮🇶'},
    'IRR': {'nameAr': 'ريال إيراني', 'flag': '🇮🇷'},
    'SGD': {'nameAr': 'دولار سنغافوري', 'flag': '🇸🇬'},
  };

  static String getNameAr(String code) {
    return _data[code]?['nameAr'] ?? code;
  }

  static String getFlag(String code) {
    return _data[code]?['flag'] ?? '🌐';
  }
}
