import 'package:material_ui/material_ui.dart';

/// English-only string table for this app (owner decision 2026-12-17:
/// the license exam is in English; Arabic was removed from this app
/// only). Mirrored in lib/l10n/app_en.arb; a test keeps them in sync.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  static Map<String, Map<String, String>> get debugTable => _table;

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'appName': 'Real Estate Prep',
      'lockedTitle': 'These questions are locked',
      'lockedBody': '{free} of {total} questions are open for free. {locked} are locked. Watch a short video to open 10 more, or go Pro to open everything.',
      'lockedProBody': 'This mode is part of Pro. Go Pro to open everything and remove ads.',
      'unlockWithPro': 'Open everything with Pro',
      'watchAdUnlock': 'Watch a video, open +10 questions',
      'adRewardEarned': 'Done. {n} more questions are open.',
      'adUnavailable': 'The video is not ready yet. Try again in a moment.',
      'freeOfTotal': '{free} of {total} free',
      'allFree': 'All {total} free',
      'lockedCount': '{locked} locked',
      'rewardedCardTitle': 'Golden key: open 10 more free',
      'rewardedCardBody': 'Watch a short video and 10 more questions open in this section. No payment needed.',
      'discountTitle': 'One last key, for less',
      'discountSub': 'This special price is only on this screen.',
      'adLabel': 'Ad',
      'cat_ownership': 'Ownership & Rights',
      'cat_contracts': 'Contracts & Agency',
      'cat_law': 'Fair Housing & Law',
      'cat_valuation': 'Valuation & Finance',
      'cat_math': 'Real Estate Math',
      'cat_settlement': 'RESPA & Settlement',
      'cat_titledeeds': 'Title & Land Description',
      'cheatSheetTitle': 'Study cheat sheet',
      'cheatSheetSub': 'Ownership, law, finance terms and the exam math formulas worth memorizing',
      'csAssess': 'Ownership and law',
      'csAirway': 'Contracts and agency',
      'csTrauma': 'Fair housing and disclosures',
      'csMedical': 'Finance terms',
      'csOps': 'Math formulas',
      'cheatSheetNote': 'Standard exam-prep material only. Real estate law varies by state; these pages are study aids, not legal advice.',
      'customTestTitle': 'Custom full test',
      'customTestSub': 'Pick sections in the order you want them. One timer runs the whole test.',
      'customTestPick': 'Tap sections in your preferred order',
      'customTestStart': 'Start test',
      'customTestEmpty': 'Pick at least one section',
      'tabHome': 'Tour',
      'tabPractice': 'Rooms',
      'tabExam': 'Exam',
      'tabReview': 'Review',
      'tabStats': 'Stats',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',

      // Onboarding
      'onboardingTitle': 'What are you preparing for?',
      'onboardingSubtitle':
          'Tell us your goal. We will shape your practice around it.',
      'onboardingClass': 'Track',
      'classA': 'Full prep',
      'classADesc': 'All seven sections: Ownership & Rights, Contracts & Agency, Fair Housing & Law, Valuation & Finance, Real Estate Math, RESPA & Settlement and Title & Land Description',
      'classB': 'Math and science',
      'classBDesc': 'The two calculation-heavy sections',
      'classC': 'Verbal refresh',
      'classCDesc': 'Reading and English sections',
      'onboardingEndorsements': 'Endorsements',
      'onboardingDone': 'Build my plan',

      // Home
      'homeGreeting': 'Welcome to your house tour',
      'homeReadiness': 'How close is closing day?',
      'homeOfBank': '{done} of {total} questions answered',
      'homeOfBankNone': 'No questions answered yet',
      'homeContinue': 'Continue',
      'homeDailyGoal': 'Daily goal',
      'homeDailyProgress': '{done} / {goal} today',
      'homeStreak': '{n}-day streak',
      'homeCategories': 'Walk through the rooms',
      'tourSub': 'Each room is one exam section. Some doors are open, the rest open with Pro or a short video.',
      'roomOf': 'Room {n} of {total}',
      'openDoors': '{n} doors open',
      'lockedDoors': '{n} locked',
      'enterRoom': 'Enter this room',
      'dealStep': 'Step {n}',
      'keyHandover': 'Your keys are ready',
      'roomsSub': 'Pick a room. Start with the open doors.',
      'homeQuickExam': 'Exam simulator',
      'homeQuickMissed': 'Missed questions',
      'homeQuickDaily': 'Question of the day',
      'readAloud': 'Read aloud (Pro)',
      'smartChallenge': 'Challenge',
      'smartChallengeSub': '20 timed questions from your weak spots',
      'smartChallengeBadge': 'Challenge badge earned: 90%+ twice',
      'practiceTileSub': '{n} questions  ·  {a}/{n} done  ·  {m} missed',
      'doneN': '{n} done',
      'reminderSetting': 'Daily study reminder',
      'reminderOff': 'Off',
      'reminderAt': 'Every day at {t}',
      'reminderTitle': 'Time to study',
      'reminderBody': 'A few practice questions today keep your streak going.',
      'reminderDenied': 'Notifications are blocked. Allow them in system settings to use reminders.',
      'homeQuickBookmarks': 'Bookmarks',
      'homeQuickSearch': 'Search',
      'comingSoon': 'Coming soon',
      'sampleTag': 'Sample',
      'questionsCount': '{n} questions',

      // Practice
      'practiceTitle': 'Rooms of the house',
      'smartModes': 'Quick modes',
      'smartRandom': 'Random 20',
      'smartRandomSub': 'Mixed questions from every category',
      'smartHard': 'Hard questions',
      'smartHardSub': 'Questions you get wrong most often',
      'smartSaved': 'Saved questions',
      'smartSavedSub': 'Your bookmarks',
      'smartDiagnostic': 'Diagnostic test',
      'smartDiagnosticSub': '30 mixed questions, timed, no feedback until the end',
      'smartEmpty': 'Nothing here yet. Answer some questions first.',
      'homePassChance': 'Pass chance estimate',
      'homePassChanceNeed': 'Answer 20 questions to see your pass chance',
      'homePassChanceNote': 'Based on your accuracy and how much of the bank you covered. An estimate, not a prediction.',
      'practiceStart': 'Start practice',
      'practiceAll': 'All questions',
      'practiceUnseen': 'Unseen only',
      'practiceMissed': 'Previously missed',

      // Quiz
      'questionOf': 'Question {current} of {total}',
      'tapAnswerHint': 'Tap an answer to see if it is right',
      'correctAnswerIs': 'Correct answer:',
      'nextQuestion': 'Next',
      'finishQuiz': 'Finish',
      'correctAnswer': 'Correct',
      'wrongAnswer': 'Incorrect',
      'explanation': 'Explanation',
      'sourceLabel': 'Source',
      'bookmark': 'Bookmark',
      'bookmarked': 'Bookmarked',
      'quitQuiz': 'End session?',
      'quitQuizBody': 'Your progress in this session will be lost.',
      'keepGoing': 'Keep going',
      'endSession': 'End session',
      'timeLeft': '{time} left',

      // Exam
      'examTitle': 'Exam simulator',
      'examSubtitle':
          'Timed, no feedback until the end. Passing score: {pct}%, like the real thing.',
      'examQuestions': '{n} questions',
      'examMinutes': '~{n} min',
      'examStart': 'Start exam',
      'examAllMixed': 'All categories mixed',

      // Results
      'resultsPassed': 'You passed',
      'resultsFailed': 'Keep practicing',
      'resultsScore': '{correct} / {total} correct',
      'resultsPct': '{pct}%',
      'resultsReview': 'Review answers',
      'resultsRetryMissed': 'Retry missed',
      'resultsNewSession': 'New session',
      'resultsBackHome': 'Back to home',
      'resultsTime': 'Time used: {time}',

      // Review
      'reviewMissed': 'Missed questions',
      'reviewBookmarks': 'Bookmarked',
      'reviewEmptyMissed': 'No missed questions. Nice work.',
      'reviewEmptyBookmarks': 'No bookmarks yet. Tap the bookmark icon on any question.',
      'reviewCleared': 'Removed from missed after two correct answers in a row',

      // Search
      'searchHint': 'Search questions, topics, rules...',
      'searchEmpty': 'No matches. Try another word.',

      // Stats
      'statsTitle': 'Your stats',
      'statsAnswered': 'Answered',
      'statsAccuracy': 'Accuracy',
      'statsByCategory': 'Accuracy by category',
      'statsExams': 'Exam history',
      'statsNoExams': 'No exams taken yet.',
      'statsPassed': 'Passed',
      'statsFailed': 'Failed',
      'statsBestCategory': 'Strongest topic',
      'statsWorstCategory': 'Needs work',

      // Settings
      'settingsTitle': 'Settings',
      'settingsTheme': 'Theme',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsDailyGoal': 'Daily goal',
      'settingsDailyGoalSub': '{n} questions per day',
      'settingsReset': 'Reset all progress',
      'settingsResetConfirm': 'This deletes every answer, streak and exam result. Sure?',
      'settingsResetYes': 'Reset everything',
      'cancel': 'Cancel',
      'settingsShare': 'Share this app',
      'settingsRate': 'Rate the app',
      'settingsAbout': 'About & disclaimer',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody':
          'Questions, answers and progress are stored on your phone and are not uploaded. No account is needed. The app shows ads through Google AdMob, which may use device identifiers and, where you allow it, personalized ads. In some regions you can change your ad choices when asked. Purchases are handled by the app store and RevenueCat; we do not see your payment details.',
      'developedBy': 'Developed by RoidNet',
      'customAppPitch': 'Request a custom mobile app for your business',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Website',
      'version': 'Version {v}',

      // Disclaimer
      'disclaimerTitle': 'About & disclaimer',
      'disclaimerBody':
          'Real Estate Exam Prep contains original practice questions written by RoidNet for '
          'real estate license exam preparation: ownership, contracts and agency, fair housing '
          'and law, valuation and finance, and real estate math. Every question is original. '
          'Most carry a citable public source, including HUD, the DOJ, the EPA, the CFPB '
          'and public-domain law dictionaries; the rest are worked examples or general '
          'national principles, and are labelled as such instead of being given a source '
          'they do not have.\n\n'
          'These are NOT official questions of any state licensing exam, and no one outside '
          'the exam providers knows the real items. Real estate law and licensing rules vary '
          'by state and change over time: verify the current rules with your state regulator. '
          'Nothing here is legal or financial advice.\n\n'
          'This app is not affiliated with or endorsed by any state real estate commission or '
          'exam vendor. Every question shows its source, or says plainly that it is a worked '
          'example, so you can check it yourself.',
      'disclaimerAccept': 'I understand',

      // Misc
      'ok': 'OK',
      'done': 'Done',
      'seeAll': 'See all',
      'emptyCategoryBody': 'Questions for this category are being written and will ship in an update.',

      // Billing, onboarding, languages
      'close': 'Close',
      'back': 'Back',
      'continue': 'Continue',
      'retry': 'Try again',
      'welcomeTitle': 'Get the keys to your license',
      'welcomeSub': 'Practice that follows your progress, with every answer explained and sourced.',
      'welcomeB1': 'Original questions checked against federal rules',
      'welcomeB2': 'Timed mock exams with the real passing score',
      'welcomeB3': 'See your pass chance and weak topics',
      'dateTitle': 'When is your test?',
      'dateSub': 'We use this to set your study pace.',
      'date_soon': 'Within 2 weeks',
      'date_month': 'Within a month',
      'date_later': 'In 1 to 3 months',
      'date_none': 'No date yet',
      'goalTitle': 'Pick a daily goal',
      'goalSub': 'A small daily habit beats a last-minute cram.',
      'goalPlan': '{n} questions a day covers all {total} questions in about {days} days.',
      'paywallTitle': 'Take the golden key',
      'paywallLimitTitle': 'You used today\'s free mock exam',
      'paywallResultTitle': 'Ready for the next mock exam?',
      'paywallSub': 'Free opens 35% of every section. Pro opens every question, every mock exam, and removes ads.',
      'paywallB1': 'Unlimited full mock exams',
      'paywallB2': 'Weak-area drills built from your mistakes',
      'paywallB3': 'Supports ongoing development',
      'paywallB4': 'Everything works offline',
      'plansUnavailable': 'Plans could not be loaded. Check your connection and try again.',
      'perWeek': '{price} per week',
      'perMonth': '{price} per month',
      'plan_pro_weekly': 'Weekly',
      'plan_pro_monthly': 'Monthly',
      'plan_pro_yearly': 'Yearly',
      'plan_pro_lifetime': 'Lifetime',
      'plan_pro_yearly_discount': 'Yearly (special price)',
      'plan_pro_lifetime_discount': 'Lifetime (special price)',
      'plan_pro_yearly_offer': 'Yearly (special price)',
      'plan_pro_lifetime_offer': 'Lifetime (special price)',
      'planLifetimeNote': 'One payment, yours for good',
      'planRenewsWeekly': 'Renews every week until cancelled',
      'planRenewsMonthly': 'Renews every month until cancelled',
      'planRenewsYearly': 'Renews every year until cancelled',
      'planRecommended': 'Recommended',
      'ctaTrial': 'Start free trial',
      'ctaContinue': 'Continue',
      'purchaseFailed': 'The purchase did not go through. You have not been charged.',
      'restorePurchases': 'Restore purchases',
      'restoreOk': 'Purchases restored',
      'restoreNone': 'No purchases found to restore',
      'legalSub': 'Weekly, monthly and yearly plans renew automatically at the price shown until you cancel. Payment is charged to your store account. If it includes a free trial, you are charged when the trial ends unless you cancel before. The store shows the trial length and the charge date before you confirm. Manage or cancel any time in your store account settings.',
      'legalOneOff': 'One-time payment charged to your store account. It does not renew.',
      'welcomeOffer': 'One-time welcome offer',
      'proUpgrade': 'Upgrade to Pro',
      'proActive': 'Pro is active',
      'examSuffix': 'exam',
      'suffixNew': 'new',
      'suffixMissed': 'missed',
    },
  };
}

extension Tr on BuildContext {
  /// Localised category title, falling back to the manifest title.
  String cat(String id, String fallback) {
    final v = Strings.of(this).t('cat_$id');
    return v == 'cat_$id' ? fallback : v;
  }


  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
