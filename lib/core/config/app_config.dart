/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.realestateprep';
  static const String packageSuffix = 'realestateprep';
  static const String appName = 'Real Estate Prep';
  static const String storeTitle = 'Real Estate Exam Prep';
  static const String developerName = 'RoidNet';

  // Monetization: all 5 AdMob formats; Pro removes every ad.
  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;

  /// Free tier: 35% of every section, capped at 100 open questions per
  /// section. A rewarded ad opens 10 more questions in one section.
  static const double freeFractionPerDomain = 0.35;
  static const int freeCapPerDomain = 100;
  static const int rewardedUnlockCount = 10;

  /// Store prices (USD base). Competitor study: docs/competitor-study.md.
  /// Pocket Prep charges up to 14.99/month and CompuCram 59-99 for 180
  /// days; our lifetime is below both for the same exam cycle.
  static const String priceWeekly = '3.99';
  static const String priceMonthly = '8.99';
  static const String priceYearly = '34.99';
  static const String priceYearlyDiscount = '24.99';
  static const String priceLifetime = '49.99';
  static const String priceLifetimeDiscount = '39.99';
  static const bool adsEnabled = true; // IDs in core/ads/ad_config.dart
  static const bool iapEnabled = true;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/963933025098?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam rules
  static const double passScore = 0.7; // Most state exams pass at 70-75%; we train to 70%+
  static const int examTimePerQuestionSec = 90; // National portion pace is about 1.5 minutes per question

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '+963933025098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final waName = appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($waName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($waName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
