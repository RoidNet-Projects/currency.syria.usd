class AppConfig {
  static const String appNameEn = 'Syrian pound';
  static const String appNameAr = 'الليرة السورية';
  static const String packageName = 'com.roidnet.currency.syria.usd';

  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');

  static const String admobAppId = 'ca-app-pub-1953373847953177~1223939564'; // Android App ID
  static const String admobAppIdIOS = 'ca-app-pub-1953373847953177~9483527365'; // iOS App ID
  static const String unityGameIdAndroid = '6140488';
  static const String unityGameIdIOS = '6140489';

  static const bool supportsHuawei = true;
  static const bool isReligiousApp = false;
  static const bool forceTestAds = false; // Set to false before publishing to Google Play/App Store

  // ---- Audience targeting (COPPA / TFUA) ----
  // This app targets a general / mature audience (18+).
  static const int tagForChildDirectedTreatment = 0; // 0 = not child-directed
  static const int tagForUnderAgeOfConsent = 0; // 0 = not under age of consent
  static const String maxAdContentRating = 'MA'; // Mature audiences

  // ---- Interstitial frequency capping (AdMob policy compliant) ----
  // Minimum interval between two interstitial impressions.
  static const Duration interstitialCooldown = Duration(seconds: 90);

  // Maximum interstitial impressions per app session. Prevents flooding a
  // single session while still monetizing every natural transition.
  static const int maxInterstitialsPerSession = 4;

  // ---- App Open Ads ----
  // Show an App Open Ad only after the app was backgrounded for at least this
  // long, so very quick task-switches (e.g. notification peek) are not
  // interrupted. 30s keeps a high fill rate while staying AdMob-policy safe.
  static const Duration appOpenMinBackgroundDuration = Duration(seconds: 30);

  // ---- Huawei Ads Kit (Petal Ads) slot IDs (from AppGallery Connect) ----
  static const String huaweiBannerAdSlotId = 'f663o18g94';
  static const String huaweiInterstitialAdSlotId = 'q8rl2m7lnt';
  static const String huaweiRewardedAdSlotId = 'w2lilt61t4';
  static const String huaweiNativeAdSlotId = 'o158o3s2er';
  static const String huaweiSplashAdSlotId = 'h8dt80bu23';
  static const String huaweiPublisherId = '30090000039784937';
  // Official Huawei test slot IDs (used automatically in debug / forceTestAds).
  static const String huaweiTestBannerSlot = 'testw6vs28auh3';
  static const String huaweiTestInterstitialSlot = 'teste9ih9j0rc3';
  static const String huaweiTestRewardedSlot = 'testx9dtbbwjg4';

  static const String feedbackCollection = 'feedback';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get appsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get roidnetUrl => 'https://roidnet.com/';
  static String get whatsappUrl => 'https://wa.me/905510185488';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  // API Endpoints
  static const String snapshotEndpoint = 'https://sse.sp-today.com/snapshot';
  static const String eventsEndpoint = 'https://sse.sp-today.com/events';
  static const String fallbackEndpoint = 'https://sp-today.com/en';
}
