import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Syrian Pound'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate App'**
  String get rateApp;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'I have a suggestion'**
  String get feedback;

  /// No description provided for @ourApps.
  ///
  /// In en, this message translates to:
  /// **'Our Apps'**
  String get ourApps;

  /// No description provided for @shareApp.
  ///
  /// In en, this message translates to:
  /// **'Share App'**
  String get shareApp;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUse;

  /// No description provided for @developedBy.
  ///
  /// In en, this message translates to:
  /// **'Developed by RoidNet'**
  String get developedBy;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @backgroundAlerts.
  ///
  /// In en, this message translates to:
  /// **'Background Alerts'**
  String get backgroundAlerts;

  /// No description provided for @backgroundAlertsDesc.
  ///
  /// In en, this message translates to:
  /// **'Notify me when prices change'**
  String get backgroundAlertsDesc;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @shareSubject.
  ///
  /// In en, this message translates to:
  /// **'Syrian Pound App'**
  String get shareSubject;

  /// No description provided for @shareText.
  ///
  /// In en, this message translates to:
  /// **'Check the latest Syrian Pound exchange rates with the Syrian Pound app!'**
  String get shareText;

  /// No description provided for @calculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculator;

  /// No description provided for @oldCurrency.
  ///
  /// In en, this message translates to:
  /// **'Old Currency'**
  String get oldCurrency;

  /// No description provided for @newCurrency.
  ///
  /// In en, this message translates to:
  /// **'New Currency (/100)'**
  String get newCurrency;

  /// No description provided for @buy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get buy;

  /// No description provided for @sell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get sell;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @damascus.
  ///
  /// In en, this message translates to:
  /// **'Governorates'**
  String get damascus;

  /// No description provided for @alhasakah.
  ///
  /// In en, this message translates to:
  /// **'Al-Hasakah'**
  String get alhasakah;

  /// No description provided for @gold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get gold;

  /// No description provided for @premium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premium;

  /// No description provided for @removeAds.
  ///
  /// In en, this message translates to:
  /// **'Remove Ads'**
  String get removeAds;

  /// No description provided for @premiumDesc.
  ///
  /// In en, this message translates to:
  /// **'Enjoy an ad-free experience'**
  String get premiumDesc;

  /// No description provided for @upgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now'**
  String get upgrade;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchases;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last Update'**
  String get lastUpdated;

  /// No description provided for @gold24.
  ///
  /// In en, this message translates to:
  /// **'Gold 24K'**
  String get gold24;

  /// No description provided for @gold22.
  ///
  /// In en, this message translates to:
  /// **'Gold 22K'**
  String get gold22;

  /// No description provided for @gold21.
  ///
  /// In en, this message translates to:
  /// **'Gold 21K'**
  String get gold21;

  /// No description provided for @gold18.
  ///
  /// In en, this message translates to:
  /// **'Gold 18K'**
  String get gold18;

  /// No description provided for @gold14.
  ///
  /// In en, this message translates to:
  /// **'Gold 14K'**
  String get gold14;

  /// No description provided for @contactDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Contact Developer'**
  String get contactDeveloper;

  /// No description provided for @feedbackSuccess.
  ///
  /// In en, this message translates to:
  /// **'Feedback sent successfully!'**
  String get feedbackSuccess;

  /// No description provided for @feedbackError.
  ///
  /// In en, this message translates to:
  /// **'Failed to send feedback. Please try again.'**
  String get feedbackError;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit Feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Write your comments here...'**
  String get feedbackHint;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @chooseSubscription.
  ///
  /// In en, this message translates to:
  /// **'Choose Subscription'**
  String get chooseSubscription;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @whatsappContact.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Contact'**
  String get whatsappContact;

  /// No description provided for @rateAppQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you like the app and want to rate it?'**
  String get rateAppQuestion;

  /// No description provided for @rateAppYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, I like it'**
  String get rateAppYes;

  /// No description provided for @rateAppNo.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get rateAppNo;

  /// No description provided for @crypto.
  ///
  /// In en, this message translates to:
  /// **'Cryptocurrencies'**
  String get crypto;

  /// No description provided for @huaweiNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This feature is not supported on Huawei devices.'**
  String get huaweiNotSupported;

  /// No description provided for @notificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Gentle daily reminders to check prices'**
  String get notificationsDesc;

  /// No description provided for @notifFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get notifFrequency;

  /// No description provided for @freqOnce.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get freqOnce;

  /// No description provided for @freqTwice.
  ///
  /// In en, this message translates to:
  /// **'Twice a day'**
  String get freqTwice;

  /// No description provided for @notifSoftTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay updated! 🔔'**
  String get notifSoftTitle;

  /// No description provided for @notifSoftBody.
  ///
  /// In en, this message translates to:
  /// **'Get gentle daily reminders with the latest currency and gold prices. You can change this anytime in Settings.'**
  String get notifSoftBody;

  /// No description provided for @notifSoftAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get notifSoftAllow;

  /// No description provided for @notifSoftLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notifSoftLater;

  /// No description provided for @notifGrantedMsg.
  ///
  /// In en, this message translates to:
  /// **'Notifications enabled ✅'**
  String get notifGrantedMsg;

  /// No description provided for @notifDeniedMsg.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off. You can enable them later from Settings.'**
  String get notifDeniedMsg;

  /// No description provided for @notifTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get notifTime;

  /// No description provided for @notifTimeFirst.
  ///
  /// In en, this message translates to:
  /// **'First reminder'**
  String get notifTimeFirst;

  /// No description provided for @notifTimeSecond.
  ///
  /// In en, this message translates to:
  /// **'Second reminder'**
  String get notifTimeSecond;

  /// No description provided for @notifTest.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get notifTest;

  /// No description provided for @nTitle01.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Dollar Rate 💵'**
  String get nTitle01;

  /// No description provided for @nBody01.
  ///
  /// In en, this message translates to:
  /// **'Check the USD rate against the Syrian pound right now'**
  String get nBody01;

  /// No description provided for @nTitle02.
  ///
  /// In en, this message translates to:
  /// **'Gold Prices Today 🥇'**
  String get nTitle02;

  /// No description provided for @nBody02.
  ///
  /// In en, this message translates to:
  /// **'21K, 22K, and 24K gold prices are ready to view'**
  String get nBody02;

  /// No description provided for @nTitle03.
  ///
  /// In en, this message translates to:
  /// **'Fresh Exchange Rates 💱'**
  String get nTitle03;

  /// No description provided for @nBody03.
  ///
  /// In en, this message translates to:
  /// **'Tap to see the latest currency prices in Syria'**
  String get nBody03;

  /// No description provided for @nTitle04.
  ///
  /// In en, this message translates to:
  /// **'Welcome ☀️'**
  String get nTitle04;

  /// No description provided for @nBody04.
  ///
  /// In en, this message translates to:
  /// **'Check today\'s currency and gold prices'**
  String get nBody04;

  /// No description provided for @nTitle05.
  ///
  /// In en, this message translates to:
  /// **'Price Updates 🌙'**
  String get nTitle05;

  /// No description provided for @nBody05.
  ///
  /// In en, this message translates to:
  /// **'Check the latest exchange rates now'**
  String get nBody05;

  /// No description provided for @nTitle06.
  ///
  /// In en, this message translates to:
  /// **'Daily Market Snapshot 📊'**
  String get nTitle06;

  /// No description provided for @nBody06.
  ///
  /// In en, this message translates to:
  /// **'Your quick currency overview is ready'**
  String get nBody06;

  /// No description provided for @nTitle07.
  ///
  /// In en, this message translates to:
  /// **'Your Syrian Pound App 📱'**
  String get nTitle07;

  /// No description provided for @nBody07.
  ///
  /// In en, this message translates to:
  /// **'One tap for today\'s rates and gold prices'**
  String get nBody07;

  /// No description provided for @nTitle08.
  ///
  /// In en, this message translates to:
  /// **'Prices Just Refreshed ✨'**
  String get nTitle08;

  /// No description provided for @nBody08.
  ///
  /// In en, this message translates to:
  /// **'New rates are available — take a quick look'**
  String get nBody08;

  /// No description provided for @nTitle09.
  ///
  /// In en, this message translates to:
  /// **'Track the Pound 💹'**
  String get nTitle09;

  /// No description provided for @nBody09.
  ///
  /// In en, this message translates to:
  /// **'See how the Syrian pound is performing today'**
  String get nBody09;

  /// No description provided for @nTitle10.
  ///
  /// In en, this message translates to:
  /// **'Gold Per Gram 🏷️'**
  String get nTitle10;

  /// No description provided for @nBody10.
  ///
  /// In en, this message translates to:
  /// **'Check today\'s gold prices across all karats'**
  String get nBody10;

  /// No description provided for @nTitle11.
  ///
  /// In en, this message translates to:
  /// **'Quick Check 🔔'**
  String get nTitle11;

  /// No description provided for @nBody11.
  ///
  /// In en, this message translates to:
  /// **'A 10-second look keeps you in the loop'**
  String get nBody11;

  /// No description provided for @nTitle12.
  ///
  /// In en, this message translates to:
  /// **'Market Open 🏦'**
  String get nTitle12;

  /// No description provided for @nBody12.
  ///
  /// In en, this message translates to:
  /// **'Today\'s buy and sell rates are one tap away'**
  String get nBody12;

  /// No description provided for @nTitle13.
  ///
  /// In en, this message translates to:
  /// **'Gold & Currency 🔮'**
  String get nTitle13;

  /// No description provided for @nBody13.
  ///
  /// In en, this message translates to:
  /// **'Everything in one place — open the app'**
  String get nBody13;

  /// No description provided for @nTitle14.
  ///
  /// In en, this message translates to:
  /// **'Smart Calculator 🧮'**
  String get nTitle14;

  /// No description provided for @nBody14.
  ///
  /// In en, this message translates to:
  /// **'Convert currencies easily inside the app'**
  String get nBody14;

  /// No description provided for @nTitle15.
  ///
  /// In en, this message translates to:
  /// **'We Update Daily ❤️'**
  String get nTitle15;

  /// No description provided for @nBody15.
  ///
  /// In en, this message translates to:
  /// **'Fresh prices every day — tap to view them'**
  String get nBody15;

  /// No description provided for @nTitle16.
  ///
  /// In en, this message translates to:
  /// **'Stay Informed 📈'**
  String get nTitle16;

  /// No description provided for @nBody16.
  ///
  /// In en, this message translates to:
  /// **'Reliable currency tracking for the Syrian pound'**
  String get nBody16;

  /// No description provided for @nTitle17.
  ///
  /// In en, this message translates to:
  /// **'Never Miss a Rate 👀'**
  String get nTitle17;

  /// No description provided for @nBody17.
  ///
  /// In en, this message translates to:
  /// **'Open for the latest currency and gold updates'**
  String get nBody17;

  /// No description provided for @nTitle18.
  ///
  /// In en, this message translates to:
  /// **'USD / SYP Snapshot 💲'**
  String get nTitle18;

  /// No description provided for @nBody18.
  ///
  /// In en, this message translates to:
  /// **'Today\'s dollar exchange rate is ready'**
  String get nBody18;

  /// No description provided for @nTitle19.
  ///
  /// In en, this message translates to:
  /// **'Time to Check ⏰'**
  String get nTitle19;

  /// No description provided for @nBody19.
  ///
  /// In en, this message translates to:
  /// **'A quick tap keeps you ahead of the market'**
  String get nBody19;

  /// No description provided for @nTitle20.
  ///
  /// In en, this message translates to:
  /// **'Trusted Prices 📲'**
  String get nTitle20;

  /// No description provided for @nBody20.
  ///
  /// In en, this message translates to:
  /// **'Your daily source for Syrian currency rates'**
  String get nBody20;

  /// No description provided for @noCurrencies.
  ///
  /// In en, this message translates to:
  /// **'No currencies available.'**
  String get noCurrencies;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @privacyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy Agreement'**
  String get privacyDialogTitle;

  /// No description provided for @privacyDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'We value your privacy. Please read and agree to our Privacy Policy to continue using the app.'**
  String get privacyDialogMessage;

  /// No description provided for @privacyDialogAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept & Continue'**
  String get privacyDialogAccept;

  /// No description provided for @privacyDialogDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline & Exit'**
  String get privacyDialogDecline;

  /// No description provided for @viewPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'View Privacy Policy'**
  String get viewPrivacyPolicy;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
