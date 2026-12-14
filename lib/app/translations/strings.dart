import '../../features/profile/domain/app_module.dart';
import '../../features/profile/domain/currency.dart';
import 'app_string.dart';

/// Every piece of user-visible text in LifeOS, in English and Bengali.
///
/// Use `Strings.something.text` in screens. Never type a literal sentence in
/// a widget. A text with `@name` in it takes values through `withParams`.
abstract class Strings {
  // ---- Shared -------------------------------------------------------------
  static const logoLabel = AppString(
    'logo.label',
    en: 'LifeOS logo',
    bn: 'LifeOS লোগো',
  );
  static const comingSoon = AppString(
    'common.comingSoon',
    en: 'Coming soon',
    bn: 'শীঘ্রই আসছে',
  );
  static const tryAgain = AppString(
    'common.tryAgain',
    en: 'Try again',
    bn: 'আবার চেষ্টা করুন',
  );
  static const aiAssistant = AppString(
    'ai.assistant',
    en: 'AI assistant',
    bn: 'এআই সহকারী',
  );
  static const aiShort = AppString('ai.short', en: 'AI', bn: 'এআই');

  // ---- Tabs and modules ---------------------------------------------------
  static const tabHome = AppString('tab.home', en: 'Home', bn: 'হোম');
  static const moduleMoney = AppString('module.money', en: 'Money', bn: 'অর্থ');
  static const moduleTime = AppString('module.time', en: 'Time', bn: 'সময়');
  static const moduleHealth = AppString(
    'module.health',
    en: 'Health',
    bn: 'স্বাস্থ্য',
  );
  static const moduleMedicines = AppString(
    'module.medicines',
    en: 'Medicines',
    bn: 'ওষুধ',
  );
  static const moduleMoneyDesc = AppString(
    'module.money.desc',
    en: 'Expenses, income, budgets',
    bn: 'খরচ, আয় ও বাজেট',
  );
  static const moduleTimeDesc = AppString(
    'module.time.desc',
    en: 'Work & learning log',
    bn: 'কাজ ও শেখার সময়ের হিসাব',
  );
  static const moduleHealthDesc = AppString(
    'module.health.desc',
    en: 'BP, sleep, food, walking',
    bn: 'রক্তচাপ, ঘুম, খাবার, হাঁটা',
  );
  static const moduleMedicinesDesc = AppString(
    'module.medicines.desc',
    en: 'Optional · off by default',
    bn: 'ঐচ্ছিক · শুরুতে বন্ধ থাকে',
  );

  // ---- Splash (S00) -------------------------------------------------------
  static const splashTagline = AppString(
    'splash.tagline',
    en: 'Your Money. Your Time.\nYour Health. Your AI.',
    bn: 'আপনার অর্থ। আপনার সময়।\nআপনার স্বাস্থ্য। আপনার এআই।',
  );
  static const legendFinance = AppString(
    'splash.legend.finance',
    en: 'Finance',
    bn: 'অর্থ',
  );
  static const splashFooter = AppString(
    'splash.footer',
    en: 'Private by design · No account · Works offline',
    bn: 'গোপনীয়তা সুরক্ষিত · কোনো অ্যাকাউন্ট লাগে না · অফলাইনেই চলে',
  );
  static const splashLoading = AppString(
    'splash.loading',
    en: 'Loading',
    bn: 'লোড হচ্ছে',
  );
  static const splashError = AppString(
    'splash.error',
    en: "We couldn't open your private data.\nPlease try again.",
    bn: 'আপনার ব্যক্তিগত ডেটা খোলা যায়নি।\nআবার চেষ্টা করুন।',
  );

  static const splashKeyLost = AppString(
    'splash.keyLost',
    en: "The key to your data is missing on this phone, so your data can't be read.",
    bn: 'এই ফোনে আপনার ডেটার চাবি পাওয়া যাচ্ছে না, তাই ডেটা পড়া যাচ্ছে না।',
  );
  static const startFresh = AppString(
    'splash.startFresh',
    en: 'Start fresh',
    bn: 'নতুন করে শুরু করুন',
  );
  static const eraseTitle = AppString(
    'splash.erase.title',
    en: 'Erase all data?',
    bn: 'সব ডেটা মুছে ফেলবেন?',
  );
  static const eraseBody = AppString(
    'splash.erase.body',
    en: 'Everything LifeOS saved on this phone will be erased. This cannot be undone.',
    bn: 'এই ফোনে LifeOS-এ সংরক্ষিত সবকিছু মুছে যাবে। এটি আর ফেরানো যাবে না।',
  );
  static const eraseConfirm = AppString(
    'splash.erase.confirm',
    en: 'Erase',
    bn: 'মুছে ফেলুন',
  );
  static const cancel = AppString('common.cancel', en: 'Cancel', bn: 'বাতিল');

  // ---- Welcome (S01) ------------------------------------------------------
  static const welcomeTitle = AppString(
    'welcome.title',
    en: 'Your money, time\nand health.\nOne private AI.',
    bn: 'আপনার অর্থ, সময়\nও স্বাস্থ্য।\nএকটি ব্যক্তিগত এআই।',
  );
  static const welcomeSubtitle = AppString(
    'welcome.subtitle',
    en: 'Everything works offline. Your data never leaves your phone.',
    bn: 'সবকিছু ইন্টারনেট ছাড়াই চলে। আপনার ডেটা কখনো ফোনের বাইরে যায় না।',
  );
  static const getStarted = AppString(
    'welcome.getStarted',
    en: 'Get started',
    bn: 'শুরু করুন',
  );

  // ---- AI example on the welcome screen -----------------------------------
  static const demoBadge = AppString('demo.badge', en: 'Example', bn: 'উদাহরণ');
  static const demoSemantics = AppString(
    'demo.semantics',
    en: 'Example of how the AI turns a message into a record',
    bn: 'এআই কীভাবে একটি বার্তা থেকে রেকর্ড তৈরি করে তার উদাহরণ',
  );
  static const demoMoneyInput = AppString(
    'demo.money.input',
    en: 'Spent 250 on lunch',
    bn: 'দুপুরে ২৫০ টাকা খরচ',
  );
  static const demoMoneyTitle = AppString(
    'demo.money.title',
    en: 'Expense',
    bn: 'খরচ',
  );
  static const demoMoneyDetail = AppString(
    'demo.money.detail',
    en: '৳250 · Food · Today',
    bn: '৳২৫০ · খাবার · আজ',
  );
  static const demoHealthInput = AppString(
    'demo.health.input',
    en: 'BP 120/80',
    bn: 'রক্তচাপ ১২০/৮০',
  );
  static const demoHealthTitle = AppString(
    'demo.health.title',
    en: 'Blood pressure',
    bn: 'রক্তচাপ',
  );
  static const demoHealthDetail = AppString(
    'demo.health.detail',
    en: '120/80',
    bn: '১২০/৮০',
  );
  static const demoTimeInput = AppString(
    'demo.time.input',
    en: 'Kotlin 2 hours',
    bn: 'কোটলিন ২ ঘণ্টা',
  );
  static const demoTimeTitle = AppString(
    'demo.time.title',
    en: 'Learning',
    bn: 'শেখা',
  );
  static const demoTimeDetail = AppString(
    'demo.time.detail',
    en: 'Kotlin · 2h',
    bn: 'কোটলিন · ২ ঘণ্টা',
  );

  // ---- Profile setup (S02) ------------------------------------------------
  static const profileTitle = AppString(
    'profile.title',
    en: 'Set up your profile',
    bn: 'আপনার প্রোফাইল তৈরি করুন',
  );
  static const profileSubtitle = AppString(
    'profile.subtitle',
    en: 'Takes less than a minute',
    bn: 'এক মিনিটেরও কম সময় লাগবে',
  );
  static const profileName = AppString('profile.name', en: 'Name', bn: 'নাম');
  static const profileNameHint = AppString(
    'profile.name.hint',
    en: 'Your name (optional)',
    bn: 'আপনার নাম (ঐচ্ছিক)',
  );
  static const profileCurrency = AppString(
    'profile.currency',
    en: 'Currency',
    bn: 'মুদ্রা',
  );
  static const profileLanguage = AppString(
    'profile.language',
    en: 'Language',
    bn: 'ভাষা',
  );
  static const profileTimezone = AppString(
    'profile.timezone',
    en: 'Time zone',
    bn: 'সময় অঞ্চল',
  );
  static const profileModules = AppString(
    'profile.modules',
    en: 'Modules',
    bn: 'মডিউল',
  );
  static const profileContinue = AppString(
    'profile.continue',
    en: 'Continue',
    bn: 'চালিয়ে যান',
  );
  static const profileSaving = AppString(
    'profile.saving',
    en: 'Saving…',
    bn: 'সংরক্ষণ হচ্ছে…',
  );
  static const profileSaveError = AppString(
    'profile.saveError',
    en: "We couldn't save your profile. Please try again.",
    bn: 'প্রোফাইল সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।',
  );
  static const profileKeepOneModule = AppString(
    'profile.keepOneModule',
    en: 'Keep at least one of Money, Time or Health on.',
    bn: 'অর্থ, সময় বা স্বাস্থ্য — অন্তত একটি চালু রাখুন।',
  );
  static const profileNameTooLong = AppString(
    'profile.nameTooLong',
    en: 'Name can be at most @max characters.',
    bn: 'নাম সর্বোচ্চ @max অক্ষরের হতে পারে।',
  );
  static const pickCurrency = AppString(
    'pick.currency',
    en: 'Choose currency',
    bn: 'মুদ্রা বেছে নিন',
  );
  static const pickLanguage = AppString(
    'pick.language',
    en: 'Choose language',
    bn: 'ভাষা বেছে নিন',
  );
  static const pickTimezone = AppString(
    'pick.timezone',
    en: 'Choose time zone',
    bn: 'সময় অঞ্চল বেছে নিন',
  );
  static const searchHint = AppString(
    'pick.search',
    en: 'Search',
    bn: 'খুঁজুন',
  );
  static const noResults = AppString(
    'pick.noResults',
    en: 'Nothing found',
    bn: 'কিছু পাওয়া যায়নি',
  );

  // ---- Currency names (one per currency in the profile list) --------------
  static const currencyNames = <AppString>[
    AppString('currency.BDT', en: 'Bangladeshi taka', bn: 'বাংলাদেশি টাকা'),
    AppString('currency.USD', en: 'US dollar', bn: 'মার্কিন ডলার'),
    AppString('currency.EUR', en: 'Euro', bn: 'ইউরো'),
    AppString('currency.GBP', en: 'British pound', bn: 'ব্রিটিশ পাউন্ড'),
    AppString('currency.INR', en: 'Indian rupee', bn: 'ভারতীয় রুপি'),
    AppString('currency.PKR', en: 'Pakistani rupee', bn: 'পাকিস্তানি রুপি'),
    AppString('currency.SAR', en: 'Saudi riyal', bn: 'সৌদি রিয়াল'),
    AppString(
      'currency.AED',
      en: 'UAE dirham',
      bn: 'সংযুক্ত আরব আমিরাতের দিরহাম',
    ),
    AppString(
      'currency.MYR',
      en: 'Malaysian ringgit',
      bn: 'মালয়েশীয় রিঙ্গিত',
    ),
    AppString('currency.SGD', en: 'Singapore dollar', bn: 'সিঙ্গাপুর ডলার'),
    AppString('currency.AUD', en: 'Australian dollar', bn: 'অস্ট্রেলীয় ডলার'),
    AppString('currency.CAD', en: 'Canadian dollar', bn: 'কানাডীয় ডলার'),
    AppString('currency.JPY', en: 'Japanese yen', bn: 'জাপানি ইয়েন'),
  ];

  /// The text of a currency's name. Every currency in the profile list must
  /// have an entry in [currencyNames] (a test checks this).
  static AppString currencyName(Currency currency) =>
      currencyNames.firstWhere((s) => s.key == 'currency.${currency.code}');

  static AppString moduleName(AppModule module) => switch (module) {
    AppModule.money => moduleMoney,
    AppModule.time => moduleTime,
    AppModule.health => moduleHealth,
    AppModule.medicines => moduleMedicines,
  };

  static AppString moduleDescription(AppModule module) => switch (module) {
    AppModule.money => moduleMoneyDesc,
    AppModule.time => moduleTimeDesc,
    AppModule.health => moduleHealthDesc,
    AppModule.medicines => moduleMedicinesDesc,
  };

  /// Every string, so they can be registered and checked. A test makes sure
  /// nothing declared above is missing from this list.
  static const List<AppString> all = [
    logoLabel,
    comingSoon,
    tryAgain,
    aiAssistant,
    aiShort,
    tabHome,
    moduleMoney,
    moduleTime,
    moduleHealth,
    moduleMedicines,
    moduleMoneyDesc,
    moduleTimeDesc,
    moduleHealthDesc,
    moduleMedicinesDesc,
    splashTagline,
    legendFinance,
    splashFooter,
    splashLoading,
    splashError,
    splashKeyLost,
    startFresh,
    eraseTitle,
    eraseBody,
    eraseConfirm,
    cancel,
    welcomeTitle,
    welcomeSubtitle,
    getStarted,
    demoBadge,
    demoSemantics,
    demoMoneyInput,
    demoMoneyTitle,
    demoMoneyDetail,
    demoHealthInput,
    demoHealthTitle,
    demoHealthDetail,
    demoTimeInput,
    demoTimeTitle,
    demoTimeDetail,
    profileTitle,
    profileSubtitle,
    profileName,
    profileNameHint,
    profileCurrency,
    profileLanguage,
    profileTimezone,
    profileModules,
    profileContinue,
    profileSaving,
    profileSaveError,
    profileKeepOneModule,
    profileNameTooLong,
    pickCurrency,
    pickLanguage,
    pickTimezone,
    searchHint,
    noResults,
    ...currencyNames,
  ];
}
