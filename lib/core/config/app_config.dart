class AppConfig {
  static const String appNameEn = 'Syrian pound';
  static const String appNameAr = 'الليرة السورية';
  static const String packageName = 'com.roidnet.currency.syria.usd';

  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');

  static const String admobAppId = 'ca-app-pub-1953373847953177~1223939564'; // Android App ID (iOS handled separately via Info.plist or config)
  static const String unityGameIdAndroid = '6140488';
  static const String unityGameIdIOS = '6140489';

  static const bool supportsHuawei = true;
  static const bool isReligiousApp = false;
  static const bool forceTestAds = false; // Set to false before publishing to Google Play/App Store

  static const String feedbackCollection = 'feedback';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get roidnetUrl => 'https://roidnet.com/';
  static String get whatsappUrl => 'https://wa.me/905510185488';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  // API Endpoints
  static const String snapshotEndpoint = 'https://sse.sp-today.com/snapshot';
  static const String eventsEndpoint = 'https://sse.sp-today.com/events';
  static const String fallbackEndpoint = 'https://sp-today.com/en';
}
