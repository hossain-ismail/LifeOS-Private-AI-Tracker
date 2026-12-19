import '../edition.dart';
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

  // ---- Leaving the app ----------------------------------------------------
  static const exitTitle = AppString(
    'exit.title',
    en: 'Close LifeOS?',
    bn: 'LifeOS বন্ধ করবেন?',
  );
  static const exitBody = AppString(
    'exit.body',
    en: 'Do you want to close the app?',
    bn: 'আপনি কি অ্যাপটি বন্ধ করতে চান?',
  );
  static const exitStay = AppString('exit.stay', en: 'Stay', bn: 'থাকুন');
  static const exitConfirm = AppString(
    'exit.confirm',
    en: 'Close',
    bn: 'বন্ধ করুন',
  );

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

  // ---- Finance (F04) ------------------------------------------------------
  static const settingsTitle = AppString(
    'settings.title',
    en: 'Settings',
    bn: 'সেটিংস',
  );
  static const settingsSubtitle = AppString(
    'settings.subtitle',
    en: 'Make LifeOS yours',
    bn: 'LifeOS-কে নিজের মতো করুন',
  );
  static const settingsLabel = AppString(
    'settings.label',
    en: 'Settings',
    bn: 'সেটিংস',
  );
  static const settingsAccounts = AppString(
    'settings.accounts',
    en: 'Accounts',
    bn: 'অ্যাকাউন্ট',
  );
  static const settingsAccountsDesc = AppString(
    'settings.accounts.desc',
    en: 'Cash, mobile banking, banks',
    bn: 'নগদ, মোবাইল ব্যাংকিং, ব্যাংক',
  );
  static const settingsCategories = AppString(
    'settings.categories',
    en: 'Categories',
    bn: 'ক্যাটেগরি',
  );
  static const settingsCategoriesDesc = AppString(
    'settings.categories.desc',
    en: 'Where money goes and comes from',
    bn: 'টাকা কোথায় যায়, কোথা থেকে আসে',
  );
  static const cashAccount = AppString('finance.cash', en: 'Cash', bn: 'ক্যাশ');
  static const accountsTitle = AppString(
    'accounts.title',
    en: 'Accounts',
    bn: 'অ্যাকাউন্ট',
  );
  static const accountsSubtitle = AppString(
    'accounts.subtitle',
    en: 'Your accounts, your names',
    bn: 'আপনার অ্যাকাউন্ট, আপনার নাম',
  );
  static const accountsTotal = AppString(
    'accounts.total',
    en: 'Total · @code accounts',
    bn: 'মোট · @code অ্যাকাউন্ট',
  );
  static const accountsAlso = AppString(
    'accounts.also',
    en: 'Also',
    bn: 'এছাড়াও',
  );
  static const accountsAdd = AppString(
    'accounts.add',
    en: 'Add account',
    bn: 'অ্যাকাউন্ট যোগ করুন',
  );
  static const accountsEmpty = AppString(
    'accounts.empty',
    en: 'No accounts yet. Add one to start.',
    bn: 'এখনো কোনো অ্যাকাউন্ট নেই। শুরু করতে একটি যোগ করুন।',
  );
  static const accountsArchived = AppString(
    'accounts.archived',
    en: 'Archived',
    bn: 'আর্কাইভ করা',
  );
  static const accountTypeCash = AppString(
    'account.type.cash',
    en: 'Cash',
    bn: 'নগদ',
  );
  static const accountTypeMobile = AppString(
    'account.type.mobile',
    en: 'Mobile banking',
    bn: 'মোবাইল ব্যাংকিং',
  );
  static const accountTypeBank = AppString(
    'account.type.bank',
    en: 'Bank',
    bn: 'ব্যাংক',
  );
  static const accountTypeOther = AppString(
    'account.type.other',
    en: 'Other',
    bn: 'অন্যান্য',
  );
  static const accountFormAdd = AppString(
    'account.form.add',
    en: 'Add account',
    bn: 'অ্যাকাউন্ট যোগ করুন',
  );
  static const accountFormEdit = AppString(
    'account.form.edit',
    en: 'Edit account',
    bn: 'অ্যাকাউন্ট সম্পাদনা',
  );
  static const accountFormSubtitle = AppString(
    'account.form.subtitle',
    en: 'Nothing is fixed: name it yourself',
    bn: 'কিছুই ঠিক করা নেই: নাম নিজে দিন',
  );
  static const fieldAccountName = AppString(
    'field.accountName',
    en: 'Account name',
    bn: 'অ্যাকাউন্টের নাম',
  );
  static const hintAccountName = AppString(
    'hint.accountName',
    en: 'e.g. bKash, M-Pesa, PayPal',
    bn: 'যেমন bKash, Nagad, PayPal',
  );
  static const fieldAccountType = AppString(
    'field.accountType',
    en: 'Type',
    bn: 'ধরন',
  );
  static const fieldOpening = AppString(
    'field.opening',
    en: 'Opening balance',
    bn: 'শুরুর জমা',
  );
  static const hintOpening = AppString('hint.opening', en: '0', bn: '০');
  static const fieldCurrency = AppString(
    'field.currency',
    en: 'Currency',
    bn: 'মুদ্রা',
  );
  static const currencyLocked = AppString(
    'field.currency.locked',
    en: 'The currency cannot be changed after the account is made.',
    bn: 'অ্যাকাউন্ট বানানোর পর মুদ্রা বদলানো যায় না।',
  );
  static const suggestedNames = AppString(
    'accounts.suggested',
    en: 'Suggested:',
    bn: 'প্রস্তাব:',
  );
  static const save = AppString('common.save', en: 'Save', bn: 'সংরক্ষণ করুন');
  static const archiveAccount = AppString(
    'account.archive',
    en: 'Archive account',
    bn: 'অ্যাকাউন্ট আর্কাইভ করুন',
  );
  static const unarchiveAccount = AppString(
    'account.unarchive',
    en: 'Bring it back',
    bn: 'ফিরিয়ে আনুন',
  );
  static const archiveAccountNote = AppString(
    'account.archive.note',
    en: 'Archived accounts are hidden from new entries. Old records stay.',
    bn: 'আর্কাইভ করা অ্যাকাউন্ট নতুন এন্ট্রিতে দেখা যায় না। পুরনো রেকর্ড থাকে।',
  );
  static const errNameEmpty = AppString(
    'error.nameEmpty',
    en: 'Please enter a name.',
    bn: 'একটি নাম লিখুন।',
  );
  static const errNameTooLong = AppString(
    'error.nameTooLong',
    en: 'Use at most @max characters.',
    bn: 'সর্বোচ্চ @max অক্ষর ব্যবহার করুন।',
  );
  static const errNameTaken = AppString(
    'error.nameTaken',
    en: 'You already have one with this name.',
    bn: 'এই নামে আপনার আগে থেকেই একটি আছে।',
  );
  static const errAmountInvalid = AppString(
    'error.amountInvalid',
    en: 'Enter an amount like 250 or 250.50.',
    bn: 'টাকার অঙ্ক লিখুন, যেমন ২৫০ বা ২৫০.৫০।',
  );
  static const errAmountDecimals = AppString(
    'error.amountDecimals',
    en: 'Use at most two digits after the point.',
    bn: 'দশমিকের পর সর্বোচ্চ দুই অঙ্ক দিন।',
  );
  static const errAmountTooLarge = AppString(
    'error.amountTooLarge',
    en: 'That amount is too large.',
    bn: 'এই অঙ্কটি অনেক বড়।',
  );
  static const errSaveFailed = AppString(
    'error.saveFailed',
    en: 'Could not save. Please try again.',
    bn: 'সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।',
  );
  static const categoriesTitle = AppString(
    'categories.title',
    en: 'Categories',
    bn: 'ক্যাটেগরি',
  );
  static const categoriesSubtitle = AppString(
    'categories.subtitle',
    en: 'Where money goes and comes from',
    bn: 'টাকা কোথায় যায়, কোথা থেকে আসে',
  );
  static const segExpense = AppString(
    'segment.expense',
    en: 'Expense',
    bn: 'খরচ',
  );
  static const segIncome = AppString('segment.income', en: 'Income', bn: 'আয়');
  static const categoryAdd = AppString(
    'category.add',
    en: 'Add category',
    bn: 'ক্যাটেগরি যোগ করুন',
  );
  static const categoryEdit = AppString(
    'category.edit',
    en: 'Edit category',
    bn: 'ক্যাটেগরি সম্পাদনা',
  );
  static const fieldCategoryName = AppString(
    'field.categoryName',
    en: 'Category name',
    bn: 'ক্যাটেগরির নাম',
  );
  static const hintCategoryName = AppString(
    'hint.categoryName',
    en: 'e.g. Coffee, Pets',
    bn: 'যেমন কফি, পোষা প্রাণী',
  );
  static const fieldIcon = AppString('field.icon', en: 'Icon', bn: 'আইকন');
  static const fieldColour = AppString('field.colour', en: 'Colour', bn: 'রং');
  static const categoryBuiltInNote = AppString(
    'category.builtin.note',
    en: 'Built-in category: its name follows your language. You can change its icon and colour.',
    bn: 'তৈরি-করা ক্যাটেগরি: এর নাম আপনার ভাষা অনুযায়ী বদলায়। আইকন ও রং বদলাতে পারবেন।',
  );
  static const hideCategory = AppString(
    'category.hide',
    en: 'Hide category',
    bn: 'ক্যাটেগরি লুকান',
  );
  static const showCategory = AppString(
    'category.show',
    en: 'Show again',
    bn: 'আবার দেখান',
  );
  static const categoriesHidden = AppString(
    'categories.hidden',
    en: 'Hidden',
    bn: 'লুকানো',
  );
  static const categoriesEmpty = AppString(
    'categories.empty',
    en: 'No categories here yet.',
    bn: 'এখানে এখনো কোনো ক্যাটেগরি নেই।',
  );
  static const catFood = AppString('cat.food', en: 'Food', bn: 'খাবার');
  static const catGroceries = AppString(
    'cat.groceries',
    en: 'Groceries',
    bn: 'বাজার',
  );
  static const catTransport = AppString(
    'cat.transport',
    en: 'Transport',
    bn: 'যাতায়াত',
  );
  static const catBills = AppString('cat.bills', en: 'Bills', bn: 'বিল');
  static const catShopping = AppString(
    'cat.shopping',
    en: 'Shopping',
    bn: 'কেনাকাটা',
  );
  static const catHealth = AppString(
    'cat.health',
    en: 'Health',
    bn: 'স্বাস্থ্য',
  );
  static const catEducation = AppString(
    'cat.education',
    en: 'Education',
    bn: 'শিক্ষা',
  );
  static const catEntertainment = AppString(
    'cat.entertainment',
    en: 'Entertainment',
    bn: 'বিনোদন',
  );
  static const catRent = AppString('cat.rent', en: 'Rent', bn: 'ভাড়া');
  static const catOtherExpense = AppString(
    'cat.other_expense',
    en: 'Other',
    bn: 'অন্যান্য',
  );
  static const catSalary = AppString('cat.salary', en: 'Salary', bn: 'বেতন');
  static const catBusiness = AppString(
    'cat.business',
    en: 'Business',
    bn: 'ব্যবসা',
  );
  static const catGift = AppString('cat.gift', en: 'Gift', bn: 'উপহার');
  static const catOtherIncome = AppString(
    'cat.other_income',
    en: 'Other',
    bn: 'অন্যান্য',
  );

  static const errAmountNotPositive = AppString(
    'error.amountNotPositive',
    en: 'Enter an amount above zero.',
    bn: 'শূন্যের বেশি একটি অঙ্ক লিখুন।',
  );
  static const errAccountUnavailable = AppString(
    'error.accountUnavailable',
    en: 'Choose an account that is available.',
    bn: 'একটি ব্যবহারযোগ্য অ্যাকাউন্ট বেছে নিন।',
  );
  static const errCategoryUnavailable = AppString(
    'error.categoryUnavailable',
    en: 'Choose a category.',
    bn: 'একটি ক্যাটেগরি বেছে নিন।',
  );
  static const errCategoryMismatch = AppString(
    'error.categoryMismatch',
    en: 'This category does not match the type.',
    bn: 'এই ক্যাটেগরি ধরনের সাথে মেলে না।',
  );
  static const errSameAccount = AppString(
    'error.sameAccount',
    en: 'Choose two different accounts.',
    bn: 'দুটি ভিন্ন অ্যাকাউন্ট বেছে নিন।',
  );
  static const errDifferentCurrency = AppString(
    'error.differentCurrency',
    en: 'Accounts in different currencies cannot be transferred between yet.',
    bn: 'ভিন্ন মুদ্রার অ্যাকাউন্টের মধ্যে এখনো টাকা সরানো যায় না।',
  );
  static const errFutureDate = AppString(
    'error.futureDate',
    en: 'That date is too far in the future.',
    bn: 'তারিখটি অনেক ভবিষ্যতের।',
  );
  static const errNoteTooLong = AppString(
    'error.noteTooLong',
    en: 'Use at most @max characters in the note.',
    bn: 'নোটে সর্বোচ্চ @max অক্ষর ব্যবহার করুন।',
  );
  static const errBudgetExists = AppString(
    'error.budgetExists',
    en: 'You already have a budget for this.',
    bn: 'এর জন্য আপনার আগে থেকেই একটি বাজেট আছে।',
  );
  static const errItemInvalid = AppString(
    'error.itemInvalid',
    en: 'Check the items: each needs a name, and a quantity needs its unit.',
    bn: 'পণ্যগুলো দেখুন: প্রতিটির একটি নাম লাগবে, আর পরিমাণের সাথে একক।',
  );

  static const segAll = AppString('segment.all', en: 'All', bn: 'সব');
  static const segTransfers = AppString(
    'segment.transfers',
    en: 'Transfers',
    bn: 'ট্রান্সফার',
  );
  static const segExpenses = AppString(
    'segment.expenses',
    en: 'Expenses',
    bn: 'খরচ',
  );
  static const segTransfer = AppString(
    'segment.transfer',
    en: 'Transfer',
    bn: 'ট্রান্সফার',
  );
  static const moneyTotalBalance = AppString(
    'money.totalBalance',
    en: 'Total balance',
    bn: 'মোট জমা',
  );
  static const moneyIncome = AppString('money.income', en: 'Income', bn: 'আয়');
  static const moneySpent = AppString('money.spent', en: 'Spent', bn: 'খরচ');
  static const moneyToday = AppString('money.today', en: 'Today', bn: 'আজ');
  static const moneyYesterday = AppString(
    'money.yesterday',
    en: 'Yesterday',
    bn: 'গতকাল',
  );
  static const moneyEmptyMonth = AppString(
    'money.empty.month',
    en: 'No transactions this month. Tap + to add one.',
    bn: 'এই মাসে কোনো লেনদেন নেই। যোগ করতে + চাপুন।',
  );
  static const moneyEmptySearch = AppString(
    'money.empty.search',
    en: 'Nothing matches your search.',
    bn: 'খোঁজার সাথে কিছু মেলেনি।',
  );
  static const moneySearchHint = AppString(
    'money.search.hint',
    en: 'Search notes, categories, accounts, items',
    bn: 'নোট, ক্যাটেগরি, অ্যাকাউন্ট, পণ্য খুঁজুন',
  );
  static const moneySearchLabel = AppString(
    'money.search.label',
    en: 'Search',
    bn: 'খুঁজুন',
  );
  static const moneySearchClose = AppString(
    'money.search.close',
    en: 'Close search',
    bn: 'খোঁজা বন্ধ করুন',
  );
  static const moneyPrevMonth = AppString(
    'money.prevMonth',
    en: 'Previous month',
    bn: 'আগের মাস',
  );
  static const moneyNextMonth = AppString(
    'money.nextMonth',
    en: 'Next month',
    bn: 'পরের মাস',
  );
  static const moneyAddLabel = AppString(
    'money.add',
    en: 'Add transaction',
    bn: 'লেনদেন যোগ করুন',
  );
  static const moneyTransferNote = AppString(
    'money.transfer.note',
    en: 'Transfer · not an expense',
    bn: 'ট্রান্সফার · খরচ নয়',
  );
  static const txAddExpense = AppString(
    'tx.add.expense',
    en: 'Add expense',
    bn: 'খরচ যোগ করুন',
  );
  static const txAddIncome = AppString(
    'tx.add.income',
    en: 'Add income',
    bn: 'আয় যোগ করুন',
  );
  static const txAddTransfer = AppString(
    'tx.add.transfer',
    en: 'Add transfer',
    bn: 'ট্রান্সফার যোগ করুন',
  );
  static const txEditExpense = AppString(
    'tx.edit.expense',
    en: 'Edit expense',
    bn: 'খরচ সম্পাদনা',
  );
  static const txEditIncome = AppString(
    'tx.edit.income',
    en: 'Edit income',
    bn: 'আয় সম্পাদনা',
  );
  static const txEditTransfer = AppString(
    'tx.edit.transfer',
    en: 'Edit transfer',
    bn: 'ট্রান্সফার সম্পাদনা',
  );
  static const txFieldAmount = AppString(
    'tx.field.amount',
    en: 'Amount',
    bn: 'অঙ্ক',
  );
  static const txFieldCategory = AppString(
    'tx.field.category',
    en: 'Category',
    bn: 'ক্যাটেগরি',
  );
  static const txFieldAccount = AppString(
    'tx.field.account',
    en: 'Account',
    bn: 'অ্যাকাউন্ট',
  );
  static const txFieldFrom = AppString(
    'tx.field.from',
    en: 'From',
    bn: 'যে অ্যাকাউন্ট থেকে',
  );
  static const txFieldTo = AppString(
    'tx.field.to',
    en: 'To',
    bn: 'যে অ্যাকাউন্টে',
  );
  static const txFieldDate = AppString(
    'tx.field.date',
    en: 'Date',
    bn: 'তারিখ',
  );
  static const txFieldNote = AppString('tx.field.note', en: 'Note', bn: 'নোট');
  static const txHintNote = AppString(
    'tx.hint.note',
    en: 'Optional',
    bn: 'ঐচ্ছিক',
  );
  static const txPickAccount = AppString(
    'tx.pick.account',
    en: 'Choose an account',
    bn: 'একটি অ্যাকাউন্ট বেছে নিন',
  );
  static const txDelete = AppString(
    'tx.delete',
    en: 'Delete',
    bn: 'মুছে ফেলুন',
  );
  static const txDeleteTitle = AppString(
    'tx.delete.title',
    en: 'Delete this transaction?',
    bn: 'এই লেনদেন মুছবেন?',
  );
  static const txDeleteBody = AppString(
    'tx.delete.body',
    en: 'It will be removed from your lists and totals.',
    bn: 'এটি আপনার তালিকা ও হিসাব থেকে সরে যাবে।',
  );
  static const txDeleteTransferBody = AppString(
    'tx.delete.transferBody',
    en: 'Both sides of the transfer will be removed.',
    bn: 'ট্রান্সফারের দুই দিকই সরে যাবে।',
  );
  static const txNoAccounts = AppString(
    'tx.noAccounts',
    en: 'Add an account first.',
    bn: 'আগে একটি অ্যাকাউন্ট যোগ করুন।',
  );
  static const txNoCategories = AppString(
    'tx.noCategories',
    en: 'No categories to choose from.',
    bn: 'বেছে নেওয়ার মতো ক্যাটেগরি নেই।',
  );
  static const txTodayShort = AppString('tx.todayShort', en: 'Today', bn: 'আজ');
  static const itemsTitle = AppString('items.title', en: 'Items', bn: 'পণ্য');
  static const itemsOptional = AppString(
    'items.optional',
    en: 'optional · per-product tracking',
    bn: 'ঐচ্ছিক · পণ্য ধরে হিসাব',
  );
  static const itemsAdd = AppString('items.add', en: '+ Add', bn: '+ যোগ');
  static const itemsAddTitle = AppString(
    'items.add.title',
    en: 'Add item',
    bn: 'পণ্য যোগ করুন',
  );
  static const itemsEditTitle = AppString(
    'items.edit.title',
    en: 'Edit item',
    bn: 'পণ্য সম্পাদনা',
  );
  static const itemFieldName = AppString(
    'item.field.name',
    en: 'Item name',
    bn: 'পণ্যের নাম',
  );
  static const itemHintName = AppString(
    'item.hint.name',
    en: 'e.g. Eggs, Rice, Onion',
    bn: 'যেমন ডিম, চাল, পেঁয়াজ',
  );
  static const itemFieldQuantity = AppString(
    'item.field.quantity',
    en: 'Quantity',
    bn: 'পরিমাণ',
  );
  static const itemFieldUnit = AppString(
    'item.field.unit',
    en: 'Unit',
    bn: 'একক',
  );
  static const itemFieldPrice = AppString(
    'item.field.price',
    en: 'Price',
    bn: 'দাম',
  );
  static const itemRemove = AppString(
    'item.remove',
    en: 'Remove item',
    bn: 'পণ্য সরান',
  );
  static const itemUnitNone = AppString(
    'item.unit.none',
    en: 'No quantity',
    bn: 'পরিমাণ নেই',
  );
  static const itemsDisagree = AppString(
    'items.disagree',
    en: 'The items add up to @items, but the total is @total.',
    bn: 'পণ্যের দাম মিলিয়ে @items, কিন্তু মোট @total।',
  );
  static const itemQuantityInvalid = AppString(
    'item.quantity.invalid',
    en: 'Enter a quantity like 2 or 1.5.',
    bn: 'পরিমাণ লিখুন, যেমন ২ বা ১.৫।',
  );
  static const unitPcs = AppString('unit.pcs', en: 'pcs', bn: 'টি');
  static const unitHali = AppString('unit.hali', en: 'hali', bn: 'হালি');
  static const unitDozen = AppString('unit.dozen', en: 'dozen', bn: 'ডজন');
  static const unitTray = AppString('unit.tray', en: 'tray', bn: 'ট্রে');
  static const unitKg = AppString('unit.kg', en: 'kg', bn: 'কেজি');
  static const unitGram = AppString('unit.gram', en: 'g', bn: 'গ্রাম');
  static const unitPao = AppString('unit.pao', en: 'pao', bn: 'পোয়া');
  static const unitLitre = AppString('unit.litre', en: 'litre', bn: 'লিটার');
  static const unitMl = AppString('unit.ml', en: 'ml', bn: 'মি.লি.');
  static const unitPacket = AppString(
    'unit.packet',
    en: 'packet',
    bn: 'প্যাকেট',
  );
  static const unitOther = AppString('unit.other', en: 'other', bn: 'অন্যান্য');
  static const month01 = AppString('month.1', en: 'January', bn: 'জানুয়ারি');
  static const month02 = AppString(
    'month.2',
    en: 'February',
    bn: 'ফেব্রুয়ারি',
  );
  static const month03 = AppString('month.3', en: 'March', bn: 'মার্চ');
  static const month04 = AppString('month.4', en: 'April', bn: 'এপ্রিল');
  static const month05 = AppString('month.5', en: 'May', bn: 'মে');
  static const month06 = AppString('month.6', en: 'June', bn: 'জুন');
  static const month07 = AppString('month.7', en: 'July', bn: 'জুলাই');
  static const month08 = AppString('month.8', en: 'August', bn: 'আগস্ট');
  static const month09 = AppString(
    'month.9',
    en: 'September',
    bn: 'সেপ্টেম্বর',
  );
  static const month10 = AppString('month.10', en: 'October', bn: 'অক্টোবর');
  static const month11 = AppString('month.11', en: 'November', bn: 'নভেম্বর');
  static const month12 = AppString('month.12', en: 'December', bn: 'ডিসেম্বর');

  /// The twelve month names, January first.
  static const List<AppString> months = [
    month01,
    month02,
    month03,
    month04,
    month05,
    month06,
    month07,
    month08,
    month09,
    month10,
    month11,
    month12,
  ];

  static const settingsWeekStart = AppString(
    'settings.weekStart',
    en: 'First day of the week',
    bn: 'সপ্তাহের প্রথম দিন',
  );
  static const settingsWeekStartDesc = AppString(
    'settings.weekStart.desc',
    en: 'Used by weekly budgets',
    bn: 'সাপ্তাহিক বাজেটে ব্যবহার হয়',
  );
  static const lockWelcome = AppString(
    'lock.welcome',
    en: 'Welcome back',
    bn: 'ফিরে আসার জন্য স্বাগতম',
  );
  static const lockEnterPin = AppString(
    'lock.enter',
    en: 'Enter your PIN to unlock',
    bn: 'খুলতে আপনার পিন দিন',
  );
  static const lockWrongPin = AppString(
    'lock.wrong',
    en: 'Wrong PIN. @left tries left.',
    bn: 'ভুল পিন। আর @left বার চেষ্টা করা যাবে।',
  );
  static const lockWait = AppString(
    'lock.wait',
    en: 'Too many wrong tries. Try again in @time.',
    bn: 'অনেকবার ভুল হয়েছে। @time পরে আবার চেষ্টা করুন।',
  );
  static const lockForgot = AppString(
    'lock.forgot',
    en: 'Forgot PIN?',
    bn: 'পিন ভুলে গেছেন?',
  );
  static const lockConfirmReason = AppString(
    'lock.confirmReason',
    en: 'Confirm it is you to set a new PIN',
    bn: 'নতুন পিন দিতে নিশ্চিত করুন যে এটা আপনি',
  );
  static const lockNotConfirmed = AppString(
    'lock.notConfirmed',
    en: 'Could not confirm it is you. Your PIN was not changed.',
    bn: 'আপনাকে নিশ্চিত করা যায়নি। পিন বদলানো হয়নি।',
  );
  static const lockChooseTitle = AppString(
    'lock.choose.title',
    en: 'Choose a PIN',
    bn: 'একটি পিন বাছুন',
  );
  static const lockChooseSub = AppString(
    'lock.choose.sub',
    en: '4 digits you will remember',
    bn: 'মনে রাখতে পারবেন এমন ৪টি সংখ্যা',
  );
  static const lockConfirmTitle = AppString(
    'lock.confirm.title',
    en: 'Enter it again',
    bn: 'আবার দিন',
  );
  static const lockConfirmSub = AppString(
    'lock.confirm.sub',
    en: 'Type the same PIN once more',
    bn: 'একই পিন আরেকবার লিখুন',
  );
  static const lockMismatch = AppString(
    'lock.mismatch',
    en: 'The two PINs were different. Try again.',
    bn: 'দুইটি পিন মেলেনি। আবার চেষ্টা করুন।',
  );
  static const lockCurrentTitle = AppString(
    'lock.current',
    en: 'Enter your current PIN',
    bn: 'আপনার বর্তমান পিন দিন',
  );
  static const lockDisableTitle = AppString(
    'lock.disable',
    en: 'Enter your PIN to turn the lock off',
    bn: 'লক বন্ধ করতে আপনার পিন দিন',
  );
  static const lockNeedPhoneLock = AppString(
    'lock.needPhoneLock',
    en: 'First set a screen lock on your phone. LifeOS uses it to reset your PIN if you forget it.',
    bn: 'আগে আপনার ফোনে স্ক্রিন লক দিন। পিন ভুলে গেলে লাইফওএস সেটি দিয়ে পিন রিসেট করে।',
  );
  static const lockIsOn = AppString(
    'lock.isOn',
    en: 'App lock is on',
    bn: 'অ্যাপ লক চালু হয়েছে',
  );
  static const lockIsOff = AppString(
    'lock.isOff',
    en: 'App lock is off',
    bn: 'অ্যাপ লক বন্ধ হয়েছে',
  );
  static const lockChanged = AppString(
    'lock.changed',
    en: 'PIN changed',
    bn: 'পিন বদলানো হয়েছে',
  );
  static const lockDigits = AppString(
    'lock.digits',
    en: '@count of 4 digits entered',
    bn: '৪টির মধ্যে @count টি সংখ্যা দেওয়া হয়েছে',
  );
  static const lockDelete = AppString(
    'lock.delete',
    en: 'Delete last digit',
    bn: 'শেষ সংখ্যা মুছুন',
  );
  static const settingsAppLock = AppString(
    'settings.appLock',
    en: 'App lock',
    bn: 'অ্যাপ লক',
  );
  static const settingsAppLockDesc = AppString(
    'settings.appLock.desc',
    en: 'Ask for a PIN when LifeOS opens',
    bn: 'লাইফওএস খোলার সময় পিন চাইবে',
  );
  static const settingsChangePin = AppString(
    'settings.changePin',
    en: 'Change PIN',
    bn: 'পিন বদলান',
  );
  static const settingsChangePinDesc = AppString(
    'settings.changePin.desc',
    en: 'Choose a new 4 digit PIN',
    bn: 'নতুন ৪ সংখ্যার পিন বাছুন',
  );
  static const settingsSecMoney = AppString(
    'settings.sec.money',
    en: 'Money',
    bn: 'টাকাপয়সা',
  );
  static const settingsSecLife = AppString(
    'settings.sec.life',
    en: 'Goals and documents',
    bn: 'লক্ষ্য ও নথি',
  );
  static const settingsSecAssistant = AppString(
    'settings.sec.assistant',
    en: 'Assistant',
    bn: 'সহকারী',
  );
  static const settingsSecApp = AppString(
    'settings.sec.app',
    en: 'App',
    bn: 'অ্যাপ',
  );
  static const pickWeekStart = AppString(
    'settings.weekStart.pick',
    en: 'Choose the first day of the week',
    bn: 'সপ্তাহের প্রথম দিন বেছে নিন',
  );
  static const dayMonday = AppString('day.monday', en: 'Monday', bn: 'সোমবার');
  static const dayTuesday = AppString(
    'day.tuesday',
    en: 'Tuesday',
    bn: 'মঙ্গলবার',
  );
  static const dayWednesday = AppString(
    'day.wednesday',
    en: 'Wednesday',
    bn: 'বুধবার',
  );
  static const dayThursday = AppString(
    'day.thursday',
    en: 'Thursday',
    bn: 'বৃহস্পতিবার',
  );
  static const dayFriday = AppString(
    'day.friday',
    en: 'Friday',
    bn: 'শুক্রবার',
  );
  static const daySaturday = AppString(
    'day.saturday',
    en: 'Saturday',
    bn: 'শনিবার',
  );
  static const daySunday = AppString('day.sunday', en: 'Sunday', bn: 'রবিবার');

  /// Weekday names, Monday first (index is `DateTime.weekday - 1`).
  static const List<AppString> weekdays = [
    dayMonday,
    dayTuesday,
    dayWednesday,
    dayThursday,
    dayFriday,
    daySaturday,
    daySunday,
  ];

  static const settingsBudgets = AppString(
    'settings.budgets',
    en: 'Budgets',
    bn: 'বাজেট',
  );
  static const settingsBudgetsDesc = AppString(
    'settings.budgets.desc',
    en: 'Monthly and weekly limits',
    bn: 'মাসিক ও সাপ্তাহিক সীমা',
  );
  static const budgetsTitle = AppString(
    'budgets.title',
    en: 'Budgets',
    bn: 'বাজেট',
  );
  static const segMonthly = AppString(
    'segment.monthly',
    en: 'Monthly',
    bn: 'মাসিক',
  );
  static const segWeekly = AppString(
    'segment.weekly',
    en: 'Weekly',
    bn: 'সাপ্তাহিক',
  );
  static const budgetTotalTitle = AppString(
    'budget.total',
    en: 'Total budget',
    bn: 'মোট বাজেট',
  );
  static const budgetAllSpending = AppString(
    'budget.allSpending',
    en: 'All spending',
    bn: 'সব খরচ',
  );
  static const budgetLeft = AppString(
    'budget.left',
    en: '@amount left',
    bn: '@amount বাকি',
  );
  static const budgetOver = AppString(
    'budget.over',
    en: '@amount over',
    bn: '@amount বেশি',
  );
  static const budgetPercentUsed = AppString(
    'budget.percent',
    en: '@percent% used',
    bn: '@percent% খরচ হয়েছে',
  );
  static const budgetDay = AppString(
    'budget.day',
    en: 'Day @day of @total',
    bn: 'দিন @day / @total',
  );
  static const budgetPace = AppString(
    'budget.pace',
    en: 'Day @day of @total · on pace for about @amount',
    bn: 'দিন @day / @total · এই হারে প্রায় @amount',
  );
  static const budgetsEmpty = AppString(
    'budgets.empty',
    en: 'No budgets yet. Set a limit to keep spending in check.',
    bn: 'এখনো কোনো বাজেট নেই। খরচ নিয়ন্ত্রণে রাখতে একটি সীমা ঠিক করুন।',
  );
  static const budgetsAdd = AppString(
    'budgets.add',
    en: 'Add budget',
    bn: 'বাজেট যোগ করুন',
  );
  static const budgetFormAdd = AppString(
    'budget.form.add',
    en: 'Add budget',
    bn: 'বাজেট যোগ করুন',
  );
  static const budgetFormEdit = AppString(
    'budget.form.edit',
    en: 'Edit budget',
    bn: 'বাজেট সম্পাদনা',
  );
  static const fieldBudgetFor = AppString(
    'budget.field.for',
    en: 'Budget for',
    bn: 'কীসের বাজেট',
  );
  static const fieldBudgetLimit = AppString(
    'budget.field.limit',
    en: 'Limit',
    bn: 'সীমা',
  );
  static const fieldBudgetPeriod = AppString(
    'budget.field.period',
    en: 'Repeats',
    bn: 'কখন নতুন হয়',
  );
  static const budgetPickFor = AppString(
    'budget.pick.for',
    en: 'Choose what the budget is for',
    bn: 'বাজেট কীসের জন্য বেছে নিন',
  );
  static const budgetDelete = AppString(
    'budget.delete',
    en: 'Delete budget',
    bn: 'বাজেট মুছুন',
  );
  static const budgetDeleteTitle = AppString(
    'budget.delete.title',
    en: 'Delete this budget?',
    bn: 'এই বাজেট মুছবেন?',
  );
  static const budgetDeleteBody = AppString(
    'budget.delete.body',
    en: 'Your transactions are not changed.',
    bn: 'আপনার লেনদেন বদলাবে না।',
  );
  static const budgetFixedNote = AppString(
    'budget.fixed.note',
    en: 'Only the limit can be changed. To change what it is for, make a new budget.',
    bn: 'শুধু সীমা বদলানো যায়। কীসের জন্য তা বদলাতে নতুন বাজেট বানান।',
  );
  static const moneyBudgetTitle = AppString(
    'money.budget.title',
    en: 'Budget',
    bn: 'বাজেট',
  );
  static const moneyBudgetSet = AppString(
    'money.budget.set',
    en: 'Set a budget',
    bn: 'বাজেট ঠিক করুন',
  );
  static const moneyBudgetSetDesc = AppString(
    'money.budget.setDesc',
    en: 'Keep your spending in check',
    bn: 'খরচ নিয়ন্ত্রণে রাখুন',
  );
  static const budgetAlertWarning = AppString(
    'budget.alert.warning',
    en: '@name: @percent% of the budget is used',
    bn: '@name: বাজেটের @percent% খরচ হয়ে গেছে',
  );
  static const budgetAlertOver = AppString(
    'budget.alert.over',
    en: '@name: budget reached (@spent of @limit)',
    bn: '@name: বাজেটের সীমায় পৌঁছেছে (@limit-এর মধ্যে @spent)',
  );

  static const reportsTitle = AppString(
    'reports.title',
    en: 'Reports',
    bn: 'রিপোর্ট',
  );
  static const reportsLinkDesc = AppString(
    'reports.link.desc',
    en: 'See where your money goes',
    bn: 'আপনার টাকা কোথায় যায় দেখুন',
  );
  static const segSpending = AppString(
    'segment.spending',
    en: 'Spending',
    bn: 'খরচ',
  );
  static const segSavings = AppString(
    'segment.savings',
    en: 'Savings',
    bn: 'জমা',
  );
  static const reportTotalSpent = AppString(
    'report.totalSpent',
    en: 'total spent',
    bn: 'মোট খরচ',
  );
  static const reportTotalIncome = AppString(
    'report.totalIncome',
    en: 'total income',
    bn: 'মোট আয়',
  );
  static const reportOther = AppString(
    'report.other',
    en: 'Other',
    bn: 'অন্যান্য',
  );
  static const reportNoData = AppString(
    'report.noData',
    en: 'No data for this month.',
    bn: 'এই মাসের কোনো তথ্য নেই।',
  );
  static const reportMonthlySpending = AppString(
    'report.monthly.spending',
    en: 'Monthly spending',
    bn: 'মাসিক খরচ',
  );
  static const reportMonthlyIncome = AppString(
    'report.monthly.income',
    en: 'Monthly income',
    bn: 'মাসিক আয়',
  );
  static const reportMonthlySavings = AppString(
    'report.monthly.savings',
    en: 'Monthly savings',
    bn: 'মাসিক জমা',
  );
  static const reportDeltaUp = AppString(
    'report.delta.up',
    en: '↑ @percent% vs @month',
    bn: '↑ @month-এর চেয়ে @percent% বেশি',
  );
  static const reportDeltaDown = AppString(
    'report.delta.down',
    en: '↓ @percent% vs @month',
    bn: '↓ @month-এর চেয়ে @percent% কম',
  );
  static const reportDeltaSame = AppString(
    'report.delta.same',
    en: 'Same as @month',
    bn: '@month-এর সমান',
  );
  static const reportSaved = AppString('report.saved', en: 'Saved', bn: 'জমা');
  static const reportKept = AppString(
    'report.kept',
    en: 'You kept @percent% of your income',
    bn: 'আয়ের @percent% আপনি জমিয়েছেন',
  );
  static const reportOverspent = AppString(
    'report.overspent',
    en: 'You spent more than you earned',
    bn: 'আয়ের চেয়ে বেশি খরচ হয়েছে',
  );
  static const reportDonutSemantics = AppString(
    'report.donut.semantics',
    en: '@kind: total @total. Biggest: @name, @percent%.',
    bn: '@kind: মোট @total। সবচেয়ে বড়: @name, @percent%।',
  );
  static const reportBarSemantics = AppString(
    'report.bar.semantics',
    en: '@title, last six months: @list',
    bn: '@title, গত ছয় মাস: @list',
  );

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
    en: '250 · Food · Today',
    bn: '২৫০ · খাবার · আজ',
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
    en: 'Reading 2 hours',
    bn: 'পড়া ২ ঘণ্টা',
  );
  static const demoTimeTitle = AppString(
    'demo.time.title',
    en: 'Reading',
    bn: 'পড়া',
  );
  static const demoTimeDetail = AppString(
    'demo.time.detail',
    en: 'A book · 2h',
    bn: 'একটি বই · ২ ঘণ্টা',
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
    AppModule.health =>
      Edition.medical ? moduleHealthDesc : moduleHealthDescPlay,
    AppModule.medicines => moduleMedicinesDesc,
  };

  // ---- Time log (F08) -----------------------------------------------------
  /// The unit words after a number: "5h" in English, "৫ ঘণ্টা" in Bengali
  /// (the number and the gap are put in front by `DurationText`).
  static const durUnitHour = AppString('dur.unit.hour', en: 'h', bn: 'ঘণ্টা');
  static const durUnitMinute = AppString(
    'dur.unit.minute',
    en: 'm',
    bn: 'মিনিট',
  );
  static const timeDayTotal = AppString(
    'time.dayTotal',
    en: 'Logged',
    bn: 'লগ করা হয়েছে',
  );
  static const timeWeekTotal = AppString(
    'time.weekTotal',
    en: 'This week',
    bn: 'এই সপ্তাহে',
  );
  static const timePrevDay = AppString(
    'time.prevDay',
    en: 'Previous day',
    bn: 'আগের দিন',
  );
  static const timeNextDay = AppString(
    'time.nextDay',
    en: 'Next day',
    bn: 'পরের দিন',
  );
  static const timeAddLabel = AppString(
    'time.add',
    en: 'Log time',
    bn: 'সময় লগ করুন',
  );
  static const timeEmptyDay = AppString(
    'time.emptyDay',
    en: 'Nothing logged for this day. Tap + to add what you worked on.',
    bn: 'এই দিনে কিছু লগ করা নেই। কী করেছেন যোগ করতে + চাপুন।',
  );
  static const timeFormAdd = AppString(
    'time.form.add',
    en: 'Log time',
    bn: 'সময় লগ করুন',
  );
  static const timeFormEdit = AppString(
    'time.form.edit',
    en: 'Change entry',
    bn: 'এন্ট্রি পরিবর্তন',
  );
  static const timeFieldDuration = AppString(
    'time.field.duration',
    en: 'How long',
    bn: 'কতক্ষণ',
  );
  static const timeHintDuration = AppString(
    'time.hint.duration',
    en: 'e.g. 1h 30m or 90 min',
    bn: 'যেমন ১ ঘণ্টা ৩০ মিনিট বা 1h 30m',
  );
  static const timeFieldTopic = AppString(
    'time.field.topic',
    en: 'Topic',
    bn: 'বিষয়',
  );
  static const timeHintTopic = AppString(
    'time.hint.topic',
    en: 'What it was about (optional)',
    bn: 'কী নিয়ে (ঐচ্ছিক)',
  );
  static const timeSuggestions = AppString(
    'time.suggestions',
    en: 'Used before',
    bn: 'আগে ব্যবহার করা',
  );
  static const timeNewCategory = AppString(
    'time.newCategory',
    en: 'New category',
    bn: 'নতুন ক্যাটেগরি',
  );
  static const timeNewCategoryTitle = AppString(
    'time.newCategory.title',
    en: 'Add a category',
    bn: 'ক্যাটেগরি যোগ করুন',
  );
  static const timeCategoryName = AppString(
    'time.category.name',
    en: 'Name',
    bn: 'নাম',
  );
  static const timeCatLearning = AppString(
    'time.cat.learning',
    en: 'Learning',
    bn: 'শেখা',
  );
  static const timeCatWork = AppString('time.cat.work', en: 'Work', bn: 'কাজ');
  static const timeCatHobby = AppString(
    'time.cat.hobby',
    en: 'Hobby',
    bn: 'শখ',
  );
  static const timeCatHousehold = AppString(
    'time.cat.household',
    en: 'Chores',
    bn: 'ঘরের কাজ',
  );

  /// Older built-in categories. New users no longer get them, but anyone who
  /// already has one keeps its name.
  static const timeCatCoding = AppString(
    'time.cat.coding',
    en: 'Coding',
    bn: 'কোডিং',
  );
  static const timeCatOfficeWork = AppString(
    'time.cat.officeWork',
    en: 'Office work',
    bn: 'অফিসের কাজ',
  );
  static const timeCatReading = AppString(
    'time.cat.reading',
    en: 'Reading',
    bn: 'পড়া',
  );
  static const timeCatSideProject = AppString(
    'time.cat.sideProject',
    en: 'Side project',
    bn: 'নিজের প্রজেক্ট',
  );
  static const timeCatOther = AppString(
    'time.cat.other',
    en: 'Other',
    bn: 'অন্যান্য',
  );
  static const timeErrDurationEmpty = AppString(
    'time.err.durationEmpty',
    en: 'Enter how long, like 1h 30m.',
    bn: 'কতক্ষণ লিখুন, যেমন ১ ঘণ্টা ৩০ মিনিট।',
  );
  static const timeErrDurationUnclear = AppString(
    'time.err.durationUnclear',
    en: 'Write it with h or m, like 1h 30m or 90 min.',
    bn: 'h বা m সহ লিখুন, যেমন 1h 30m বা ৯০ মিনিট।',
  );
  static const timeErrDurationShort = AppString(
    'time.err.durationShort',
    en: 'It must be at least 1 minute.',
    bn: 'কমপক্ষে ১ মিনিট হতে হবে।',
  );
  static const timeErrDurationLong = AppString(
    'time.err.durationLong',
    en: 'A day has only 24 hours.',
    bn: 'একদিনে মাত্র ২৪ ঘণ্টা।',
  );
  static const timeErrTopicLong = AppString(
    'time.err.topicLong',
    en: 'Use at most @max characters in the topic.',
    bn: 'বিষয়ে সর্বোচ্চ @max অক্ষর ব্যবহার করুন।',
  );
  static const timeErrNoteLong = AppString(
    'time.err.noteLong',
    en: 'Use at most @max characters in the note.',
    bn: 'নোটে সর্বোচ্চ @max অক্ষর ব্যবহার করুন।',
  );
  static const timeErrFuture = AppString(
    'time.err.future',
    en: 'You cannot log time for a future day.',
    bn: 'ভবিষ্যতের দিনের সময় লগ করা যায় না।',
  );
  static const timeErrCategory = AppString(
    'time.err.category',
    en: 'Choose a category.',
    bn: 'একটি ক্যাটেগরি বেছে নিন।',
  );
  static const timeErrNameEmpty = AppString(
    'time.err.nameEmpty',
    en: 'Enter a name.',
    bn: 'একটি নাম লিখুন।',
  );
  static const timeErrNameLong = AppString(
    'time.err.nameLong',
    en: 'Use at most @max characters in the name.',
    bn: 'নামে সর্বোচ্চ @max অক্ষর ব্যবহার করুন।',
  );
  static const timeErrNameTaken = AppString(
    'time.err.nameTaken',
    en: 'You already have a category with this name.',
    bn: 'এই নামে আপনার একটি ক্যাটেগরি আছে।',
  );
  static const timeMergeTitle = AppString(
    'time.merge.title',
    en: 'Same topic on this day',
    bn: 'এই দিনে একই বিষয়',
  );
  static const timeMergeBody = AppString(
    'time.merge.body',
    en: 'You already logged @topic (@time) under @category on this day. Add this to it, or keep it as a separate entry?',
    bn: 'এই দিনে @category-এ @topic (@time) আগেই লগ করেছেন। এটি তাতে যোগ করবেন, নাকি আলাদা এন্ট্রি রাখবেন?',
  );
  static const timeMergeAdd = AppString(
    'time.merge.add',
    en: 'Add to it',
    bn: 'তাতে যোগ করুন',
  );
  static const timeMergeSeparate = AppString(
    'time.merge.separate',
    en: 'Keep separate',
    bn: 'আলাদা রাখুন',
  );
  static const timeOverTitle = AppString(
    'time.over.title',
    en: 'More than 24 hours',
    bn: '২৪ ঘণ্টার বেশি',
  );
  static const timeOverBody = AppString(
    'time.over.body',
    en: 'This day would add up to @total, which is more than 24 hours. Save anyway?',
    bn: 'এই দিনের মোট হবে @total, যা ২৪ ঘণ্টার বেশি। তবুও সংরক্ষণ করবেন?',
  );
  static const timeOverSave = AppString(
    'time.over.save',
    en: 'Save anyway',
    bn: 'তবুও সংরক্ষণ',
  );
  static const timeOverBack = AppString(
    'time.over.back',
    en: 'Go back',
    bn: 'ফিরে যান',
  );
  static const timeDeleteTitle = AppString(
    'time.delete.title',
    en: 'Delete this entry?',
    bn: 'এই এন্ট্রি মুছবেন?',
  );
  static const timeDeleteBody = AppString(
    'time.delete.body',
    en: 'It will be removed from your time log.',
    bn: 'এটি আপনার সময়ের লগ থেকে মুছে যাবে।',
  );
  static const timeDelete = AppString(
    'time.delete',
    en: 'Delete entry',
    bn: 'এন্ট্রি মুছুন',
  );

  // ---- Time reports (F09) -------------------------------------------------
  static const timeReportsTitle = AppString(
    'time.reports.title',
    en: 'Time reports',
    bn: 'সময়ের রিপোর্ট',
  );
  static const timeReportsLinkDesc = AppString(
    'time.reports.linkDesc',
    en: 'See where your time goes',
    bn: 'আপনার সময় কোথায় যায় দেখুন',
  );
  static const timeReportsPrevWeek = AppString(
    'time.reports.prevWeek',
    en: 'Previous week',
    bn: 'আগের সপ্তাহ',
  );
  static const timeReportsNextWeek = AppString(
    'time.reports.nextWeek',
    en: 'Next week',
    bn: 'পরের সপ্তাহ',
  );
  static const timeReportsWeekTotal = AppString(
    'time.reports.weekTotal',
    en: 'Week total',
    bn: 'সপ্তাহের মোট',
  );
  static const timeReportsDeltaUp = AppString(
    'time.reports.deltaUp',
    en: '↑ @percent% vs last week',
    bn: '↑ গত সপ্তাহের চেয়ে @percent% বেশি',
  );
  static const timeReportsDeltaDown = AppString(
    'time.reports.deltaDown',
    en: '↓ @percent% vs last week',
    bn: '↓ গত সপ্তাহের চেয়ে @percent% কম',
  );
  static const timeReportsDeltaSame = AppString(
    'time.reports.deltaSame',
    en: 'Same as last week',
    bn: 'গত সপ্তাহের মতোই',
  );
  static const timeReportsByDay = AppString(
    'time.reports.byDay',
    en: 'Time by day',
    bn: 'দিন অনুযায়ী সময়',
  );
  static const timeReportsByCategory = AppString(
    'time.reports.byCategory',
    en: 'By category and topic',
    bn: 'ক্যাটেগরি ও বিষয় অনুযায়ী',
  );
  static const timeReportsNoTopic = AppString(
    'time.reports.noTopic',
    en: 'No topic',
    bn: 'বিষয় নেই',
  );
  static const timeReportsEmpty = AppString(
    'time.reports.empty',
    en: 'Nothing logged in this week.',
    bn: 'এই সপ্তাহে কিছু লগ করা নেই।',
  );
  static const timeReportsChartSemantics = AppString(
    'time.reports.chartSemantics',
    en: 'Time by day: @days. Most: @best.',
    bn: 'দিন অনুযায়ী সময়: @days। সবচেয়ে বেশি: @best।',
  );
  static const timeReportsCategorySemantics = AppString(
    'time.reports.categorySemantics',
    en: '@category: @time, @percent%',
    bn: '@category: @time, শতকরা @percent ভাগ',
  );
  static const timeGoalTitle = AppString(
    'time.goal.title',
    en: 'Weekly learning goal',
    bn: 'সাপ্তাহিক শেখার লক্ষ্য',
  );
  static const timeGoalSet = AppString(
    'time.goal.set',
    en: 'Set a weekly goal',
    bn: 'সাপ্তাহিক লক্ষ্য ঠিক করুন',
  );
  static const timeGoalSetDesc = AppString(
    'time.goal.setDesc',
    en: 'How long do you want to learn each week?',
    bn: 'প্রতি সপ্তাহে কতক্ষণ শিখতে চান?',
  );
  static const timeGoalProgress = AppString(
    'time.goal.progress',
    en: '@done of @goal · @percent%',
    bn: '@goal-এর মধ্যে @done · @percent%',
  );
  static const timeGoalLeft = AppString(
    'time.goal.left',
    en: '@time left',
    bn: 'আর @time বাকি',
  );
  static const timeGoalMet = AppString(
    'time.goal.met',
    en: 'Goal reached',
    bn: 'লক্ষ্য পূরণ হয়েছে',
  );
  static const timeGoalField = AppString(
    'time.goal.field',
    en: 'Time per week',
    bn: 'সপ্তাহে কত সময়',
  );
  static const timeGoalHint = AppString(
    'time.goal.hint',
    en: 'e.g. 10h',
    bn: 'যেমন 10h',
  );
  static const timeGoalRemove = AppString(
    'time.goal.remove',
    en: 'Remove goal',
    bn: 'লক্ষ্য মুছুন',
  );
  static const timeGoalErrTooLong = AppString(
    'time.goal.errTooLong',
    en: 'A week has only 168 hours.',
    bn: 'এক সপ্তাহে মাত্র ১৬৮ ঘণ্টা।',
  );
  static const dayShortSat = AppString('day.short.sat', en: 'Sat', bn: 'শনি');
  static const dayShortSun = AppString('day.short.sun', en: 'Sun', bn: 'রবি');
  static const dayShortMon = AppString('day.short.mon', en: 'Mon', bn: 'সোম');
  static const dayShortTue = AppString('day.short.tue', en: 'Tue', bn: 'মঙ্গল');
  static const dayShortWed = AppString('day.short.wed', en: 'Wed', bn: 'বুধ');
  static const dayShortThu = AppString('day.short.thu', en: 'Thu', bn: 'বৃহ');
  static const dayShortFri = AppString('day.short.fri', en: 'Fri', bn: 'শুক্র');

  /// Short weekday names, Monday first (index is `DateTime.weekday - 1`).
  static const List<AppString> weekdaysShort = [
    dayShortMon,
    dayShortTue,
    dayShortWed,
    dayShortThu,
    dayShortFri,
    dayShortSat,
    dayShortSun,
  ];

  // ---- Health records (F10) -----------------------------------------------
  static const healthKindBp = AppString(
    'health.kind.bp',
    en: 'Blood pressure',
    bn: 'রক্তচাপ',
  );
  static const healthKindGlucose = AppString(
    'health.kind.glucose',
    en: 'Blood sugar',
    bn: 'রক্তে শর্করা',
  );
  static const healthKindWeight = AppString(
    'health.kind.weight',
    en: 'Weight',
    bn: 'ওজন',
  );
  static const healthKindHeight = AppString(
    'health.kind.height',
    en: 'Height',
    bn: 'উচ্চতা',
  );
  static const healthKindHeartRate = AppString(
    'health.kind.heartRate',
    en: 'Heart rate',
    bn: 'হৃৎস্পন্দন',
  );
  static const healthKindSleep = AppString(
    'health.kind.sleep',
    en: 'Sleep',
    bn: 'ঘুম',
  );
  static const healthKindExercise = AppString(
    'health.kind.exercise',
    en: 'Exercise',
    bn: 'ব্যায়াম',
  );
  static const healthLatest = AppString(
    'health.latest',
    en: 'Latest',
    bn: 'সর্বশেষ',
  );
  static const healthRecent = AppString(
    'health.recent',
    en: 'Recent records',
    bn: 'সাম্প্রতিক রেকর্ড',
  );
  static const healthEmpty = AppString(
    'health.empty',
    en: 'No records yet. Tap + to add your first measurement.',
    bn: 'এখনো কোনো রেকর্ড নেই। প্রথম মাপ যোগ করতে + চাপুন।',
  );
  static const healthAddLabel = AppString(
    'health.add',
    en: 'Add health record',
    bn: 'স্বাস্থ্য রেকর্ড যোগ করুন',
  );
  static const healthPickKind = AppString(
    'health.pickKind',
    en: 'What did you measure?',
    bn: 'কী মাপলেন?',
  );
  static const healthNotYet = AppString(
    'health.notYet',
    en: 'Not recorded yet',
    bn: 'এখনো লেখা হয়নি',
  );
  static const healthBmi = AppString(
    'health.bmi',
    en: 'BMI @value',
    bn: 'বিএমআই @value',
  );
  static const healthEstimate = AppString(
    'health.estimate',
    en: 'about @kcal kcal (estimated)',
    bn: 'প্রায় @kcal কিলোক্যালরি (আন্দাজ)',
  );
  static const healthNotice = AppString(
    'health.notice',
    en: 'LifeOS keeps your records and shows trends. It does not give medical advice.',
    bn: 'LifeOS আপনার রেকর্ড রাখে ও প্রবণতা দেখায়। এটি চিকিৎসা পরামর্শ দেয় না।',
  );
  static const healthFormAdd = AppString(
    'health.form.add',
    en: 'Add @kind',
    bn: '@kind যোগ করুন',
  );
  static const healthFormEdit = AppString(
    'health.form.edit',
    en: 'Change @kind',
    bn: '@kind পরিবর্তন',
  );
  static const healthFieldSystolic = AppString(
    'health.field.systolic',
    en: 'Top number (systolic)',
    bn: 'উপরের সংখ্যা (সিস্টোলিক)',
  );
  static const healthFieldDiastolic = AppString(
    'health.field.diastolic',
    en: 'Bottom number (diastolic)',
    bn: 'নিচের সংখ্যা (ডায়াস্টোলিক)',
  );
  static const healthFieldPulse = AppString(
    'health.field.pulse',
    en: 'Pulse (optional)',
    bn: 'নাড়ির গতি (ঐচ্ছিক)',
  );
  static const healthFieldGlucose = AppString(
    'health.field.glucose',
    en: 'Blood sugar value',
    bn: 'রক্তে শর্করার মান',
  );
  static const healthFieldUnit = AppString(
    'health.field.unit',
    en: 'Unit',
    bn: 'একক',
  );
  static const healthFieldContext = AppString(
    'health.field.context',
    en: 'When was it measured?',
    bn: 'কখন মাপা হয়েছে?',
  );
  static const healthCtxFasting = AppString(
    'health.ctx.fasting',
    en: 'Fasting',
    bn: 'খালি পেটে',
  );
  static const healthCtxPostMeal = AppString(
    'health.ctx.postMeal',
    en: 'After a meal',
    bn: 'খাবারের পরে',
  );
  static const healthCtxRandom = AppString(
    'health.ctx.random',
    en: 'Any time',
    bn: 'যেকোনো সময়',
  );
  static const healthFieldWeight = AppString(
    'health.field.weight',
    en: 'Weight (kg)',
    bn: 'ওজন (kg)',
  );
  static const healthFieldHeight = AppString(
    'health.field.height',
    en: 'Height (cm)',
    bn: 'উচ্চতা (cm)',
  );
  static const healthFieldHeartRate = AppString(
    'health.field.heartRate',
    en: 'Beats per minute',
    bn: 'প্রতি মিনিটে স্পন্দন',
  );
  static const healthFieldTime = AppString(
    'health.field.time',
    en: 'Time',
    bn: 'সময়',
  );
  static const healthFieldBed = AppString(
    'health.field.bed',
    en: 'Went to bed',
    bn: 'ঘুমাতে গেছেন',
  );
  static const healthFieldWake = AppString(
    'health.field.wake',
    en: 'Woke up',
    bn: 'ঘুম ভেঙেছে',
  );
  static const healthFieldQuality = AppString(
    'health.field.quality',
    en: 'Sleep quality (optional)',
    bn: 'ঘুমের মান (ঐচ্ছিক)',
  );
  static const healthFieldActivity = AppString(
    'health.field.activity',
    en: 'Activity',
    bn: 'কার্যকলাপ',
  );
  static const healthActWalking = AppString(
    'health.act.walking',
    en: 'Walking',
    bn: 'হাঁটা',
  );
  static const healthActRunning = AppString(
    'health.act.running',
    en: 'Running',
    bn: 'দৌড়',
  );
  static const healthActCycling = AppString(
    'health.act.cycling',
    en: 'Cycling',
    bn: 'সাইকেল',
  );
  static const healthActSwimming = AppString(
    'health.act.swimming',
    en: 'Swimming',
    bn: 'সাঁতার',
  );
  static const healthActGym = AppString('health.act.gym', en: 'Gym', bn: 'জিম');
  static const healthActYoga = AppString(
    'health.act.yoga',
    en: 'Yoga',
    bn: 'যোগব্যায়াম',
  );
  static const healthActOther = AppString(
    'health.act.other',
    en: 'Other',
    bn: 'অন্যান্য',
  );
  static const healthFieldIntensity = AppString(
    'health.field.intensity',
    en: 'How hard was it?',
    bn: 'কতটা পরিশ্রম হয়েছে?',
  );
  static const healthIntLight = AppString(
    'health.int.light',
    en: 'Light',
    bn: 'হালকা',
  );
  static const healthIntModerate = AppString(
    'health.int.moderate',
    en: 'Moderate',
    bn: 'মাঝারি',
  );
  static const healthIntVigorous = AppString(
    'health.int.vigorous',
    en: 'Hard',
    bn: 'কঠিন',
  );
  static const healthFieldDistance = AppString(
    'health.field.distance',
    en: 'Distance in km (optional)',
    bn: 'দূরত্ব কিমিতে (ঐচ্ছিক)',
  );
  static const healthFieldCalories = AppString(
    'health.field.calories',
    en: 'Calories (optional)',
    bn: 'ক্যালরি (ঐচ্ছিক)',
  );
  static const healthHintCalories = AppString(
    'health.hint.calories',
    en: 'Leave empty and we will estimate',
    bn: 'ফাঁকা রাখলে আমরা আন্দাজ করব',
  );
  static const healthErrNumber = AppString(
    'health.err.number',
    en: 'Enter a number.',
    bn: 'একটি সংখ্যা লিখুন।',
  );
  static const healthErrRange = AppString(
    'health.err.range',
    en: 'That does not look right. Please check the number.',
    bn: 'সংখ্যাটি ঠিক মনে হচ্ছে না। আবার দেখে নিন।',
  );
  static const healthErrBpOrder = AppString(
    'health.err.bpOrder',
    en: 'The top number must be bigger than the bottom one.',
    bn: 'উপরের সংখ্যা নিচেরটির চেয়ে বড় হতে হবে।',
  );
  static const healthErrSleepSame = AppString(
    'health.err.sleepSame',
    en: 'Bedtime and wake-up time cannot be the same.',
    bn: 'ঘুমাতে যাওয়া ও ঘুম ভাঙার সময় এক হতে পারে না।',
  );
  static const healthErrFuture = AppString(
    'health.err.future',
    en: 'This time has not come yet.',
    bn: 'এই সময় এখনো আসেনি।',
  );
  static const healthDeleteTitle = AppString(
    'health.delete.title',
    en: 'Delete this record?',
    bn: 'এই রেকর্ড মুছবেন?',
  );
  static const healthDeleteBody = AppString(
    'health.delete.body',
    en: 'It will be removed from your health log.',
    bn: 'এটি আপনার স্বাস্থ্যের খাতা থেকে মুছে যাবে।',
  );
  static const healthDelete = AppString(
    'health.delete',
    en: 'Delete record',
    bn: 'রেকর্ড মুছুন',
  );

  // ---- Health charts (F12) ------------------------------------------------
  static const healthChartsTitle = AppString(
    'health.charts.title',
    en: 'Health charts',
    bn: 'স্বাস্থ্যের চার্ট',
  );
  static const healthChartsLinkDesc = AppString(
    'health.charts.linkDesc',
    en: 'See your trends over time',
    bn: 'সময়ের সাথে আপনার প্রবণতা দেখুন',
  );
  static const healthRangeWeek = AppString(
    'health.range.week',
    en: '7 days',
    bn: '৭ দিন',
  );
  static const healthRangeMonth = AppString(
    'health.range.month',
    en: '30 days',
    bn: '৩০ দিন',
  );
  static const healthRangeQuarter = AppString(
    'health.range.quarter',
    en: '90 days',
    bn: '৯০ দিন',
  );
  static const healthRangeYear = AppString(
    'health.range.year',
    en: '1 year',
    bn: '১ বছর',
  );
  static const healthChartsEmpty = AppString(
    'health.charts.empty',
    en: 'No records in this period yet.',
    bn: 'এই সময়ে এখনো কোনো রেকর্ড নেই।',
  );
  static const healthStatAverage = AppString(
    'health.stat.average',
    en: 'Average',
    bn: 'গড়',
  );
  static const healthStatLowest = AppString(
    'health.stat.lowest',
    en: 'Lowest',
    bn: 'সর্বনিম্ন',
  );
  static const healthStatHighest = AppString(
    'health.stat.highest',
    en: 'Highest',
    bn: 'সর্বোচ্চ',
  );
  static const healthStatCount = AppString(
    'health.stat.count',
    en: 'Records',
    bn: 'রেকর্ড',
  );
  static const healthLegendTop = AppString(
    'health.legend.top',
    en: 'Top number',
    bn: 'উপরের সংখ্যা',
  );
  static const healthLegendBottom = AppString(
    'health.legend.bottom',
    en: 'Bottom number',
    bn: 'নিচের সংখ্যা',
  );
  static const healthChartSemantics = AppString(
    'health.chart.semantics',
    en: '@kind, @range: @count records. Latest @latest, average @average, lowest @low, highest @high.',
    bn: '@kind, @range: @count টি রেকর্ড। সর্বশেষ @latest, গড় @average, সর্বনিম্ন @low, সর্বোচ্চ @high।',
  );

  // ---- Food log (F22) -----------------------------------------------------
  static const foodTitle = AppString(
    'food.title',
    en: 'Food log',
    bn: 'খাবারের খাতা',
  );
  static const foodLinkDesc = AppString(
    'food.linkDesc',
    en: 'Write down what you eat',
    bn: 'কী খেলেন লিখে রাখুন',
  );
  static const foodAddLabel = AppString(
    'food.add',
    en: 'Add meal',
    bn: 'খাবার যোগ করুন',
  );
  static const foodEmpty = AppString(
    'food.empty',
    en: 'No meals logged yet. Tap + to add what you ate.',
    bn: 'এখনো কোনো খাবার লেখা হয়নি। কী খেলেন যোগ করতে + চাপুন।',
  );
  static const foodFormAdd = AppString(
    'food.form.add',
    en: 'Add meal',
    bn: 'খাবার যোগ করুন',
  );
  static const foodFormEdit = AppString(
    'food.form.edit',
    en: 'Change meal',
    bn: 'খাবার পরিবর্তন',
  );
  static const foodFieldType = AppString(
    'food.field.type',
    en: 'Which meal?',
    bn: 'কোন বেলা?',
  );
  static const foodBreakfast = AppString(
    'food.type.breakfast',
    en: 'Breakfast',
    bn: 'সকালের নাস্তা',
  );
  static const foodLunch = AppString(
    'food.type.lunch',
    en: 'Lunch',
    bn: 'দুপুরের খাবার',
  );
  static const foodDinner = AppString(
    'food.type.dinner',
    en: 'Dinner',
    bn: 'রাতের খাবার',
  );
  static const foodSnack = AppString(
    'food.type.snack',
    en: 'Snack',
    bn: 'হালকা খাবার',
  );
  static const foodFieldAmount = AppString(
    'food.field.amount',
    en: 'How much?',
    bn: 'কতটা খেলেন?',
  );
  static const foodLittle = AppString(
    'food.amount.little',
    en: 'A little',
    bn: 'অল্প',
  );
  static const foodNormal = AppString(
    'food.amount.normal',
    en: 'Normal',
    bn: 'স্বাভাবিক',
  );
  static const foodMuch = AppString(
    'food.amount.much',
    en: 'A lot',
    bn: 'বেশি',
  );
  static const foodFieldItems = AppString(
    'food.field.items',
    en: 'What did you eat?',
    bn: 'কী কী খেলেন?',
  );
  static const foodHintSearch = AppString(
    'food.hint.search',
    en: 'Search or type a food',
    bn: 'খাবার খুঁজুন বা লিখুন',
  );
  static const foodAddTyped = AppString(
    'food.addTyped',
    en: 'Add "@name"',
    bn: '"@name" যোগ করুন',
  );
  static const foodNoItems = AppString(
    'food.noItems',
    en: 'Add at least one food.',
    bn: 'কমপক্ষে একটি খাবার যোগ করুন।',
  );
  static const foodTooMany = AppString(
    'food.tooMany',
    en: 'At most 20 foods in one meal.',
    bn: 'এক বেলায় সর্বোচ্চ ২০টি খাবার।',
  );
  static const foodNameLong = AppString(
    'food.nameLong',
    en: 'A food name can have at most @max characters.',
    bn: 'খাবারের নামে সর্বোচ্চ @max অক্ষর।',
  );
  static const foodRemoveItem = AppString(
    'food.removeItem',
    en: 'Remove @name',
    bn: '@name বাদ দিন',
  );
  static const foodYourFoods = AppString(
    'food.yourFoods',
    en: 'Your foods',
    bn: 'আপনার খাবার',
  );
  static const foodDeleteTitle = AppString(
    'food.delete.title',
    en: 'Delete this meal?',
    bn: 'এই খাবার মুছবেন?',
  );
  static const foodDeleteBody = AppString(
    'food.delete.body',
    en: 'It will be removed from your food log.',
    bn: 'এটি আপনার খাবারের খাতা থেকে মুছে যাবে।',
  );
  static const foodDelete = AppString(
    'food.delete',
    en: 'Delete meal',
    bn: 'খাবার মুছুন',
  );
  static const foodTagHighSalt = AppString(
    'food.tag.highSalt',
    en: 'Salty',
    bn: 'লবণাক্ত',
  );
  static const foodTagHighSugar = AppString(
    'food.tag.highSugar',
    en: 'Sweet',
    bn: 'মিষ্টি',
  );
  static const foodTagHighCarb = AppString(
    'food.tag.highCarb',
    en: 'Starchy',
    bn: 'শর্করাজাতীয়',
  );
  static const foodTagFried = AppString(
    'food.tag.fried',
    en: 'Fried',
    bn: 'ভাজা',
  );
  static const foodTagRedMeat = AppString(
    'food.tag.redMeat',
    en: 'Red meat',
    bn: 'লাল মাংস',
  );
  static const foodTagCaffeine = AppString(
    'food.tag.caffeine',
    en: 'Caffeine',
    bn: 'ক্যাফেইন',
  );
  static const foodTagSpicy = AppString(
    'food.tag.spicy',
    en: 'Spicy',
    bn: 'ঝাল',
  );
  static const foodTagDairy = AppString(
    'food.tag.dairy',
    en: 'Dairy',
    bn: 'দুগ্ধজাত',
  );

  // ---- Medicines (F11) ----------------------------------------------------
  static const medTitle = AppString('med.title', en: 'Medicines', bn: 'ওষুধ');
  static const medLinkDesc = AppString(
    'med.linkDesc',
    en: 'Doses, reminders and how regularly you take them',
    bn: 'ডোজ, রিমাইন্ডার ও নিয়মিত খাওয়ার হার',
  );
  static const medAddLabel = AppString(
    'med.add',
    en: 'Add medicine',
    bn: 'ওষুধ যোগ করুন',
  );
  static const medToday = AppString('med.today', en: 'Today', bn: 'আজ');
  static const medNone = AppString(
    'med.none',
    en: 'No medicines yet. Tap + to add one.',
    bn: 'এখনো কোনো ওষুধ নেই। যোগ করতে + চাপুন।',
  );
  static const medNothingToday = AppString(
    'med.nothingToday',
    en: 'Nothing to take today.',
    bn: 'আজ কিছু খাওয়ার নেই।',
  );
  static const medMine = AppString(
    'med.mine',
    en: 'My medicines',
    bn: 'আমার ওষুধ',
  );
  static const medTaken = AppString('med.taken', en: 'Taken', bn: 'খেয়েছি');
  static const medSkip = AppString('med.skip', en: 'Skip', bn: 'বাদ দিলাম');
  static const medUndo = AppString('med.undo', en: 'Undo', bn: 'ফিরিয়ে নিন');
  static const medStateUpcoming = AppString(
    'med.state.upcoming',
    en: 'Later',
    bn: 'পরে',
  );
  static const medStateDue = AppString(
    'med.state.due',
    en: 'Time to take it',
    bn: 'এখন খাওয়ার সময়',
  );
  static const medStateTaken = AppString(
    'med.state.taken',
    en: 'Taken',
    bn: 'খাওয়া হয়েছে',
  );
  static const medStateSkipped = AppString(
    'med.state.skipped',
    en: 'Skipped',
    bn: 'বাদ দেওয়া হয়েছে',
  );
  static const medStateMissed = AppString(
    'med.state.missed',
    en: 'Missed',
    bn: 'মিস হয়েছে',
  );
  static const medFoodAny = AppString(
    'med.food.any',
    en: 'Any time',
    bn: 'যেকোনো সময়',
  );
  static const medFoodBefore = AppString(
    'med.food.before',
    en: 'Before food',
    bn: 'খাবারের আগে',
  );
  static const medFoodAfter = AppString(
    'med.food.after',
    en: 'After food',
    bn: 'খাবারের পরে',
  );
  static const medAdherence = AppString(
    'med.adherence',
    en: 'Last 30 days',
    bn: 'গত ৩০ দিন',
  );
  static const medAdherenceValue = AppString(
    'med.adherenceValue',
    en: '@percent% taken',
    bn: '@percent% খাওয়া হয়েছে',
  );
  static const medAdherenceDetail = AppString(
    'med.adherenceDetail',
    en: '@taken taken · @skipped skipped · @missed missed',
    bn: '@taken খেয়েছি · @skipped বাদ · @missed মিস',
  );
  static const medAdherenceNone = AppString(
    'med.adherenceNone',
    en: 'Not enough yet to show.',
    bn: 'দেখানোর মতো যথেষ্ট তথ্য এখনো নেই।',
  );
  static const medFormAdd = AppString(
    'med.form.add',
    en: 'Add medicine',
    bn: 'ওষুধ যোগ করুন',
  );
  static const medFormEdit = AppString(
    'med.form.edit',
    en: 'Change medicine',
    bn: 'ওষুধ পরিবর্তন',
  );
  static const medFieldName = AppString(
    'med.field.name',
    en: 'Medicine name',
    bn: 'ওষুধের নাম',
  );
  static const medFieldDose = AppString(
    'med.field.dose',
    en: 'Dose (optional)',
    bn: 'পরিমাণ (ঐচ্ছিক)',
  );
  static const medHintDose = AppString(
    'med.hint.dose',
    en: 'e.g. 1 tablet',
    bn: 'যেমন ১টি ট্যাবলেট',
  );
  static const medFieldTimes = AppString(
    'med.field.times',
    en: 'When do you take it?',
    bn: 'কখন খান?',
  );
  static const medMorning = AppString(
    'med.time.morning',
    en: 'Morning',
    bn: 'সকাল',
  );
  static const medNoon = AppString('med.time.noon', en: 'Noon', bn: 'দুপুর');
  static const medNight = AppString('med.time.night', en: 'Night', bn: 'রাত');
  static const medAddTime = AppString(
    'med.addTime',
    en: 'Add a time',
    bn: 'সময় যোগ করুন',
  );
  static const medFieldFood = AppString(
    'med.field.food',
    en: 'With food?',
    bn: 'খাবারের সাথে?',
  );
  static const medFieldStart = AppString(
    'med.field.start',
    en: 'First day',
    bn: 'প্রথম দিন',
  );
  static const medFieldDays = AppString(
    'med.field.days',
    en: 'For how many days? (optional)',
    bn: 'কত দিন খাবেন? (ঐচ্ছিক)',
  );
  static const medHintDays = AppString(
    'med.hint.days',
    en: 'e.g. 30, empty means ongoing',
    bn: 'যেমন ৩০; ফাঁকা মানে চলবে',
  );
  static const medFieldRemind = AppString(
    'med.field.remind',
    en: 'Remind me',
    bn: 'আমাকে মনে করিয়ে দিন',
  );
  static const medRemindOnNote = AppString(
    'med.remindNote',
    en: 'The phone may show a reminder a few minutes late.',
    bn: 'ফোন রিমাইন্ডার কয়েক মিনিট দেরিতে দেখাতে পারে।',
  );
  static const medRemindDenied = AppString(
    'med.remindDenied',
    en: 'Notifications are off for LifeOS, so reminders cannot be shown. You can turn them on in the phone\'s settings.',
    bn: 'LifeOS-এর নোটিফিকেশন বন্ধ, তাই রিমাইন্ডার দেখানো যাচ্ছে না। ফোনের সেটিংসে চালু করতে পারেন।',
  );
  static const medErrName = AppString(
    'med.err.name',
    en: 'Enter the medicine\'s name.',
    bn: 'ওষুধের নাম লিখুন।',
  );
  static const medErrNameLong = AppString(
    'med.err.nameLong',
    en: 'The name can have at most @max characters.',
    bn: 'নামে সর্বোচ্চ @max অক্ষর।',
  );
  static const medErrDoseLong = AppString(
    'med.err.doseLong',
    en: 'The dose can have at most @max characters.',
    bn: 'পরিমাণে সর্বোচ্চ @max অক্ষর।',
  );
  static const medErrNoTimes = AppString(
    'med.err.noTimes',
    en: 'Choose at least one time.',
    bn: 'কমপক্ষে একটি সময় বেছে নিন।',
  );
  static const medErrTooMany = AppString(
    'med.err.tooMany',
    en: 'At most 6 times a day.',
    bn: 'দিনে সর্বোচ্চ ৬টি সময়।',
  );
  static const medErrDays = AppString(
    'med.err.days',
    en: 'Enter a whole number of days, 1 or more.',
    bn: 'দিনের সংখ্যা পূর্ণসংখ্যায় লিখুন, ১ বা বেশি।',
  );
  static const medStop = AppString(
    'med.stop',
    en: 'Stop this medicine',
    bn: 'এই ওষুধ বন্ধ করুন',
  );
  static const medStopTitle = AppString(
    'med.stop.title',
    en: 'Stop this medicine?',
    bn: 'এই ওষুধ বন্ধ করবেন?',
  );
  static const medStopBody = AppString(
    'med.stop.body',
    en: 'It will not be planned from today. What you recorded before stays.',
    bn: 'আজ থেকে এটি আর থাকবে না। আগে যা লিখেছেন তা থাকবে।',
  );
  static const medReminderTitle = AppString(
    'med.reminder.title',
    en: 'Time for your medicine',
    bn: 'ওষুধ খাওয়ার সময়',
  );
  static const medChannelName = AppString(
    'med.channel.name',
    en: 'Medicine reminders',
    bn: 'ওষুধের রিমাইন্ডার',
  );
  static const medChannelDesc = AppString(
    'med.channel.desc',
    en: 'Reminders to take your medicine',
    bn: 'ওষুধ খাওয়ার রিমাইন্ডার',
  );
  static const medEnds = AppString(
    'med.ends',
    en: 'Until @date',
    bn: '@date পর্যন্ত',
  );
  static const medSummaryToday = AppString(
    'med.summaryToday',
    en: '@done of @total taken today',
    bn: 'আজ @total-এর মধ্যে @done খাওয়া হয়েছে',
  );

  // ---- Home dashboard (F13) -----------------------------------------------
  static const homeBriefTitle = AppString(
    'home.brief.title',
    en: 'Today\'s AI summary',
    bn: 'আজকের এআই সারাংশ',
  );
  static const homeHeadlineEmpty = AppString(
    'home.head.empty',
    en: 'Add your first expense or time, and your day will show here.',
    bn: 'প্রথম খরচ বা সময় যোগ করুন, আপনার দিন এখানে দেখা যাবে।',
  );
  static const homeHeadlineOver = AppString(
    'home.head.over',
    en: 'You have passed your budget.',
    bn: 'আপনি বাজেট পার করেছেন।',
  );
  static const homeHeadlineMayOver = AppString(
    'home.head.mayOver',
    en: 'You are within budget now, but at this pace you may go over.',
    bn: 'এখন বাজেটের ভেতরে আছেন, তবে এই গতিতে বাজেট ছাড়াতে পারে।',
  );
  static const homeHeadlineWithin = AppString(
    'home.head.within',
    en: 'You are within your budget.',
    bn: 'আপনি বাজেটের ভেতরে আছেন।',
  );
  static const homeHeadlineNothing = AppString(
    'home.head.nothing',
    en: 'Nothing spent today.',
    bn: 'আজ কোনো খরচ হয়নি।',
  );
  static const homeHeadlineDay = AppString(
    'home.head.day',
    en: 'Here is your day so far.',
    bn: 'আজ এখন পর্যন্ত আপনার দিন।',
  );
  static const homeBriefSpent = AppString(
    'home.brief.spent',
    en: 'Spent today @amount',
    bn: 'আজ খরচ @amount',
  );
  static const homeBriefLogged = AppString(
    'home.brief.logged',
    en: 'time @duration',
    bn: 'সময় @duration',
  );
  static const homeBriefExercise = AppString(
    'home.brief.exercise',
    en: 'exercise @duration',
    bn: 'ব্যায়াম @duration',
  );
  static const homeBriefForecast = AppString(
    'home.brief.forecast',
    en: 'At this pace, this month\'s spending may reach about @amount.',
    bn: 'এই গতিতে মাস শেষে খরচ প্রায় @amount হতে পারে।',
  );
  static const homeBriefNeedMore = AppString(
    'home.brief.needMore',
    en: 'A few more days of records will give a better forecast.',
    bn: 'আরও কয়েক দিনের রেকর্ড হলে ভালো পূর্বাভাস দেওয়া যাবে।',
  );
  static const homeChipWhy = AppString(
    'home.chip.why',
    en: 'Why this forecast?',
    bn: 'কেন এমন হবে?',
  );
  static const homeChipWhere = AppString(
    'home.chip.where',
    en: 'Where is it going?',
    bn: 'কোথায় যাচ্ছে?',
  );
  static const homeChipWeek = AppString(
    'home.chip.week',
    en: 'This week',
    bn: 'এই সপ্তাহ',
  );
  static const homeAskWhy = AppString(
    'home.ask.why',
    en: 'How much will I spend by month end?',
    bn: 'মাস শেষে কত খরচ হবে?',
  );
  static const homeAskWhere = AppString(
    'home.ask.where',
    en: 'Where is my money going?',
    bn: 'টাকা কোথায় যাচ্ছে?',
  );
  static const homeAskWeek = AppString(
    'home.ask.week',
    en: 'Where did my money go this week?',
    bn: 'এই সপ্তাহে টাকা কোথায় যাচ্ছে?',
  );
  static const homeNoticedTitle = AppString(
    'home.noticed.title',
    en: 'AI noticed',
    bn: 'এআই যা লক্ষ্য করেছে',
  );
  static const homeNoticedNone = AppString(
    'home.noticed.none',
    en: 'Nothing stands out yet. Patterns show up after a few weeks of records.',
    bn: 'এখনও চোখে পড়ার মতো কিছু নেই। কয়েক সপ্তাহের হিসাব জমলে ধরন বোঝা যাবে।',
  );
  static const homeNoticedUp = AppString(
    'home.noticed.up',
    en: '@category spending is up this week: @now, against @before in the same days last week.',
    bn: 'এই সপ্তাহে @category খরচ বেড়েছে: @now, গত সপ্তাহের একই দিনগুলোতে ছিল @before।',
  );
  static const homeNoticedDown = AppString(
    'home.noticed.down',
    en: '@category spending is down this week: @now, against @before in the same days last week.',
    bn: 'এই সপ্তাহে @category খরচ কমেছে: @now, গত সপ্তাহের একই দিনগুলোতে ছিল @before।',
  );
  static const homeNoticedSleep = AppString(
    'home.noticed.sleep',
    en: 'After nights under 6 hours you spent about @short a day, against @other after other nights (short nights: @n). This does not show that one causes the other.',
    bn: '৬ ঘণ্টার কম ঘুমের পরের দিনে গড়ে প্রায় @short খরচ হয়েছে, অন্য দিনে @other (কম ঘুমের রাত: @n)। একটি অন্যটির কারণ, তা এতে প্রমাণ হয় না।',
  );
  static const homeNoticedAllTime = AppString(
    'home.noticed.allTime',
    en: 'Time logged',
    bn: 'লেখা সময়',
  );
  static const homeNoticedGoalLeft = AppString(
    'home.noticed.goalLeft',
    en: '@name: @done of @target this week, @left to go.',
    bn: '@name: এই সপ্তাহে @target-এর মধ্যে @done হয়েছে, বাকি @left।',
  );
  static const homeNoticedGoalMet = AppString(
    'home.noticed.goalMet',
    en: '@name: this week\'s goal of @target is reached.',
    bn: '@name: এই সপ্তাহের @target লক্ষ্য পূরণ হয়েছে।',
  );
  static const homeCardMoney = AppString(
    'home.card.money',
    en: 'Money · today',
    bn: 'টাকা · আজ',
  );
  static const homeCardTime = AppString(
    'home.card.time',
    en: 'Time · today',
    bn: 'সময় · আজ',
  );
  static const homeCardHealth = AppString(
    'home.card.health',
    en: 'Health',
    bn: 'স্বাস্থ্য',
  );
  static const homeCardExercise = AppString(
    'home.card.exercise',
    en: 'Exercise',
    bn: 'ব্যায়াম',
  );
  static const homeBudgetUsed = AppString(
    'home.budget.used',
    en: '@percent% of budget used',
    bn: 'বাজেটের @percent% শেষ',
  );
  static const homeBudgetLeft = AppString(
    'home.budget.left',
    en: '@amount left',
    bn: 'বাকি @amount',
  );
  static const homeBudgetOver = AppString(
    'home.budget.over',
    en: 'Over by @amount',
    bn: '@amount বেশি',
  );
  static const homeMonthSpent = AppString(
    'home.month.spent',
    en: 'This month @amount',
    bn: 'এ মাসে @amount',
  );
  static const homeDosesTaken = AppString(
    'home.doses.taken',
    en: 'Doses taken today',
    bn: 'আজ ওষুধ নেওয়া হয়েছে',
  );
  static const homeNextDose = AppString(
    'home.doses.next',
    en: 'Next at @time',
    bn: 'পরেরটা @time',
  );
  static const homeAllTaken = AppString(
    'home.doses.all',
    en: 'All taken',
    bn: 'সব নেওয়া হয়েছে',
  );
  static const homeNothingPending = AppString(
    'home.doses.none',
    en: 'Nothing else waiting',
    bn: 'আর কিছু বাকি নেই',
  );
  static const homeGoalLeft = AppString(
    'home.goal.left',
    en: '@duration to go',
    bn: 'আর @duration বাকি',
  );
  static const homeGoalMet = AppString(
    'home.goal.met',
    en: 'Goal reached',
    bn: 'লক্ষ্য পূরণ',
  );
  static const homeNoExercise = AppString(
    'home.exercise.none',
    en: 'Nothing yet',
    bn: 'এখনো কিছু নেই',
  );
  static const homeQuickHint = AppString(
    'home.quick.hint',
    en: 'Write: “groceries 40, study 2 hours”',
    bn: 'লিখুন: “বাজার ৪০, পড়া ২ ঘণ্টা”',
  );
  static const stepsTitle = AppString(
    'steps.title',
    en: 'Walking',
    bn: 'হাঁটা',
  );
  static const stepsCount = AppString(
    'steps.count',
    en: '@n steps',
    bn: '@n ধাপ',
  );
  static const stepsGoal = AppString(
    'steps.goal',
    en: 'Goal @n',
    bn: 'লক্ষ্য @n',
  );
  static const stepsGoalTitle = AppString(
    'steps.goal.title',
    en: 'Daily step goal',
    bn: 'দিনের ধাপের লক্ষ্য',
  );
  static const stepsToGo = AppString(
    'steps.toGo',
    en: '@n steps to go',
    bn: 'আর @n ধাপ বাকি',
  );
  static const stepsGoalDone = AppString(
    'steps.goal.done',
    en: 'Goal reached',
    bn: 'লক্ষ্য পূরণ',
  );
  static const stepsAuto = AppString(
    'steps.auto',
    en: 'Count automatically',
    bn: 'নিজে থেকে গুনবে',
  );
  static const stepsAutoDesc = AppString(
    'steps.auto.desc',
    en: 'Uses the phone’s step sensor. The count updates when you open the app.',
    bn: 'ফোনের স্টেপ সেন্সর ব্যবহার করে। অ্যাপ খুললে হিসাব হালনাগাদ হয়।',
  );
  static const stepsStart = AppString(
    'steps.start',
    en: 'Start walk',
    bn: 'হাঁটা শুরু',
  );
  static const stepsStop = AppString(
    'steps.stop',
    en: 'Stop walk',
    bn: 'হাঁটা শেষ',
  );
  static const stepsWalk = AppString(
    'steps.walk',
    en: 'This walk: @n steps · @duration',
    bn: 'এই হাঁটা: @n ধাপ · @duration',
  );
  static const stepsDenied = AppString(
    'steps.denied',
    en: 'To count steps, allow physical activity for LifeOS in your phone’s settings.',
    bn: 'ধাপ গুনতে ফোনের সেটিংস থেকে LifeOS-কে শারীরিক কার্যকলাপের অনুমতি দিন।',
  );
  static const stepsNoSensor = AppString(
    'steps.noSensor',
    en: 'This phone has no step sensor.',
    bn: 'এই ফোনে স্টেপ সেন্সর নেই।',
  );
  static const stepsOff = AppString(
    'steps.off',
    en: 'Not counting',
    bn: 'গোনা বন্ধ',
  );
  static const stepsTurnOn = AppString(
    'steps.turnOn',
    en: 'Turn it on in Health',
    bn: 'স্বাস্থ্য থেকে চালু করুন',
  );
  static const forecastTitle = AppString(
    'forecast.title',
    en: 'AI forecast',
    bn: 'এআই পূর্বাভাস',
  );
  static const forecastSource = AppString(
    'forecast.source',
    en: 'from your own data',
    bn: 'আপনার নিজের তথ্য থেকে',
  );
  static const forecastHeadline = AppString(
    'forecast.headline',
    en: 'Month-end spending may be about @amount',
    bn: 'মাস শেষে খরচ হতে পারে প্রায় @amount',
  );
  static const forecastUnder = AppString(
    'forecast.under',
    en: 'Budget @budget: about @amount may be left.',
    bn: 'বাজেট @budget: প্রায় @amount বাঁচতে পারে।',
  );
  static const forecastOver = AppString(
    'forecast.over',
    en: 'Budget @budget: you may go over by about @amount.',
    bn: 'বাজেট @budget: প্রায় @amount বেশি খরচ হতে পারে।',
  );
  static const forecastBasis = AppString(
    'forecast.basis',
    en: 'Based on your spending over the last @days days.',
    bn: 'গত @days দিনের খরচ থেকে হিসাব করা।',
  );
  static const forecastOneOffs = AppString(
    'forecast.oneoffs',
    en: 'Unusually large payments are not expected to repeat.',
    bn: 'অস্বাভাবিক বড় খরচ আবার হবে বলে ধরা হয়নি।',
  );
  static const forecastByMonth = AppString(
    'forecast.byMonth',
    en: 'Spending by month. The striped bar is an estimate.',
    bn: 'মাস অনুযায়ী খরচ। ডোরাকাটা বারটি অনুমান।',
  );
  static const forecastThisMonth = AppString(
    'forecast.thisMonth',
    en: 'Spent so far this month, by date. The striped bar is an estimate.',
    bn: 'এই মাসে এ পর্যন্ত খরচ, তারিখ অনুযায়ী। ডোরাকাটা বারটি অনুমান।',
  );
  static const forecastEnd = AppString('forecast.end', en: 'End', bn: 'শেষে');
  static const forecastEstimate = AppString(
    'forecast.estimate',
    en: 'estimate',
    bn: 'অনুমান',
  );
  static const settingsLanguage = AppString(
    'settings.language',
    en: 'Language',
    bn: 'ভাষা',
  );
  static const settingsLanguageDesc = AppString(
    'settings.language.desc',
    en: 'Bangla or English',
    bn: 'বাংলা বা ইংরেজি',
  );
  static const settingsTheme = AppString(
    'settings.theme',
    en: 'Appearance',
    bn: 'চেহারা',
  );
  static const settingsThemeDesc = AppString(
    'settings.theme.desc',
    en: 'Light or dark',
    bn: 'লাইট বা ডার্ক',
  );
  static const themeSystem = AppString(
    'theme.system',
    en: 'Same as phone',
    bn: 'ফোনের মতো',
  );
  static const themeLight = AppString('theme.light', en: 'Light', bn: 'লাইট');
  static const themeDark = AppString('theme.dark', en: 'Dark', bn: 'ডার্ক');
  static const settingsCurrency = AppString(
    'settings.currency',
    en: 'Currency',
    bn: 'মুদ্রা',
  );
  static const settingsCurrencyDesc = AppString(
    'settings.currency.desc',
    en: 'Shown with every amount',
    bn: 'প্রতিটি অঙ্কের সাথে দেখায়',
  );
  static const currencyChangeTitle = AppString(
    'currency.change.title',
    en: 'Change to @code?',
    bn: '@code-এ বদলাবেন?',
  );
  static const currencyChangeBody = AppString(
    'currency.change.body',
    en: 'Amounts are not converted: @from will show as @to. Accounts you kept in another currency stay as they are.',
    bn: 'অঙ্ক রূপান্তর হবে না: @from দেখাবে @to হিসেবে। অন্য মুদ্রার অ্যাকাউন্ট যেমন আছে তেমনই থাকবে।',
  );
  static const currencyChangeRounds = AppString(
    'currency.change.rounds',
    en: 'This currency has no smaller unit, so fractions will be rounded off. Changing back will not restore them.',
    bn: 'এই মুদ্রায় ভগ্নাংশ নেই, তাই দশমিক অংশ গোল করা হবে। আবার বদলালেও তা ফিরবে না।',
  );
  static const backupTitle = AppString(
    'backup.title',
    en: 'Backup and export',
    bn: 'ব্যাকআপ ও এক্সপোর্ট',
  );
  static const backupSubtitle = AppString(
    'backup.subtitle',
    en: 'Keep your records safe',
    bn: 'আপনার হিসাব নিরাপদ রাখুন',
  );
  static const backupIntro = AppString(
    'backup.intro',
    en: 'A backup is one file with everything you recorded, locked with a password. Keep it somewhere other than this phone, so you still have it if the phone is lost.',
    bn: 'ব্যাকআপ হলো একটি ফাইল, যাতে আপনার সব হিসাব পাসওয়ার্ড দিয়ে আটকানো থাকে। ফোন হারালেও যেন থাকে, তাই ফাইলটি অন্য কোথাও রাখুন।',
  );
  static const backupNever = AppString(
    'backup.never',
    en: 'You have not saved a backup yet.',
    bn: 'আপনি এখনও কোনো ব্যাকআপ রাখেননি।',
  );
  static const backupLast = AppString(
    'backup.last',
    en: 'Last saved: @date',
    bn: 'শেষ ব্যাকআপ: @date',
  );
  static const backupSave = AppString(
    'backup.save',
    en: 'Save a backup',
    bn: 'ব্যাকআপ রাখুন',
  );
  static const backupSaveDesc = AppString(
    'backup.save.desc',
    en: 'Choose a password and where to keep the file',
    bn: 'পাসওয়ার্ড ও ফাইল রাখার জায়গা বেছে নিন',
  );
  static const backupRestore = AppString(
    'backup.restore',
    en: 'Restore a backup',
    bn: 'ব্যাকআপ থেকে ফিরিয়ে আনুন',
  );
  static const backupRestoreDesc = AppString(
    'backup.restore.desc',
    en: 'Bring back the records from a file',
    bn: 'ফাইল থেকে আগের হিসাব আনুন',
  );
  static const backupForgetWarning = AppString(
    'backup.forget.warning',
    en: 'Remember this password. Without it nobody can open the file, not even the app.',
    bn: 'পাসওয়ার্ডটি মনে রাখুন। এটি ছাড়া কেউ ফাইল খুলতে পারবে না, অ্যাপও না।',
  );
  static const backupPassword = AppString(
    'backup.password',
    en: 'Password',
    bn: 'পাসওয়ার্ড',
  );
  static const backupPasswordAgain = AppString(
    'backup.password.again',
    en: 'Password again',
    bn: 'পাসওয়ার্ড আবার লিখুন',
  );
  static const backupPasswordShort = AppString(
    'backup.password.short',
    en: 'Use at least 8 characters.',
    bn: 'অন্তত ৮টি অক্ষর দিন।',
  );
  static const backupPasswordMismatch = AppString(
    'backup.password.mismatch',
    en: 'The two passwords are not the same.',
    bn: 'দুটি পাসওয়ার্ড মেলেনি।',
  );
  static const backupContinue = AppString(
    'backup.continue',
    en: 'Continue',
    bn: 'এগিয়ে যান',
  );
  static const backupWorking = AppString(
    'backup.working',
    en: 'Working… keep the app open.',
    bn: 'কাজ চলছে… অ্যাপ খোলা রাখুন।',
  );
  static const backupSaved = AppString(
    'backup.saved',
    en: 'Backup saved.',
    bn: 'ব্যাকআপ রাখা হয়েছে।',
  );
  static const backupFailed = AppString(
    'backup.failed',
    en: 'The backup could not be saved. Please try again.',
    bn: 'ব্যাকআপ রাখা যায়নি। আবার চেষ্টা করুন।',
  );
  static const restoreWarning = AppString(
    'restore.warning',
    en: 'Everything recorded on this phone now will be replaced by what is in the file.',
    bn: 'এই ফোনে এখন যা আছে তা মুছে ফাইলের হিসাব বসবে।',
  );
  static const restoreNow = AppString(
    'restore.now',
    en: 'Replace and restore',
    bn: 'বদলে ফিরিয়ে আনুন',
  );
  static const restoreDone = AppString(
    'restore.done',
    en: 'Your records are back.',
    bn: 'আপনার হিসাব ফিরে এসেছে।',
  );
  static const restoreNotBackup = AppString(
    'restore.not.backup',
    en: 'This file is not a LifeOS backup.',
    bn: 'এটি লাইফওএস-এর ব্যাকআপ ফাইল নয়।',
  );
  static const restoreWrongPassword = AppString(
    'restore.wrong.password',
    en: 'Wrong password, or the file is damaged.',
    bn: 'পাসওয়ার্ড ভুল, অথবা ফাইলটি নষ্ট।',
  );
  static const restoreNewer = AppString(
    'restore.newer',
    en: 'This backup was made by a newer version. Update the app first.',
    bn: 'এই ব্যাকআপ নতুন সংস্করণে তৈরি। আগে অ্যাপ আপডেট করুন।',
  );
  static const restoreFailed = AppString(
    'restore.failed',
    en: 'The file could not be restored. Nothing was changed.',
    bn: 'ফাইল থেকে আনা যায়নি। কিছুই বদলায়নি।',
  );
  static const exportSection = AppString(
    'export.section',
    en: 'Export as spreadsheet',
    bn: 'স্প্রেডশিট হিসেবে নিন',
  );
  static const exportIntro = AppString(
    'export.intro',
    en: 'A CSV file for Excel or Google Sheets. It has no password, so anyone who gets it can read it. It cannot be restored.',
    bn: 'Excel বা Google Sheets-এর জন্য CSV ফাইল। এতে পাসওয়ার্ড নেই, তাই যে পাবে সে পড়তে পারবে। এটি থেকে রিস্টোর করা যায় না।',
  );
  static const exportMoney = AppString(
    'export.money',
    en: 'Money',
    bn: 'টাকাপয়সা',
  );
  static const exportTimeLog = AppString(
    'export.time.log',
    en: 'Time',
    bn: 'সময়',
  );
  static const exportHealth = AppString(
    'export.health',
    en: 'Health',
    bn: 'স্বাস্থ্য',
  );
  static const exportSaved = AppString(
    'export.saved',
    en: 'File saved.',
    bn: 'ফাইল রাখা হয়েছে।',
  );
  static const exportNothing = AppString(
    'export.nothing',
    en: 'There is nothing to export yet.',
    bn: 'রাখার মতো কিছু এখনও নেই।',
  );
  static const exportFailed = AppString(
    'export.failed',
    en: 'The file could not be saved. Please try again.',
    bn: 'ফাইল রাখা যায়নি। আবার চেষ্টা করুন।',
  );
  static const exportDate = AppString('export.date', en: 'Date', bn: 'তারিখ');
  static const exportTime = AppString('export.time', en: 'Time', bn: 'সময়');
  static const exportType = AppString('export.type', en: 'Type', bn: 'ধরন');
  static const exportAccount = AppString(
    'export.account',
    en: 'Account',
    bn: 'অ্যাকাউন্ট',
  );
  static const exportCategory = AppString(
    'export.category',
    en: 'Category',
    bn: 'ক্যাটেগরি',
  );
  static const exportAmount = AppString(
    'export.amount',
    en: 'Amount',
    bn: 'পরিমাণ',
  );
  static const exportCurrency = AppString(
    'export.currency',
    en: 'Currency',
    bn: 'মুদ্রা',
  );
  static const exportNote = AppString('export.note', en: 'Note', bn: 'নোট');
  static const exportItems = AppString('export.items', en: 'Items', bn: 'পণ্য');
  static const exportActivity = AppString(
    'export.activity',
    en: 'Activity',
    bn: 'কাজ',
  );
  static const exportTopic = AppString(
    'export.topic',
    en: 'Topic',
    bn: 'বিষয়',
  );
  static const exportMinutes = AppString(
    'export.minutes',
    en: 'Minutes',
    bn: 'মিনিট',
  );
  static const exportValue = AppString('export.value', en: 'Value', bn: 'মান');
  static const exportDetail = AppString(
    'export.detail',
    en: 'Detail',
    bn: 'বিবরণ',
  );
  static const exportMedicine = AppString(
    'export.medicine',
    en: 'Medicine',
    bn: 'ওষুধ',
  );
  static const exportTaken = AppString(
    'export.taken',
    en: 'Taken',
    bn: 'খাওয়া হয়েছে',
  );
  static const exportSkipped = AppString(
    'export.skipped',
    en: 'Skipped',
    bn: 'বাদ গেছে',
  );
  static const exportTransferIn = AppString(
    'export.transfer.in',
    en: 'Transfer in',
    bn: 'ট্রান্সফার (এসেছে)',
  );
  static const exportTransferOut = AppString(
    'export.transfer.out',
    en: 'Transfer out',
    bn: 'ট্রান্সফার (গেছে)',
  );
  static const currencyChangeConfirm = AppString(
    'currency.change.confirm',
    en: 'Change',
    bn: 'বদলান',
  );
  static const homeGoodMorning = AppString(
    'home.greeting.morning',
    en: 'Good morning',
    bn: 'শুভ সকাল',
  );
  static const homeGoodAfternoon = AppString(
    'home.greeting.afternoon',
    en: 'Good afternoon',
    bn: 'শুভ অপরাহ্ন',
  );
  static const homeGoodEvening = AppString(
    'home.greeting.evening',
    en: 'Good evening',
    bn: 'শুভ সন্ধ্যা',
  );
  static const homeGoodNight = AppString(
    'home.greeting.night',
    en: 'Good night',
    bn: 'শুভ রাত্রি',
  );
  static const homeSpentToday = AppString(
    'home.spentToday',
    en: 'Spent today',
    bn: 'আজ খরচ',
  );
  static const homeNothingSpent = AppString(
    'home.nothingSpent',
    en: 'Nothing spent yet',
    bn: 'এখনো কিছু খরচ হয়নি',
  );
  static const homeLoggedToday = AppString(
    'home.loggedToday',
    en: 'Time logged today',
    bn: 'আজ লগ করা সময়',
  );
  static const homeNothingLogged = AppString(
    'home.nothingLogged',
    en: 'Nothing logged yet',
    bn: 'এখনো কিছু লগ হয়নি',
  );
  static const homeLastSleep = AppString(
    'home.lastSleep',
    en: 'Last night\'s sleep',
    bn: 'গত রাতের ঘুম',
  );
  static const homeNoSleep = AppString(
    'home.noSleep',
    en: 'Add last night\'s sleep',
    bn: 'গত রাতের ঘুম যোগ করুন',
  );
  static const homeMedicinesLeft = AppString(
    'home.medicinesLeft',
    en: 'Medicines today',
    bn: 'আজকের ওষুধ',
  );
  static const homeQuickAdd = AppString(
    'home.quickAdd',
    en: 'Add something',
    bn: 'কিছু যোগ করুন',
  );
  static const homeAddExpense = AppString(
    'home.addExpense',
    en: 'Expense',
    bn: 'খরচ',
  );
  static const homeLogTime = AppString('home.logTime', en: 'Time', bn: 'সময়');
  static const homeAddRecord = AppString(
    'home.addRecord',
    en: 'Health',
    bn: 'স্বাস্থ্য',
  );
  static const homeAddMeal = AppString('home.addMeal', en: 'Meal', bn: 'খাবার');

  // ---- Goals (F14) --------------------------------------------------------
  static const goalsTitle = AppString('goals.title', en: 'Goals', bn: 'লক্ষ্য');
  static const goalsLinkDesc = AppString(
    'goals.linkDesc',
    en: 'What you want to reach',
    bn: 'আপনি যা অর্জন করতে চান',
  );
  static const goalsEmpty = AppString(
    'goals.empty',
    en: 'No goals yet. Tap + to set one.',
    bn: 'এখনো কোনো লক্ষ্য নেই। ঠিক করতে + চাপুন।',
  );
  static const goalsAddLabel = AppString(
    'goals.add',
    en: 'Add goal',
    bn: 'লক্ষ্য যোগ করুন',
  );
  static const goalsSummary = AppString(
    'goals.summary',
    en: '@met of @total goals met',
    bn: '@total-এর মধ্যে @met টি লক্ষ্য পূরণ',
  );
  static const goalFormAdd = AppString(
    'goal.form.add',
    en: 'Add goal',
    bn: 'লক্ষ্য যোগ করুন',
  );
  static const goalFormEdit = AppString(
    'goal.form.edit',
    en: 'Change goal',
    bn: 'লক্ষ্য পরিবর্তন',
  );
  static const goalFieldWhat = AppString(
    'goal.field.what',
    en: 'What do you want to reach?',
    bn: 'কী অর্জন করতে চান?',
  );
  static const goalMetricSaving = AppString(
    'goal.metric.saving',
    en: 'Save money',
    bn: 'টাকা জমানো',
  );
  static const goalMetricTime = AppString(
    'goal.metric.time',
    en: 'Log time',
    bn: 'সময় লগ করা',
  );
  static const goalMetricSleep = AppString(
    'goal.metric.sleep',
    en: 'Sleep',
    bn: 'ঘুম',
  );
  static const goalMetricExercise = AppString(
    'goal.metric.exercise',
    en: 'Exercise',
    bn: 'ব্যায়াম',
  );
  static const goalFieldPeriod = AppString(
    'goal.field.period',
    en: 'How often?',
    bn: 'কত দিন পরপর?',
  );
  static const goalPeriodDaily = AppString(
    'goal.period.daily',
    en: 'Every day',
    bn: 'প্রতিদিন',
  );
  static const goalPeriodWeekly = AppString(
    'goal.period.weekly',
    en: 'Every week',
    bn: 'প্রতি সপ্তাহে',
  );
  static const goalPeriodMonthly = AppString(
    'goal.period.monthly',
    en: 'Every month',
    bn: 'প্রতি মাসে',
  );
  static const goalFieldCategory = AppString(
    'goal.field.category',
    en: 'Which time counts?',
    bn: 'কোন সময় গোনা হবে?',
  );
  static const goalAllTime = AppString(
    'goal.allTime',
    en: 'All time logged',
    bn: 'লগ করা সব সময়',
  );
  static const goalFieldTarget = AppString(
    'goal.field.target',
    en: 'At least',
    bn: 'কমপক্ষে',
  );
  static const goalErrTooLong = AppString(
    'goal.err.tooLong',
    en: 'That is more than the time there is in that period.',
    bn: 'এই সময়ের মধ্যে এত সময় থাকে না।',
  );
  static const goalErrExists = AppString(
    'goal.err.exists',
    en: 'You already have this goal.',
    bn: 'এই লক্ষ্য আপনার আগে থেকেই আছে।',
  );
  static const goalErrNoMetric = AppString(
    'goal.err.noMetric',
    en: 'Turn on Money, Time or Health to set goals.',
    bn: 'লক্ষ্য ঠিক করতে অর্থ, সময় বা স্বাস্থ্য চালু করুন।',
  );
  static const goalDelete = AppString(
    'goal.delete',
    en: 'Delete goal',
    bn: 'লক্ষ্য মুছুন',
  );
  static const goalDeleteTitle = AppString(
    'goal.delete.title',
    en: 'Delete this goal?',
    bn: 'এই লক্ষ্য মুছবেন?',
  );
  static const goalDeleteBody = AppString(
    'goal.delete.body',
    en: 'Your records stay; only the goal is removed.',
    bn: 'আপনার রেকর্ড থাকবে; শুধু লক্ষ্যটি মুছে যাবে।',
  );
  static const goalSavedNegative = AppString(
    'goal.savedNegative',
    en: 'You spent more than you earned so far.',
    bn: 'এখন পর্যন্ত আয়ের চেয়ে খরচ বেশি হয়েছে।',
  );
  static const settingsGoals = AppString(
    'settings.goals',
    en: 'Goals',
    bn: 'লক্ষ্য',
  );
  static const settingsGoalsDesc = AppString(
    'settings.goalsDesc',
    en: 'Savings, time, sleep and exercise targets',
    bn: 'জমানো, সময়, ঘুম ও ব্যায়ামের লক্ষ্য',
  );

  // ---- AI model manager (F15) ---------------------------------------------
  static const settingsAiModel = AppString(
    'settings.aiModel',
    en: 'AI model',
    bn: 'এআই মডেল',
  );
  static const settingsAiModelDesc = AppString(
    'settings.aiModelDesc',
    en: 'Download the assistant that works on your phone',
    bn: 'আপনার ফোনে চলা সহকারী ডাউনলোড করুন',
  );
  static const aiModelsTitle = AppString(
    'aiModels.title',
    en: 'AI model',
    bn: 'এআই মডেল',
  );
  static const aiModelsIntro = AppString(
    'aiModels.intro',
    en: 'The assistant runs on your phone. You download a model once, and after that it works without internet. What you write is never sent anywhere.',
    bn: 'সহকারী আপনার ফোনেই চলে। মডেল একবার ডাউনলোড করতে হয়, তারপর ইন্টারনেট ছাড়াই কাজ করে। আপনি যা লেখেন তা কোথাও পাঠানো হয় না।',
  );
  static const aiModelsOptional = AppString(
    'aiModels.optional',
    en: 'The rest of the app works without any model.',
    bn: 'মডেল ছাড়াও অ্যাপের বাকি সব কাজ করে।',
  );
  static const aiModelsUnknownDevice = AppString(
    'aiModels.unknownDevice',
    en: 'Could not check this phone\'s memory and free space, so a download may not fit.',
    bn: 'এই ফোনের মেমরি ও খালি জায়গা দেখা যায়নি, তাই ডাউনলোড নাও ধরতে পারে।',
  );
  static const aiModelSize = AppString(
    'aiModels.size',
    en: '@size download',
    bn: '@size ডাউনলোড',
  );
  static const aiModelLicense = AppString(
    'aiModels.license',
    en: 'License: @license',
    bn: 'লাইসেন্স: @license',
  );
  static const aiModelKindCompact = AppString(
    'aiModels.kindCompact',
    en: 'Compact version: smaller file',
    bn: 'ছোট সংস্করণ: ছোট ফাইল',
  );
  static const aiModelKindQuality = AppString(
    'aiModels.kindQuality',
    en: 'Higher-quality version: larger file',
    bn: 'উচ্চমানের সংস্করণ: বড় ফাইল',
  );
  static const aiModelRecommended = AppString(
    'aiModels.recommended',
    en: 'Recommended for your phone',
    bn: 'আপনার ফোনের জন্য সুপারিশ',
  );
  static const aiModelInUse = AppString(
    'aiModels.inUse',
    en: 'In use',
    bn: 'ব্যবহার হচ্ছে',
  );
  static const aiModelStatusReady = AppString(
    'aiModels.statusReady',
    en: 'Downloaded',
    bn: 'ডাউনলোড হয়েছে',
  );
  static const aiModelStatusNone = AppString(
    'aiModels.statusNone',
    en: 'Not downloaded',
    bn: 'ডাউনলোড হয়নি',
  );
  static const aiModelStatusPaused = AppString(
    'aiModels.statusPaused',
    en: 'Paused at @percent%',
    bn: '@percent% এ থামানো',
  );
  static const aiModelStatusDownloading = AppString(
    'aiModels.statusDownloading',
    en: 'Downloading @percent%',
    bn: 'ডাউনলোড হচ্ছে @percent%',
  );
  static const aiModelStatusVerifying = AppString(
    'aiModels.statusVerifying',
    en: 'Checking the file…',
    bn: 'ফাইল যাচাই হচ্ছে…',
  );
  static const aiModelFailNetwork = AppString(
    'aiModels.failNetwork',
    en: 'The download stopped. Check your connection and resume.',
    bn: 'ডাউনলোড থেমে গেছে। সংযোগ দেখে আবার চালু করুন।',
  );
  static const aiModelFailServer = AppString(
    'aiModels.failServer',
    en: 'The download server did not give the file. Try again later.',
    bn: 'ডাউনলোড সার্ভার ফাইলটি দেয়নি। পরে আবার চেষ্টা করুন।',
  );
  static const aiModelFailHash = AppString(
    'aiModels.failHash',
    en: 'The file was damaged, so it was removed. Try again.',
    bn: 'ফাইলটি নষ্ট ছিল, তাই মুছে ফেলা হয়েছে। আবার চেষ্টা করুন।',
  );
  static const aiModelFailSize = AppString(
    'aiModels.failSize',
    en: 'The file was not complete. Try again.',
    bn: 'ফাইলটি সম্পূর্ণ ছিল না। আবার চেষ্টা করুন।',
  );
  static const aiModelDownload = AppString(
    'aiModels.download',
    en: 'Download',
    bn: 'ডাউনলোড',
  );
  static const aiModelResume = AppString(
    'aiModels.resume',
    en: 'Resume',
    bn: 'চালিয়ে যান',
  );
  static const aiModelPause = AppString(
    'aiModels.pause',
    en: 'Pause',
    bn: 'থামান',
  );
  static const aiModelUse = AppString(
    'aiModels.use',
    en: 'Use this model',
    bn: 'এই মডেল ব্যবহার করুন',
  );
  static const aiModelStopUsing = AppString(
    'aiModels.stopUsing',
    en: 'Stop using',
    bn: 'ব্যবহার বন্ধ করুন',
  );
  static const aiModelDelete = AppString(
    'aiModels.delete',
    en: 'Delete',
    bn: 'মুছুন',
  );
  static const aiModelNeedStorage = AppString(
    'aiModels.needStorage',
    en: 'Not enough free space. It needs @size free.',
    bn: 'যথেষ্ট খালি জায়গা নেই। @size খালি থাকতে হবে।',
  );
  static const aiModelNeedRam = AppString(
    'aiModels.needRam',
    en: 'This phone has too little memory for this model.',
    bn: 'এই ফোনে এই মডেলের জন্য মেমরি কম।',
  );
  static const aiModelLoadFailed = AppString(
    'aiModels.loadFailed',
    en: 'The model could not start on this phone. Try another model.',
    bn: 'এই ফোনে মডেলটি চালু হয়নি। অন্য মডেল চেষ্টা করুন।',
  );
  static const aiModelDeleteTitle = AppString(
    'aiModels.deleteTitle',
    en: 'Delete this model?',
    bn: 'এই মডেল মুছবেন?',
  );
  static const aiModelDeleteBody = AppString(
    'aiModels.deleteBody',
    en: 'It is removed from your phone and frees @size. You can download it again later.',
    bn: 'এটি ফোন থেকে মুছে যাবে এবং @size জায়গা খালি হবে। পরে আবার ডাউনলোড করা যাবে।',
  );
  static const aiUnitMb = AppString('aiModels.unitMb', en: 'MB', bn: 'এমবি');
  static const aiUnitGb = AppString('aiModels.unitGb', en: 'GB', bn: 'জিবি');
  static const aiModelTest = AppString(
    'aiModels.test',
    en: 'Test the model',
    bn: 'মডেল পরীক্ষা করুন',
  );
  static const aiModelTesting = AppString(
    'aiModels.testing',
    en: 'Testing…',
    bn: 'পরীক্ষা চলছে…',
  );
  static const aiModelTestPassed = AppString(
    'aiModels.testPassed',
    en: 'Works: it answered in @seconds seconds',
    bn: 'কাজ করছে: @seconds সেকেন্ডে উত্তর দিয়েছে',
  );
  static const aiModelTestWrong = AppString(
    'aiModels.testWrong',
    en: 'It answered, but not correctly. Try another model.',
    bn: 'উত্তর দিয়েছে, কিন্তু ঠিক হয়নি। অন্য মডেল চেষ্টা করুন।',
  );
  static const aiModelTestFailed = AppString(
    'aiModels.testFailed',
    en: 'The test could not run on this phone.',
    bn: 'এই ফোনে পরীক্ষাটি চালানো যায়নি।',
  );
  static const aiModelConfirmTitle = AppString(
    'aiModels.confirmTitle',
    en: 'Download this model?',
    bn: 'এই মডেল ডাউনলোড করবেন?',
  );
  static const aiModelConfirmBody = AppString(
    'aiModels.confirmBody',
    en: 'It is @size. If you are not on Wi-Fi, this uses your mobile data.',
    bn: 'এটি @size। ওয়াই-ফাই না থাকলে আপনার মোবাইল ডেটা খরচ হবে।',
  );

  // ---- Quick add (F16) -------------------------------------------------------
  static const assistantTitle = AppString(
    'assistant.title',
    en: 'Assistant',
    bn: 'সহকারী',
  );
  static const assistantSubtitle = AppString(
    'assistant.subtitle',
    en: 'On your phone · works offline',
    bn: 'আপনার ফোনেই · অফলাইনে চলে',
  );
  static const chatIntro = AppString(
    'chat.intro',
    en: 'Ask me about your money, time and health. I answer only from what you saved.',
    bn: 'আপনার টাকা, সময় ও স্বাস্থ্য নিয়ে প্রশ্ন করুন। আপনি যা সেভ করেছেন, শুধু তা থেকেই উত্তর দিই।',
  );
  static const chatHint = AppString(
    'chat.hint',
    en: 'Ask a question…',
    bn: 'একটা প্রশ্ন করুন…',
  );
  static const chatSend = AppString('chat.send', en: 'Send', bn: 'পাঠান');
  static const chatThinking = AppString(
    'chat.thinking',
    en: 'Looking…',
    bn: 'দেখছি…',
  );
  static const chatLooksAdd = AppString(
    'chat.looksAdd',
    en: 'I read that as a record. Check it, then save.',
    bn: 'আমি এটাকে রেকর্ড হিসেবে পড়েছি। দেখে নিয়ে সেভ করুন।',
  );
  static const chatNotUnderstood = AppString(
    'chat.notUnderstood',
    en: 'I did not understand that. Try one of the questions above.',
    bn: 'বুঝতে পারিনি। উপরের প্রশ্নগুলোর একটা চেষ্টা করুন।',
  );
  static const chatFailed = AppString(
    'chat.failed',
    en: 'Something went wrong. Please try again.',
    bn: 'কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।',
  );
  static const chatExampleSpent = AppString(
    'chat.example.spent',
    en: 'How much did I spend this month?',
    bn: 'এই মাসে কত খরচ হলো?',
  );
  static const chatExampleWork = AppString(
    'chat.example.work',
    en: 'How long did I work this week?',
    bn: 'এই সপ্তাহে কত ঘণ্টা কাজ করলাম?',
  );
  static const chatExampleSleep = AppString(
    'chat.example.sleep',
    en: 'How did I sleep last week?',
    bn: 'গত সপ্তাহে ঘুম কেমন হলো?',
  );
  static const quickTitle = AppString(
    'quick.title',
    en: 'Quick add',
    bn: 'দ্রুত যোগ',
  );
  static const quickIntro = AppString(
    'quick.intro',
    en: 'Write what you did. Nothing is saved until you press Save.',
    bn: 'আপনি কী করেছেন লিখুন। সেভ চাপার আগে কিছুই সেভ হয় না।',
  );
  static const quickHint = AppString(
    'quick.hint',
    en: 'Lunch 12, studied 2 hours, BP 120/80',
    bn: 'দুপুরে ভাত ১২, ২ ঘণ্টা পড়েছি, BP ১২০/৮০',
  );
  static const quickSend = AppString('quick.send', en: 'Add', bn: 'যোগ করুন');
  static const quickWorking = AppString(
    'quick.working',
    en: 'Reading your message…',
    bn: 'আপনার লেখা পড়া হচ্ছে…',
  );
  static const quickNothing = AppString(
    'quick.nothing',
    en: 'I could not find anything to save. Try: lunch 250, studied 2 hours.',
    bn: 'সেভ করার মতো কিছু পাইনি। এভাবে লিখুন: দুপুরে খাবার ২৫০, ২ ঘণ্টা পড়া।',
  );
  static const quickUnclear = AppString(
    'quick.unclear',
    en: 'I could not understand: @text',
    bn: 'বুঝতে পারিনি: @text',
  );
  static const quickModelNote = AppString(
    'quick.modelNote',
    en: 'Simple messages work without the AI model. For harder ones you can download it.',
    bn: 'সহজ লেখা এআই মডেল ছাড়াই কাজ করে। কঠিন লেখার জন্য মডেল ডাউনলোড করতে পারেন।',
  );
  static const quickKindExpense = AppString(
    'quick.kindExpense',
    en: 'Expense',
    bn: 'খরচ',
  );
  static const quickKindIncome = AppString(
    'quick.kindIncome',
    en: 'Income',
    bn: 'আয়',
  );
  static const quickKindTransfer = AppString(
    'quick.kindTransfer',
    en: 'Transfer',
    bn: 'স্থানান্তর',
  );
  static const quickKindTime = AppString(
    'quick.kindTime',
    en: 'Time',
    bn: 'সময়',
  );
  static const quickKindMedicine = AppString(
    'quick.kindMedicine',
    en: 'Medicine taken',
    bn: 'ওষুধ খাওয়া',
  );
  static const quickSave = AppString('quick.save', en: 'Save', bn: 'সেভ করুন');
  static const quickSaveAll = AppString(
    'quick.saveAll',
    en: 'Save all',
    bn: 'সব সেভ করুন',
  );
  static const quickRemove = AppString(
    'quick.remove',
    en: 'Remove',
    bn: 'বাদ দিন',
  );
  static const quickSaved = AppString(
    'quick.saved',
    en: 'Saved',
    bn: 'সেভ হয়েছে',
  );
  static const quickSaving = AppString(
    'quick.saving',
    en: 'Saving…',
    bn: 'সেভ হচ্ছে…',
  );
  static const quickSaveFailed = AppString(
    'quick.saveFailed',
    en: 'Could not save this. Check the details and try again.',
    bn: 'এটা সেভ করা যায়নি। তথ্য দেখে আবার চেষ্টা করুন।',
  );
  static const quickWarnLarge = AppString(
    'quick.warnLarge',
    en: 'This amount is unusually large. Check it before saving.',
    bn: 'এই অঙ্কটা অস্বাভাবিক বড়। সেভ করার আগে দেখে নিন।',
  );
  static const quickWarnRepeat = AppString(
    'quick.warnRepeat',
    en: 'You already saved the same amount for this day. Is this a repeat?',
    bn: 'এই দিনে একই অঙ্ক আগেই সেভ করেছেন। এটা কি আবার লেখা হচ্ছে?',
  );
  static const quickProbUnknownAccount = AppString(
    'quick.probUnknownAccount',
    en: 'No account of yours has that name. Choose one.',
    bn: 'এই নামে আপনার কোনো অ্যাকাউন্ট নেই। একটি বেছে নিন।',
  );
  static const quickProbNeedsAccount = AppString(
    'quick.probNeedsAccount',
    en: 'Add an account first.',
    bn: 'আগে একটি অ্যাকাউন্ট যোগ করুন।',
  );
  static const quickProbSameAccount = AppString(
    'quick.probSameAccount',
    en: 'Choose two different accounts.',
    bn: 'দুটি আলাদা অ্যাকাউন্ট বেছে নিন।',
  );
  static const quickProbNeedsMinutes = AppString(
    'quick.probNeedsMinutes',
    en: 'How many minutes did it take?',
    bn: 'কত মিনিট লেগেছিল?',
  );
  static const quickProbBadAmount = AppString(
    'quick.probBadAmount',
    en: 'The amount is too small.',
    bn: 'অঙ্কটা খুব ছোট।',
  );
  static const quickProbUnknownMedicine = AppString(
    'quick.probUnknownMedicine',
    en: 'That medicine is not in your medicines. Add it there first.',
    bn: 'ওষুধটি আপনার ওষুধের তালিকায় নেই। আগে সেখানে যোগ করুন।',
  );
  static const quickProbNoSlot = AppString(
    'quick.probNoSlot',
    en: 'This medicine has no times set.',
    bn: 'এই ওষুধের কোনো সময় ঠিক করা নেই।',
  );
  static const quickProbNoCategory = AppString(
    'quick.probNoCategory',
    en: 'No category is available for this.',
    bn: 'এর জন্য কোনো ক্যাটাগরি নেই।',
  );
  static const quickChooseAccount = AppString(
    'quick.chooseAccount',
    en: 'Choose account',
    bn: 'অ্যাকাউন্ট বেছে নিন',
  );
  static const quickChooseCategory = AppString(
    'quick.chooseCategory',
    en: 'Choose category',
    bn: 'ক্যাটাগরি বেছে নিন',
  );
  static const quickChooseToAccount = AppString(
    'quick.chooseToAccount',
    en: 'Choose the account it goes to',
    bn: 'যে অ্যাকাউন্টে যাবে সেটি বেছে নিন',
  );
  static const quickMinutesLabel = AppString(
    'quick.minutesLabel',
    en: 'Minutes',
    bn: 'মিনিট',
  );
  static const quickAskAmount = AppString(
    'quick.askAmount',
    en: 'How much was it?',
    bn: 'কত টাকা ছিল?',
  );
  static const quickAskMinutes = AppString(
    'quick.askMinutes',
    en: 'How long (minutes)?',
    bn: 'কতক্ষণ (মিনিট)?',
  );
  static const quickAskValue = AppString(
    'quick.askValue',
    en: 'What was the number?',
    bn: 'সংখ্যাটা কত ছিল?',
  );
  static const quickAskSystolic = AppString(
    'quick.askSystolic',
    en: 'Upper number?',
    bn: 'ওপরের সংখ্যা?',
  );
  static const quickAskDiastolic = AppString(
    'quick.askDiastolic',
    en: 'Lower number?',
    bn: 'নিচের সংখ্যা?',
  );
  static const quickAskWhat = AppString(
    'quick.askWhat',
    en: 'What was it?',
    bn: 'কী ছিল?',
  );
  static const quickAskAccount = AppString(
    'quick.askAccount',
    en: 'Which account?',
    bn: 'কোন অ্যাকাউন্ট?',
  );
  static const quickAnswer = AppString('quick.answer', en: 'OK', bn: 'ঠিক আছে');
  static const quickDaysAgo = AppString(
    'quick.daysAgo',
    en: '@n days ago',
    bn: '@n দিন আগে',
  );
  static const quickUnitKm = AppString('quick.unitKm', en: 'km', bn: 'কিমি');
  static const quickUnitBpm = AppString(
    'quick.unitBpm',
    en: 'bpm',
    bn: 'বিপিএম',
  );
  static const quickPulse = AppString('quick.pulse', en: 'pulse', bn: 'পালস');

  // ---- Ask (F17) ----------------------------------------------------------
  static const askPeriodToday = AppString(
    'ask.periodToday',
    en: 'today',
    bn: 'আজ',
  );
  static const askPeriodYesterday = AppString(
    'ask.periodYesterday',
    en: 'yesterday',
    bn: 'গতকাল',
  );
  static const askPeriodLastNight = AppString(
    'ask.periodLastNight',
    en: 'last night',
    bn: 'গত রাতে',
  );
  static const askPeriodThisWeek = AppString(
    'ask.periodThisWeek',
    en: 'this week',
    bn: 'এই সপ্তাহে',
  );
  static const askPeriodLastWeek = AppString(
    'ask.periodLastWeek',
    en: 'last week',
    bn: 'গত সপ্তাহে',
  );
  static const askPeriodLast7 = AppString(
    'ask.periodLast7',
    en: 'in the last 7 days',
    bn: 'গত ৭ দিনে',
  );
  static const askPeriodLast30 = AppString(
    'ask.periodLast30',
    en: 'in the last 30 days',
    bn: 'গত ৩০ দিনে',
  );
  static const askPeriodLastN = AppString(
    'ask.periodLastN',
    en: 'in the last @n days',
    bn: 'গত @n দিনে',
  );
  static const askPeriodThisMonth = AppString(
    'ask.periodThisMonth',
    en: 'this month',
    bn: 'এই মাসে',
  );
  static const askPeriodLastMonth = AppString(
    'ask.periodLastMonth',
    en: 'last month',
    bn: 'গত মাসে',
  );
  static const askPeriodThisYear = AppString(
    'ask.periodThisYear',
    en: 'this year',
    bn: 'এই বছর',
  );
  static const askPeriodLastYear = AppString(
    'ask.periodLastYear',
    en: 'last year',
    bn: 'গত বছর',
  );
  static const askPeriodAllTime = AppString(
    'ask.periodAllTime',
    en: 'so far',
    bn: 'এখন পর্যন্ত',
  );
  static const askPeriodOnDay = AppString(
    'ask.periodOnDay',
    en: 'on @day',
    bn: '@day-এ',
  );
  static const askSpent = AppString(
    'ask.spent',
    en: 'You spent @amount @period.',
    bn: '@period আপনি @amount খরচ করেছেন।',
  );
  static const askSpentOn = AppString(
    'ask.spentOn',
    en: 'You spent @amount on @name @period.',
    bn: '@period @name-এ আপনি @amount খরচ করেছেন।',
  );
  static const askEarned = AppString(
    'ask.earned',
    en: 'You earned @amount @period.',
    bn: '@period আপনার আয় @amount।',
  );
  static const askTransferred = AppString(
    'ask.transferred',
    en: 'You moved @amount between your accounts @period.',
    bn: '@period আপনি অ্যাকাউন্টের মধ্যে @amount সরিয়েছেন।',
  );
  static const askNoRecordsPeriod = AppString(
    'ask.noRecordsPeriod',
    en: 'I found no records @period.',
    bn: '@period কোনো রেকর্ড পাইনি।',
  );
  static const askMore = AppString(
    'ask.more',
    en: 'That is @amount more than @other (@was).',
    bn: 'এটি @other-এর (@was) চেয়ে @amount বেশি।',
  );
  static const askLess = AppString(
    'ask.less',
    en: 'That is @amount less than @other (@was).',
    bn: 'এটি @other-এর (@was) চেয়ে @amount কম।',
  );
  static const askSame = AppString(
    'ask.same',
    en: 'That is the same as @other (@was).',
    bn: 'এটি @other-এর (@was) সমান।',
  );
  static const askCashflow = AppString(
    'ask.cashflow',
    en: '@period: income @income, spending @expense, left @net.',
    bn: '@period: আয় @income, খরচ @expense, বাকি @net।',
  );
  static const askSpentPercent = AppString(
    'ask.spentPercent',
    en: 'You spent @percent% of your income.',
    bn: 'আপনি আয়ের @percent% খরচ করেছেন।',
  );
  static const askWhereMoney = AppString(
    'ask.whereMoney',
    en: 'Where your money went @period:',
    bn: '@period আপনার টাকা কোথায় গেছে:',
  );
  static const askNoTopic = AppString(
    'ask.noTopic',
    en: 'No topic',
    bn: 'বিষয় লেখা নেই',
  );
  static const askWhereTime = AppString(
    'ask.whereTime',
    en: 'Where your time went @period:',
    bn: '@period আপনার সময় কোথায় গেছে:',
  );
  static const askLatestExpenses = AppString(
    'ask.latestExpenses',
    en: 'Your expenses @period:',
    bn: '@period আপনার খরচ:',
  );
  static const askBalances = AppString(
    'ask.balances',
    en: 'Your balances:',
    bn: 'আপনার ব্যালেন্স:',
  );
  static const askAverageMoney = AppString(
    'ask.averageMoney',
    en: 'You spent @amount @rate on average @period.',
    bn: '@period গড়ে @rate আপনি @amount খরচ করেছেন।',
  );
  static const askPerDay = AppString('ask.perDay', en: 'a day', bn: 'প্রতিদিন');
  static const askPerWeek = AppString(
    'ask.perWeek',
    en: 'a week',
    bn: 'প্রতি সপ্তাহে',
  );
  static const askPerMonth = AppString(
    'ask.perMonth',
    en: 'a month',
    bn: 'প্রতি মাসে',
  );
  static const askTracked = AppString(
    'ask.tracked',
    en: 'You tracked @duration @period.',
    bn: '@period আপনি @duration সময় লিখেছেন।',
  );
  static const askTrackedOn = AppString(
    'ask.trackedOn',
    en: 'You spent @duration on @name @period.',
    bn: '@period @name-এ আপনি @duration সময় দিয়েছেন।',
  );
  static const askTrackedMore = AppString(
    'ask.trackedMore',
    en: 'That is @duration more than @other (@was).',
    bn: 'এটি @other-এর (@was) চেয়ে @duration বেশি।',
  );
  static const askTrackedLess = AppString(
    'ask.trackedLess',
    en: 'That is @duration less than @other (@was).',
    bn: 'এটি @other-এর (@was) চেয়ে @duration কম।',
  );
  static const askAverageTime = AppString(
    'ask.averageTime',
    en: 'You tracked @duration @rate on average @period.',
    bn: '@period গড়ে @rate আপনি @duration সময় লিখেছেন।',
  );
  static const askLongestEntries = AppString(
    'ask.longestEntries',
    en: 'Your longest entries @period:',
    bn: '@period আপনার সবচেয়ে লম্বা এন্ট্রি:',
  );
  static const askLatestEntries = AppString(
    'ask.latestEntries',
    en: 'Your latest time entries:',
    bn: 'আপনার সর্বশেষ সময়ের এন্ট্রি:',
  );
  static const askSleepTotal = AppString(
    'ask.sleepTotal',
    en: 'You slept @duration @period.',
    bn: '@period আপনি @duration ঘুমিয়েছেন।',
  );
  static const askSleepAverage = AppString(
    'ask.sleepAverage',
    en: 'You slept @duration a night on average @period.',
    bn: '@period গড়ে আপনি রাতে @duration ঘুমিয়েছেন।',
  );
  static const askSleepShortest = AppString(
    'ask.sleepShortest',
    en: 'Your shortest night @period was @duration (@day).',
    bn: '@period আপনার সবচেয়ে কম ঘুম ছিল @duration (@day)।',
  );
  static const askStatLatest = AppString(
    'ask.statLatest',
    en: 'Your latest @metric was @value (@date).',
    bn: 'আপনার সর্বশেষ @metric ছিল @value (@date)।',
  );
  static const askStatAverage = AppString(
    'ask.statAverage',
    en: 'Your average @metric @period was @value.',
    bn: '@period আপনার গড় @metric ছিল @value।',
  );
  static const askStatHighest = AppString(
    'ask.statHighest',
    en: 'Your highest @metric @period was @value (@date).',
    bn: '@period আপনার সর্বোচ্চ @metric ছিল @value (@date)।',
  );
  static const askStatLowest = AppString(
    'ask.statLowest',
    en: 'Your lowest @metric @period was @value (@date).',
    bn: '@period আপনার সর্বনিম্ন @metric ছিল @value (@date)।',
  );
  static const askStatCount = AppString(
    'ask.statCount',
    en: 'You recorded @metric @n times @period.',
    bn: '@period আপনি @metric @n বার লিখেছেন।',
  );
  static const askStatChangeUp = AppString(
    'ask.statChangeUp',
    en: 'Your @metric went up by @change @period (now @value).',
    bn: '@period আপনার @metric @change বেড়েছে (এখন @value)।',
  );
  static const askStatChangeDown = AppString(
    'ask.statChangeDown',
    en: 'Your @metric went down by @change @period (now @value).',
    bn: '@period আপনার @metric @change কমেছে (এখন @value)।',
  );
  static const askStatChangeNone = AppString(
    'ask.statChangeNone',
    en: 'Your @metric did not change @period (@value).',
    bn: '@period আপনার @metric বদলায়নি (@value)।',
  );
  static const askExercise = AppString(
    'ask.exercise',
    en: 'You exercised for @duration on @days days @period@distance.',
    bn: '@period আপনি @days দিনে মোট @duration ব্যায়াম করেছেন@distance।',
  );
  static const askExerciseDistance = AppString(
    'ask.exerciseDistance',
    en: ' and covered @km km',
    bn: ' এবং @km কিমি পথ গেছেন',
  );
  static const askReadings = AppString(
    'ask.readings',
    en: 'Your @metric readings @period:',
    bn: '@period আপনার @metric রিডিং:',
  );
  static const askUnknownName = AppString(
    'ask.unknownName',
    en: 'You have nothing called “@name” in your records. Check the name, or add it first.',
    bn: 'আপনার রেকর্ডে “@name” নামে কিছু নেই। নামটি দেখুন, অথবা আগে যোগ করুন।',
  );
  static const askForecast = AppString(
    'ask.forecast',
    en: 'By the end of this month you will have spent about @amount.',
    bn: 'এই মাসের শেষে আপনার মোট খরচ হবে আনুমানিক @amount।',
  );
  static const askForecastSpent = AppString(
    'ask.forecast.spent',
    en: 'Spent so far: @amount.',
    bn: 'এখন পর্যন্ত খরচ: @amount।',
  );
  static const askForecastPace = AppString(
    'ask.forecast.pace',
    en: 'Your usual day: @amount. Days left: @days.',
    bn: 'দিনে সাধারণত খরচ: @amount। বাকি আছে @days দিন।',
  );
  static const askForecastOneOffs = AppString(
    'ask.forecast.oneOffs',
    en: 'Big one-time payments left out of the daily figure: @n.',
    bn: 'দৈনিক হিসাবে ধরা হয়নি এমন বড় এককালীন খরচ: @n টি।',
  );
  static const askForecastLeft = AppString(
    'ask.forecast.left',
    en: 'Money left in your accounts then: about @amount.',
    bn: 'তখন আপনার অ্যাকাউন্টগুলোতে থাকবে আনুমানিক @amount।',
  );
  static const askForecastShort = AppString(
    'ask.forecast.short',
    en: 'At this pace you would be @amount short.',
    bn: 'এই গতিতে চললে @amount কম পড়বে।',
  );
  static const askForecastNoBalance = AppString(
    'ask.forecast.noBalance',
    en: 'Add your account balances to see how much will be left.',
    bn: 'কত থাকবে দেখতে অ্যাকাউন্টের ব্যালেন্স যোগ করুন।',
  );
  static const askForecastOverBudget = AppString(
    'ask.forecast.overBudget',
    en: 'Your monthly budget is @budget: about @amount over.',
    bn: 'মাসিক বাজেট @budget: আনুমানিক @amount বেশি হবে।',
  );
  static const askForecastUnderBudget = AppString(
    'ask.forecast.underBudget',
    en: 'Your monthly budget is @budget: about @amount to spare.',
    bn: 'মাসিক বাজেট @budget: আনুমানিক @amount বেঁচে যাবে।',
  );
  static const askForecastTooSoon = AppString(
    'ask.forecast.tooSoon',
    en: 'I need at least 3 days of spending records before I can forecast.',
    bn: 'আগাম হিসাব করতে অন্তত ৩ দিনের খরচের রেকর্ড লাগবে।',
  );
  static const askAffordNoPrice = AppString(
    'ask.afford.noPrice',
    en: 'How much is it? For example: can I afford 3000?',
    bn: 'দাম কত? যেমন: আমি কি ৩০০০ টাকার জিনিস কিনতে পারি?',
  );
  static const askAffordNoBalance = AppString(
    'ask.afford.noBalance',
    en: 'Add your account balances so I can tell whether you can afford it.',
    bn: 'কিনতে পারবেন কিনা বলার জন্য অ্যাকাউন্টের ব্যালেন্স যোগ করুন।',
  );
  static const askAffordNo = AppString(
    'ask.afford.no',
    en: 'Not now: your accounts hold only @have.',
    bn: 'এখন নয়: আপনার অ্যাকাউন্টে আছে মাত্র @have।',
  );
  static const askAffordTight = AppString(
    'ask.afford.tight',
    en: 'You have the money, but at your usual pace you would be @amount short before the month ends.',
    bn: 'টাকা আছে, কিন্তু সাধারণ গতিতে খরচ চললে মাস শেষের আগে @amount কম পড়বে।',
  );
  static const askAffordNow = AppString(
    'ask.afford.now',
    en: 'Yes, you have the money: @amount would be left now.',
    bn: 'হ্যাঁ, টাকা আছে: এখনই থাকবে @amount।',
  );
  static const askAffordYes = AppString(
    'ask.afford.yes',
    en: 'Yes. About @amount would be left at month end.',
    bn: 'হ্যাঁ। মাস শেষে আনুমানিক @amount থাকবে।',
  );
  static const askAffordHave = AppString(
    'ask.afford.have',
    en: 'In your accounts now: @amount.',
    bn: 'এখন অ্যাকাউন্টে আছে: @amount।',
  );
  static const askAffordToCome = AppString(
    'ask.afford.toCome',
    en: 'Usual spending until month end: about @amount.',
    bn: 'মাস শেষ পর্যন্ত সাধারণ খরচ: আনুমানিক @amount।',
  );
  static const askAffordNoPace = AppString(
    'ask.afford.noPace',
    en: 'I do not know your usual daily spending yet.',
    bn: 'আপনার দৈনিক সাধারণ খরচ এখনো জানি না।',
  );
  static const askAffordOverBudget = AppString(
    'ask.afford.overBudget',
    en: 'It would take you @amount over your monthly budget.',
    bn: 'এটা কিনলে মাসিক বাজেট @amount ছাড়িয়ে যাবে।',
  );
  static const askAffordInBudget = AppString(
    'ask.afford.inBudget',
    en: 'It fits your monthly budget.',
    bn: 'মাসিক বাজেটের মধ্যেই থাকবে।',
  );
  static const askAffordIncomePart = AppString(
    'ask.afford.incomePart',
    en: 'That is about @percent% of your usual monthly income (@income).',
    bn: 'এটা আপনার মাসের সাধারণ আয়ের (@income) প্রায় @percent%।',
  );
  static const askAffordIncomeMonths = AppString(
    'ask.afford.incomeMonths',
    en: 'That is about @months× your usual monthly income (@income).',
    bn: 'এটা আপনার মাসের সাধারণ আয়ের (@income) প্রায় @months গুণ।',
  );
  static const askAffordSaves = AppString(
    'ask.afford.saves',
    en: 'You usually save about @amount a month.',
    bn: 'আপনি সাধারণত মাসে প্রায় @amount জমান।',
  );
  static const askAffordSavesMonths = AppString(
    'ask.afford.savesMonths',
    en: 'You usually save about @amount a month, so the missing @missing would take about @months months.',
    bn: 'আপনি সাধারণত মাসে প্রায় @amount জমান, তাই ঘাটতি @missing পূরণ করতে প্রায় @months মাস লাগবে।',
  );
  static const askAffordSavesOneMonth = AppString(
    'ask.afford.savesOneMonth',
    en: 'You usually save about @amount a month, so the missing @missing would take about 1 month.',
    bn: 'আপনি সাধারণত মাসে প্রায় @amount জমান, তাই ঘাটতি @missing পূরণ করতে প্রায় ১ মাস লাগবে।',
  );
  // ---- Google Play edition wording (no medical features) ------------------
  static const askUnsupportedPlay = AppString(
    'ask.unsupported.play',
    en: 'I can\'t answer that yet. I can help with your money, time, sleep, weight and exercise.',
    bn: 'এটার উত্তর আমি এখনো দিতে পারি না। আমি আপনার টাকা, সময়, ঘুম, ওজন ও ব্যায়াম নিয়ে সাহায্য করতে পারি।',
  );
  static const quickHintPlay = AppString(
    'quick.hint.play',
    en: 'Lunch 12, studied 2 hours, weight 70 kg',
    bn: 'দুপুরে ভাত ১২, ২ ঘণ্টা পড়েছি, ওজন ৭০ কেজি',
  );
  static const demoHealthInputPlay = AppString(
    'demo.health.input.play',
    en: 'Weight 70 kg',
    bn: 'ওজন ৭০ কেজি',
  );
  static const demoHealthTitlePlay = AppString(
    'demo.health.title.play',
    en: 'Weight',
    bn: 'ওজন',
  );
  static const demoHealthDetailPlay = AppString(
    'demo.health.detail.play',
    en: '70 kg',
    bn: '৭০ কেজি',
  );
  static const moduleHealthDescPlay = AppString(
    'module.health.desc.play',
    en: 'Sleep, food, walking, weight',
    bn: 'ঘুম, খাবার, হাঁটা, ওজন',
  );
  static const documentsEmptyBodyPlay = AppString(
    'documents.emptyBody.play',
    en: 'Type or paste a note, a bill or a list. Then ask about it in the chat, for example "What did I write about the electricity bill?".',
    bn: 'নোট, বিল বা তালিকা লিখুন বা পেস্ট করুন। তারপর চ্যাটে জিজ্ঞেস করুন, যেমন "বিদ্যুৎ বিল নিয়ে কী লিখেছিলাম?"।',
  );
  static const settingsDocumentsDescPlay = AppString(
    'settings.documentsDesc.play',
    en: 'Notes and lists you can ask about',
    bn: 'নোট ও তালিকা, যা নিয়ে প্রশ্ন করা যায়',
  );

  static const askAffordNoSaving = AppString(
    'ask.afford.noSaving',
    en: 'In recent months you spent all you earned, so nothing was left to save.',
    bn: 'সাম্প্রতিক মাসগুলোতে যা আয় করেছেন সবই খরচ হয়েছে, জমানোর মতো কিছু থাকেনি।',
  );
  static const askItemSpent = AppString(
    'ask.item.spent',
    en: 'You spent @amount on @item @period (@n times).',
    bn: '@period @item এর জন্য খরচ হয়েছে @amount (@n বার)।',
  );
  static const askItemPrices = AppString(
    'ask.item.prices',
    en: 'What you paid for @item, newest first:',
    bn: '@item কিনতে যা দিয়েছেন, নতুনটি আগে:',
  );
  static const askItemEach = AppString(
    'ask.item.each',
    en: '@amount each',
    bn: 'প্রতিটি @amount',
  );
  static const askItemNone = AppString(
    'ask.item.none',
    en: 'I found no purchase of that @period.',
    bn: '@period এমন কিছু কেনার রেকর্ড পাইনি।',
  );
  static const askChangeMore = AppString(
    'ask.change.more',
    en: 'You spent @now @period and @before the time before: @amount more.',
    bn: '@period খরচ @now, আগেরবার ছিল @before: @amount বেশি।',
  );
  static const askChangeLess = AppString(
    'ask.change.less',
    en: 'You spent @now @period and @before the time before: @amount less.',
    bn: '@period খরচ @now, আগেরবার ছিল @before: @amount কম।',
  );
  static const askChangeSame = AppString(
    'ask.change.same',
    en: 'You spent @now @period, the same as the time before.',
    bn: '@period খরচ @now, আগেরবারের সমান।',
  );
  static const askChangeSameDays = AppString(
    'ask.change.sameDays',
    en: 'Both count the same number of days.',
    bn: 'দুটোতেই সমান সংখ্যক দিন ধরা হয়েছে।',
  );
  static const askChangeRow = AppString(
    'ask.change.row',
    en: '@name: @sign@amount (@now, was @before)',
    bn: '@name: @sign@amount (এখন @now, আগে @before)',
  );
  static const askChangeBiggest = AppString(
    'ask.change.biggest',
    en: 'Biggest single expense: @what',
    bn: 'সবচেয়ে বড় একক খরচ: @what',
  );
  static const askChangeNothingBefore = AppString(
    'ask.change.nothingBefore',
    en: 'You spent @amount @period. I have no spending from the time before to compare with.',
    bn: '@period খরচ @amount। তুলনা করার মতো আগের কোনো খরচ নেই।',
  );
  static const askUnsupported = AppString(
    'ask.unsupported',
    en: 'I can\'t answer that yet. I can help with your money, time, sleep, blood pressure, sugar, weight and exercise.',
    bn: 'এটার উত্তর আমি এখনো দিতে পারি না। আমি আপনার টাকা, সময়, ঘুম, প্রেশার, সুগার, ওজন ও ব্যায়াম নিয়ে সাহায্য করতে পারি।',
  );
  static const settingsDocuments = AppString(
    'settings.documents',
    en: 'My documents',
    bn: 'আমার ডকুমেন্ট',
  );
  static const settingsDocumentsDesc = AppString(
    'settings.documentsDesc',
    en: 'Prescriptions, reports and notes you can ask about',
    bn: 'প্রেসক্রিপশন, রিপোর্ট ও নোট, যা নিয়ে প্রশ্ন করা যায়',
  );
  static const documentsAddLabel = AppString(
    'documents.addLabel',
    en: 'New document',
    bn: 'নতুন ডকুমেন্ট',
  );
  static const documentsPrivacy = AppString(
    'documents.privacy',
    en: 'Stays on this phone, in the encrypted database. Nothing is uploaded.',
    bn: 'শুধু এই ফোনের এনক্রিপ্টেড ডাটাবেসে থাকে। কিছু আপলোড হয় না।',
  );
  static const documentsEmptyTitle = AppString(
    'documents.emptyTitle',
    en: 'No documents yet',
    bn: 'এখনো কোনো ডকুমেন্ট নেই',
  );
  static const documentsEmptyBody = AppString(
    'documents.emptyBody',
    en: 'Type or paste a prescription, a lab report or a note. Then ask about it in the chat, for example "What did the doctor say about my sugar?".',
    bn: 'প্রেসক্রিপশন, ল্যাব রিপোর্ট বা নোট লিখুন বা পেস্ট করুন। তারপর চ্যাটে জিজ্ঞেস করুন, যেমন "ডাক্তার সুগার নিয়ে কী বলেছেন?"।',
  );
  static const documentTypePrescription = AppString(
    'document.type.prescription',
    en: 'Prescription',
    bn: 'প্রেসক্রিপশন',
  );
  static const documentTypeReport = AppString(
    'document.type.report',
    en: 'Report',
    bn: 'রিপোর্ট',
  );
  static const documentTypeNote = AppString(
    'document.type.note',
    en: 'Note',
    bn: 'নোট',
  );
  static const documentFormAdd = AppString(
    'document.form.add',
    en: 'New document',
    bn: 'নতুন ডকুমেন্ট',
  );
  static const documentFormEdit = AppString(
    'document.form.edit',
    en: 'Edit document',
    bn: 'ডকুমেন্ট বদলান',
  );
  static const documentFieldType = AppString(
    'document.field.type',
    en: 'Kind',
    bn: 'ধরন',
  );
  static const documentFieldTitle = AppString(
    'document.field.title',
    en: 'Title',
    bn: 'শিরোনাম',
  );
  static const documentHintTitle = AppString(
    'document.hint.title',
    en: 'e.g. Dr Rahman, 12 December',
    bn: 'যেমন ডাঃ রহমান, ১২ ডিসেম্বর',
  );
  static const documentFieldBody = AppString(
    'document.field.body',
    en: 'Text',
    bn: 'লেখা',
  );
  static const documentHintBody = AppString(
    'document.hint.body',
    en: 'Type or paste the text here',
    bn: 'এখানে লিখুন বা পেস্ট করুন',
  );
  static const documentErrTitleEmpty = AppString(
    'document.err.titleEmpty',
    en: 'Give it a title.',
    bn: 'একটি শিরোনাম দিন।',
  );
  static const documentErrTitleLong = AppString(
    'document.err.titleLong',
    en: 'The title can have at most @max letters.',
    bn: 'শিরোনামে সর্বোচ্চ @max অক্ষর থাকতে পারে।',
  );
  static const documentErrBodyEmpty = AppString(
    'document.err.bodyEmpty',
    en: 'Write or paste some text.',
    bn: 'কিছু লিখুন বা পেস্ট করুন।',
  );
  static const documentErrBodyLong = AppString(
    'document.err.bodyLong',
    en: 'The text can have at most @max letters. Split it into two documents.',
    bn: 'লেখায় সর্বোচ্চ @max অক্ষর থাকতে পারে। দুটি ডকুমেন্টে ভাগ করুন।',
  );
  static const documentErrNotFound = AppString(
    'document.err.notFound',
    en: 'This document no longer exists.',
    bn: 'এই ডকুমেন্টটি আর নেই।',
  );
  static const documentDeleteTitle = AppString(
    'document.delete.title',
    en: 'Delete this document?',
    bn: 'এই ডকুমেন্ট মুছবেন?',
  );
  static const documentDeleteBody = AppString(
    'document.delete.body',
    en: 'It is removed from this phone for good, together with its search index. This cannot be undone.',
    bn: 'এটি সার্চ ইনডেক্সসহ এই ফোন থেকে চিরতরে মুছে যাবে। আর ফেরানো যাবে না।',
  );
  static const documentDelete = AppString(
    'document.delete',
    en: 'Delete document',
    bn: 'ডকুমেন্ট মুছুন',
  );
  static const askDocsFound = AppString(
    'ask.docsFound',
    en: 'This is what your documents say:',
    bn: 'আপনার ডকুমেন্টে এটা পেয়েছি:',
  );
  static const askDocsNone = AppString(
    'ask.docsNone',
    en: 'I found nothing about that in your documents.',
    bn: 'এ বিষয়ে আপনার ডকুমেন্টে কিছু পাইনি।',
  );
  static const askBudgetWithin = AppString(
    'ask.budget.within',
    en: 'Yes, you are within your budget @period:',
    bn: 'হ্যাঁ, @period আপনি বাজেটের মধ্যে আছেন:',
  );
  static const askBudgetNear = AppString(
    'ask.budget.near',
    en: 'You are within your budget @period, but nearly at the limit:',
    bn: '@period আপনি বাজেটের মধ্যে আছেন, তবে সীমার প্রায় কাছে:',
  );
  static const askBudgetOver = AppString(
    'ask.budget.over',
    en: 'No, you are over a budget @period:',
    bn: 'না, @period একটি বাজেট ছাড়িয়ে গেছে:',
  );
  static const askGoalMet = AppString(
    'ask.goal.met',
    en: 'goal met',
    bn: 'লক্ষ্য পূরণ',
  );
  static const askGoalToGo = AppString(
    'ask.goal.toGo',
    en: '@amount to go',
    bn: 'আরও @amount বাকি',
  );
  static const askMedToday = AppString(
    'ask.med.today',
    en: 'Today: @done of @total doses taken.',
    bn: 'আজ: @total টির মধ্যে @done টি ডোজ খাওয়া হয়েছে।',
  );
  static const askMedNext = AppString(
    'ask.med.next',
    en: 'Your next dose:',
    bn: 'আপনার পরের ডোজ:',
  );
  static const askMedNextTomorrow = AppString(
    'ask.med.nextTomorrow',
    en: 'Nothing more today. Your next dose is tomorrow:',
    bn: 'আজ আর কিছু নেই। পরের ডোজ কাল:',
  );
  static const askMedNoNext = AppString(
    'ask.med.noNext',
    en: 'You have no upcoming doses in your medicine list.',
    bn: 'আপনার ওষুধের তালিকায় আসন্ন কোনো ডোজ নেই।',
  );
  static const askMedAdherence = AppString(
    'ask.med.adherence',
    en: 'In your records @period you took @percent% of your doses.',
    bn: 'আপনার রেকর্ডে @period আপনি @percent% ডোজ খেয়েছেন।',
  );
  static const askSteps = AppString(
    'ask.steps',
    en: 'You walked @steps steps @period.',
    bn: '@period আপনি @steps ধাপ হেঁটেছেন।',
  );
  static const askStepsAverage = AppString(
    'ask.steps.average',
    en: 'You walked about @steps steps a day @period.',
    bn: '@period আপনি দিনে গড়ে প্রায় @steps ধাপ হেঁটেছেন।',
  );
  static const askStepsDays = AppString(
    'ask.steps.days',
    en: 'Counted over @days days that have a step count.',
    bn: 'যে @days দিনের ধাপের হিসাব আছে সেগুলো ধরে।',
  );
  static const askStepsBest = AppString(
    'ask.steps.best',
    en: 'Your most steps @period: @steps, on @day.',
    bn: '@period সবচেয়ে বেশি ধাপ: @steps, @day।',
  );
  static const askStepsGoalLeft = AppString(
    'ask.steps.goalLeft',
    en: 'Your daily goal is @goal steps: @left to go.',
    bn: 'আপনার দৈনিক লক্ষ্য @goal ধাপ: আরও @left বাকি।',
  );
  static const askStepsGoalMet = AppString(
    'ask.steps.goalMet',
    en: 'Your daily goal of @goal steps is met.',
    bn: 'আপনার দৈনিক @goal ধাপের লক্ষ্য পূরণ হয়েছে।',
  );
  static const askStepsMore = AppString(
    'ask.steps.more',
    en: '@steps more than @other (@was).',
    bn: '@other (@was) থেকে @steps বেশি।',
  );
  static const askStepsLess = AppString(
    'ask.steps.less',
    en: '@steps fewer than @other (@was).',
    bn: '@other (@was) থেকে @steps কম।',
  );
  static const askStepsSame = AppString(
    'ask.steps.same',
    en: 'The same as @other (@was).',
    bn: '@other (@was)-এর সমান।',
  );
  static const askStepsNone = AppString(
    'ask.steps.none',
    en: 'No steps have been counted yet. Switch on step counting in Health and I can tell you.',
    bn: 'এখনো কোনো ধাপ গোনা হয়নি। স্বাস্থ্য অংশে ধাপ গোনা চালু করলে আমি বলতে পারব।',
  );
  static const askNotUnderstood = AppString(
    'ask.notUnderstood',
    en: 'I could not understand that question. Try: How much did I spend on food this month?',
    bn: 'প্রশ্নটা বুঝতে পারিনি। এভাবে জিজ্ঞেস করুন: এই মাসে খাবারে কত খরচ হয়েছে?',
  );
  static const askMetricBp = AppString(
    'ask.metricBp',
    en: 'blood pressure',
    bn: 'রক্তচাপ',
  );
  static const askMetricGlucose = AppString(
    'ask.metricGlucose',
    en: 'blood sugar',
    bn: 'রক্তে সুগার',
  );
  static const askMetricWeight = AppString(
    'ask.metricWeight',
    en: 'weight',
    bn: 'ওজন',
  );
  static const askMetricHeart = AppString(
    'ask.metricHeart',
    en: 'heart rate',
    bn: 'হার্ট রেট',
  );

  static const aiMissingTitle = AppString(
    'ai.missingTitle',
    en: 'AI model is not downloaded',
    bn: 'এআই মডেল ডাউনলোড করা হয়নি',
  );

  static const aiReasonStorage = AppString(
    'ai.reasonStorage',
    en: 'There is not enough free space on this phone. The model needs about @size free.',
    bn: 'এই ফোনে যথেষ্ট খালি জায়গা নেই। মডেলটির জন্য প্রায় @size খালি জায়গা লাগবে।',
  );

  static const aiReasonRam = AppString(
    'ai.reasonRam',
    en: 'This phone does not have enough memory to run the model.',
    bn: 'মডেলটি চালানোর মতো মেমোরি এই ফোনে নেই।',
  );

  static const aiReasonDamaged = AppString(
    'ai.reasonDamaged',
    en: 'The downloaded file was damaged. Try again.',
    bn: 'ডাউনলোড করা ফাইলটি নষ্ট ছিল। আবার চেষ্টা করুন।',
  );

  static const aiReasonServer = AppString(
    'ai.reasonServer',
    en: 'The download server did not answer. Try again later.',
    bn: 'ডাউনলোড সার্ভার সাড়া দেয়নি। পরে আবার চেষ্টা করুন।',
  );

  static const aiNote = AppString(
    'ai.note',
    en: 'Simple questions still work. Harder messages need the AI model.',
    bn: 'সহজ প্রশ্ন এখনও কাজ করবে। কঠিন বার্তার জন্য এআই মডেল লাগবে।',
  );

  static const aiDownloadingTitle = AppString(
    'ai.downloadingTitle',
    en: 'AI model is downloading',
    bn: 'এআই মডেল ডাউনলোড হচ্ছে',
  );

  static const aiDownloadingLine = AppString(
    'ai.downloadingLine',
    en: '@percent% done. You can keep using the app.',
    bn: '@percent% হয়েছে। আপনি অ্যাপ ব্যবহার চালিয়ে যেতে পারেন।',
  );

  static const aiVerifyingTitle = AppString(
    'ai.verifyingTitle',
    en: 'Checking the AI model',
    bn: 'এআই মডেল যাচাই করা হচ্ছে',
  );

  static const aiWaitingWifiTitle = AppString(
    'ai.waitingWifiTitle',
    en: 'AI model is waiting for Wi-Fi',
    bn: 'এআই মডেল ওয়াই-ফাইয়ের জন্য অপেক্ষা করছে',
  );

  static const aiWaitingWifiLine = AppString(
    'ai.waitingWifiLine',
    en: 'The model is about @size. Connect to Wi-Fi, or download on mobile data.',
    bn: 'মডেলটি প্রায় @size। ওয়াই-ফাইতে যুক্ত হন, অথবা মোবাইল ডেটায় ডাউনলোড করুন।',
  );

  static const aiWaitingConnTitle = AppString(
    'ai.waitingConnTitle',
    en: 'AI model download is paused',
    bn: 'এআই মডেল ডাউনলোড থেমে আছে',
  );

  static const aiWaitingConnLine = AppString(
    'ai.waitingConnLine',
    en: 'There is no internet. It carries on when you are online.',
    bn: 'ইন্টারনেট নেই। অনলাইনে এলে আবার চলবে।',
  );

  static const aiPausedLine = AppString(
    'ai.pausedLine',
    en: 'Tap Continue to carry on.',
    bn: 'চালিয়ে যেতে "চালিয়ে যান" চাপুন।',
  );

  static const aiActionMobile = AppString(
    'ai.actionMobile',
    en: 'Use mobile data',
    bn: 'মোবাইল ডেটা ব্যবহার করুন',
  );

  static const aiActionContinue = AppString(
    'ai.actionContinue',
    en: 'Continue',
    bn: 'চালিয়ে যান',
  );

  static const aiNoticeTitle = AppString(
    'ai.noticeTitle',
    en: 'AI model cannot be downloaded',
    bn: 'এআই মডেল ডাউনলোড করা যাচ্ছে না',
  );

  static const aiNoticeBody = AppString(
    'ai.noticeBody',
    en: 'You can still use LifeOS as a normal app: your records, reports and simple questions work. Harder typed messages in Add will not be understood. You can try again later in Settings, AI model.',
    bn: 'আপনি LifeOS সাধারণ অ্যাপ হিসেবেই ব্যবহার করতে পারবেন: আপনার রেকর্ড, রিপোর্ট ও সহজ প্রশ্ন কাজ করবে। যোগ করার সময় কঠিন লেখা বোঝা যাবে না। পরে সেটিংস > এআই মডেল থেকে আবার চেষ্টা করতে পারবেন।',
  );

  static const aiNoticeConfirm = AppString(
    'ai.noticeConfirm',
    en: 'Continue without AI',
    bn: 'এআই ছাড়াই চালিয়ে যান',
  );

  static const aiNoticeSettings = AppString(
    'ai.noticeSettings',
    en: 'AI model settings',
    bn: 'এআই মডেলের সেটিংস',
  );

  static const aiNotDownloadedLine = AppString(
    'ai.notDownloadedLine',
    en: 'Download it to use every AI feature.',
    bn: 'সব এআই সুবিধা পেতে এটি ডাউনলোড করুন।',
  );

  static const aiActionDownload = AppString(
    'ai.actionDownload',
    en: 'Download',
    bn: 'ডাউনলোড',
  );

  /// Every string, so they can be registered and checked. A test makes sure
  /// nothing declared above is missing from this list.
  static const List<AppString> all = [
    logoLabel,
    comingSoon,
    tryAgain,
    aiAssistant,
    aiShort,
    exitTitle,
    exitBody,
    exitStay,
    exitConfirm,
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
    settingsTitle,
    settingsSubtitle,
    settingsLabel,
    settingsAccounts,
    settingsAccountsDesc,
    settingsCategories,
    settingsCategoriesDesc,
    cashAccount,
    accountsTitle,
    accountsSubtitle,
    accountsTotal,
    accountsAlso,
    accountsAdd,
    accountsEmpty,
    accountsArchived,
    accountTypeCash,
    accountTypeMobile,
    accountTypeBank,
    accountTypeOther,
    accountFormAdd,
    accountFormEdit,
    accountFormSubtitle,
    fieldAccountName,
    hintAccountName,
    fieldAccountType,
    fieldOpening,
    hintOpening,
    fieldCurrency,
    currencyLocked,
    suggestedNames,
    save,
    archiveAccount,
    unarchiveAccount,
    archiveAccountNote,
    errNameEmpty,
    errNameTooLong,
    errNameTaken,
    errAmountInvalid,
    errAmountDecimals,
    errAmountTooLarge,
    errSaveFailed,
    categoriesTitle,
    categoriesSubtitle,
    segExpense,
    segIncome,
    categoryAdd,
    categoryEdit,
    fieldCategoryName,
    hintCategoryName,
    fieldIcon,
    fieldColour,
    categoryBuiltInNote,
    hideCategory,
    showCategory,
    categoriesHidden,
    categoriesEmpty,
    catFood,
    catGroceries,
    catTransport,
    catBills,
    catShopping,
    catHealth,
    catEducation,
    catEntertainment,
    catRent,
    catOtherExpense,
    catSalary,
    catBusiness,
    catGift,
    catOtherIncome,
    errAmountNotPositive,
    errAccountUnavailable,
    errCategoryUnavailable,
    errCategoryMismatch,
    errSameAccount,
    errDifferentCurrency,
    errFutureDate,
    errNoteTooLong,
    errItemInvalid,
    errBudgetExists,
    segAll,
    segTransfers,
    segExpenses,
    segTransfer,
    moneyTotalBalance,
    moneyIncome,
    moneySpent,
    moneyToday,
    moneyYesterday,
    moneyEmptyMonth,
    moneyEmptySearch,
    moneySearchHint,
    moneySearchLabel,
    moneySearchClose,
    moneyPrevMonth,
    moneyNextMonth,
    moneyAddLabel,
    moneyTransferNote,
    txAddExpense,
    txAddIncome,
    txAddTransfer,
    txEditExpense,
    txEditIncome,
    txEditTransfer,
    txFieldAmount,
    txFieldCategory,
    txFieldAccount,
    txFieldFrom,
    txFieldTo,
    txFieldDate,
    txFieldNote,
    txHintNote,
    txPickAccount,
    txDelete,
    txDeleteTitle,
    txDeleteBody,
    txDeleteTransferBody,
    txNoAccounts,
    txNoCategories,
    txTodayShort,
    itemsTitle,
    itemsOptional,
    itemsAdd,
    itemsAddTitle,
    itemsEditTitle,
    itemFieldName,
    itemHintName,
    itemFieldQuantity,
    itemFieldUnit,
    itemFieldPrice,
    itemRemove,
    itemUnitNone,
    itemsDisagree,
    itemQuantityInvalid,
    unitPcs,
    unitHali,
    unitDozen,
    unitTray,
    unitKg,
    unitGram,
    unitPao,
    unitLitre,
    unitMl,
    unitPacket,
    unitOther,
    month01,
    month02,
    month03,
    month04,
    month05,
    month06,
    month07,
    month08,
    month09,
    month10,
    month11,
    month12,
    settingsWeekStart,
    settingsWeekStartDesc,
    lockWelcome,
    lockEnterPin,
    lockWrongPin,
    lockWait,
    lockForgot,
    lockConfirmReason,
    lockNotConfirmed,
    lockChooseTitle,
    lockChooseSub,
    lockConfirmTitle,
    lockConfirmSub,
    lockMismatch,
    lockCurrentTitle,
    lockDisableTitle,
    lockNeedPhoneLock,
    lockIsOn,
    lockIsOff,
    lockChanged,
    lockDigits,
    lockDelete,
    settingsAppLock,
    settingsAppLockDesc,
    settingsChangePin,
    settingsChangePinDesc,
    settingsSecMoney,
    settingsSecLife,
    settingsSecAssistant,
    settingsSecApp,
    pickWeekStart,
    dayMonday,
    dayTuesday,
    dayWednesday,
    dayThursday,
    dayFriday,
    daySaturday,
    daySunday,
    settingsBudgets,
    settingsBudgetsDesc,
    budgetsTitle,
    segMonthly,
    segWeekly,
    budgetTotalTitle,
    budgetAllSpending,
    budgetLeft,
    budgetOver,
    budgetPercentUsed,
    budgetDay,
    budgetPace,
    budgetsEmpty,
    budgetsAdd,
    budgetFormAdd,
    budgetFormEdit,
    fieldBudgetFor,
    fieldBudgetLimit,
    fieldBudgetPeriod,
    budgetPickFor,
    budgetDelete,
    budgetDeleteTitle,
    budgetDeleteBody,
    budgetFixedNote,
    moneyBudgetTitle,
    moneyBudgetSet,
    moneyBudgetSetDesc,
    budgetAlertWarning,
    budgetAlertOver,
    reportsTitle,
    reportsLinkDesc,
    segSpending,
    segSavings,
    reportTotalSpent,
    reportTotalIncome,
    reportOther,
    reportNoData,
    reportMonthlySpending,
    reportMonthlyIncome,
    reportMonthlySavings,
    reportDeltaUp,
    reportDeltaDown,
    reportDeltaSame,
    reportSaved,
    reportKept,
    reportOverspent,
    reportDonutSemantics,
    reportBarSemantics,
    durUnitHour,
    durUnitMinute,
    timeDayTotal,
    timeWeekTotal,
    timePrevDay,
    timeNextDay,
    timeAddLabel,
    timeEmptyDay,
    timeFormAdd,
    timeFormEdit,
    timeFieldDuration,
    timeHintDuration,
    timeFieldTopic,
    timeHintTopic,
    timeSuggestions,
    timeNewCategory,
    timeNewCategoryTitle,
    timeCategoryName,
    timeCatLearning,
    timeCatWork,
    timeCatHobby,
    timeCatHousehold,
    timeCatCoding,
    timeCatOfficeWork,
    timeCatReading,
    timeCatSideProject,
    timeCatOther,
    timeErrDurationEmpty,
    timeErrDurationUnclear,
    timeErrDurationShort,
    timeErrDurationLong,
    timeErrTopicLong,
    timeErrNoteLong,
    timeErrFuture,
    timeErrCategory,
    timeErrNameEmpty,
    timeErrNameLong,
    timeErrNameTaken,
    timeMergeTitle,
    timeMergeBody,
    timeMergeAdd,
    timeMergeSeparate,
    timeOverTitle,
    timeOverBody,
    timeOverSave,
    timeOverBack,
    timeDeleteTitle,
    timeDeleteBody,
    timeDelete,
    timeReportsTitle,
    timeReportsLinkDesc,
    timeReportsPrevWeek,
    timeReportsNextWeek,
    timeReportsWeekTotal,
    timeReportsDeltaUp,
    timeReportsDeltaDown,
    timeReportsDeltaSame,
    timeReportsByDay,
    timeReportsByCategory,
    timeReportsNoTopic,
    timeReportsEmpty,
    timeReportsChartSemantics,
    timeReportsCategorySemantics,
    timeGoalTitle,
    timeGoalSet,
    timeGoalSetDesc,
    timeGoalProgress,
    timeGoalLeft,
    timeGoalMet,
    timeGoalField,
    timeGoalHint,
    timeGoalRemove,
    timeGoalErrTooLong,
    dayShortSat,
    dayShortSun,
    dayShortMon,
    dayShortTue,
    dayShortWed,
    dayShortThu,
    dayShortFri,
    healthKindBp,
    healthKindGlucose,
    healthKindWeight,
    healthKindHeight,
    healthKindHeartRate,
    healthKindSleep,
    healthKindExercise,
    healthLatest,
    healthRecent,
    healthEmpty,
    healthAddLabel,
    healthPickKind,
    healthNotYet,
    healthBmi,
    healthEstimate,
    healthNotice,
    healthFormAdd,
    healthFormEdit,
    healthFieldSystolic,
    healthFieldDiastolic,
    healthFieldPulse,
    healthFieldGlucose,
    healthFieldUnit,
    healthFieldContext,
    healthCtxFasting,
    healthCtxPostMeal,
    healthCtxRandom,
    healthFieldWeight,
    healthFieldHeight,
    healthFieldHeartRate,
    healthFieldTime,
    healthFieldBed,
    healthFieldWake,
    healthFieldQuality,
    healthFieldActivity,
    healthActWalking,
    healthActRunning,
    healthActCycling,
    healthActSwimming,
    healthActGym,
    healthActYoga,
    healthActOther,
    healthFieldIntensity,
    healthIntLight,
    healthIntModerate,
    healthIntVigorous,
    healthFieldDistance,
    healthFieldCalories,
    healthHintCalories,
    healthErrNumber,
    healthErrRange,
    healthErrBpOrder,
    healthErrSleepSame,
    healthErrFuture,
    healthDeleteTitle,
    healthDeleteBody,
    healthDelete,
    healthChartsTitle,
    healthChartsLinkDesc,
    healthRangeWeek,
    healthRangeMonth,
    healthRangeQuarter,
    healthRangeYear,
    healthChartsEmpty,
    healthStatAverage,
    healthStatLowest,
    healthStatHighest,
    healthStatCount,
    healthLegendTop,
    healthLegendBottom,
    healthChartSemantics,
    foodTitle,
    foodLinkDesc,
    foodAddLabel,
    foodEmpty,
    foodFormAdd,
    foodFormEdit,
    foodFieldType,
    foodBreakfast,
    foodLunch,
    foodDinner,
    foodSnack,
    foodFieldAmount,
    foodLittle,
    foodNormal,
    foodMuch,
    foodFieldItems,
    foodHintSearch,
    foodAddTyped,
    foodNoItems,
    foodTooMany,
    foodNameLong,
    foodRemoveItem,
    foodYourFoods,
    foodDeleteTitle,
    foodDeleteBody,
    foodDelete,
    foodTagHighSalt,
    foodTagHighSugar,
    foodTagHighCarb,
    foodTagFried,
    foodTagRedMeat,
    foodTagCaffeine,
    foodTagSpicy,
    foodTagDairy,
    medTitle,
    medLinkDesc,
    medAddLabel,
    medToday,
    medNone,
    medNothingToday,
    medMine,
    medTaken,
    medSkip,
    medUndo,
    medStateUpcoming,
    medStateDue,
    medStateTaken,
    medStateSkipped,
    medStateMissed,
    medFoodAny,
    medFoodBefore,
    medFoodAfter,
    medAdherence,
    medAdherenceValue,
    medAdherenceDetail,
    medAdherenceNone,
    medFormAdd,
    medFormEdit,
    medFieldName,
    medFieldDose,
    medHintDose,
    medFieldTimes,
    medMorning,
    medNoon,
    medNight,
    medAddTime,
    medFieldFood,
    medFieldStart,
    medFieldDays,
    medHintDays,
    medFieldRemind,
    medRemindOnNote,
    medRemindDenied,
    medErrName,
    medErrNameLong,
    medErrDoseLong,
    medErrNoTimes,
    medErrTooMany,
    medErrDays,
    medStop,
    medStopTitle,
    medStopBody,
    medReminderTitle,
    medChannelName,
    medChannelDesc,
    medEnds,
    medSummaryToday,
    homeBriefTitle,
    homeHeadlineEmpty,
    homeHeadlineOver,
    homeHeadlineMayOver,
    homeHeadlineWithin,
    homeHeadlineNothing,
    homeHeadlineDay,
    homeBriefSpent,
    homeBriefLogged,
    homeBriefExercise,
    homeBriefForecast,
    homeBriefNeedMore,
    homeChipWhy,
    homeChipWhere,
    homeChipWeek,
    homeAskWhy,
    homeAskWhere,
    homeAskWeek,
    homeNoticedTitle,
    homeNoticedNone,
    homeNoticedUp,
    homeNoticedDown,
    homeNoticedSleep,
    homeNoticedAllTime,
    homeNoticedGoalLeft,
    homeNoticedGoalMet,
    homeCardMoney,
    homeCardTime,
    homeCardHealth,
    homeCardExercise,
    homeBudgetUsed,
    homeBudgetLeft,
    homeBudgetOver,
    homeMonthSpent,
    homeDosesTaken,
    homeNextDose,
    homeAllTaken,
    homeNothingPending,
    homeGoalLeft,
    homeGoalMet,
    homeNoExercise,
    homeQuickHint,
    stepsTitle,
    stepsCount,
    stepsGoal,
    stepsGoalTitle,
    stepsToGo,
    stepsGoalDone,
    stepsAuto,
    stepsAutoDesc,
    stepsStart,
    stepsStop,
    stepsWalk,
    stepsDenied,
    stepsNoSensor,
    stepsOff,
    stepsTurnOn,
    forecastTitle,
    forecastSource,
    forecastHeadline,
    forecastUnder,
    forecastOver,
    forecastBasis,
    forecastOneOffs,
    forecastByMonth,
    forecastThisMonth,
    forecastEnd,
    forecastEstimate,
    settingsLanguage,
    settingsLanguageDesc,
    settingsTheme,
    settingsThemeDesc,
    themeSystem,
    themeLight,
    themeDark,
    settingsCurrency,
    settingsCurrencyDesc,
    currencyChangeTitle,
    currencyChangeBody,
    currencyChangeRounds,
    currencyChangeConfirm,
    exportSection,
    exportIntro,
    exportMoney,
    exportTimeLog,
    exportHealth,
    exportSaved,
    exportNothing,
    exportFailed,
    exportDate,
    exportTime,
    exportType,
    exportAccount,
    exportCategory,
    exportAmount,
    exportCurrency,
    exportNote,
    exportItems,
    exportActivity,
    exportTopic,
    exportMinutes,
    exportValue,
    exportDetail,
    exportMedicine,
    exportTaken,
    exportSkipped,
    exportTransferIn,
    exportTransferOut,
    backupTitle,
    backupSubtitle,
    backupIntro,
    backupNever,
    backupLast,
    backupSave,
    backupSaveDesc,
    backupRestore,
    backupRestoreDesc,
    backupForgetWarning,
    backupPassword,
    backupPasswordAgain,
    backupPasswordShort,
    backupPasswordMismatch,
    backupContinue,
    backupWorking,
    backupSaved,
    backupFailed,
    restoreWarning,
    restoreNow,
    restoreDone,
    restoreNotBackup,
    restoreWrongPassword,
    restoreNewer,
    restoreFailed,
    homeGoodMorning,
    homeGoodAfternoon,
    homeGoodEvening,
    homeGoodNight,
    homeSpentToday,
    homeNothingSpent,
    homeLoggedToday,
    homeNothingLogged,
    homeLastSleep,
    homeNoSleep,
    homeMedicinesLeft,
    homeQuickAdd,
    homeAddExpense,
    homeLogTime,
    homeAddRecord,
    homeAddMeal,
    goalsTitle,
    goalsLinkDesc,
    goalsEmpty,
    goalsAddLabel,
    goalsSummary,
    goalFormAdd,
    goalFormEdit,
    goalFieldWhat,
    goalMetricSaving,
    goalMetricTime,
    goalMetricSleep,
    goalMetricExercise,
    goalFieldPeriod,
    goalPeriodDaily,
    goalPeriodWeekly,
    goalPeriodMonthly,
    goalFieldCategory,
    goalAllTime,
    goalFieldTarget,
    goalErrTooLong,
    goalErrExists,
    goalErrNoMetric,
    goalDelete,
    goalDeleteTitle,
    goalDeleteBody,
    goalSavedNegative,
    settingsGoals,
    settingsGoalsDesc,
    settingsAiModel,
    settingsAiModelDesc,
    aiModelsTitle,
    aiModelsIntro,
    aiModelsOptional,
    aiModelsUnknownDevice,
    aiModelSize,
    aiModelLicense,
    aiModelKindCompact,
    aiModelKindQuality,
    aiModelRecommended,
    aiModelInUse,
    aiModelStatusReady,
    aiModelStatusNone,
    aiModelStatusPaused,
    aiModelStatusDownloading,
    aiModelStatusVerifying,
    aiModelFailNetwork,
    aiModelFailServer,
    aiModelFailHash,
    aiModelFailSize,
    aiModelDownload,
    aiModelResume,
    aiModelPause,
    aiModelUse,
    aiModelStopUsing,
    aiModelDelete,
    aiModelNeedStorage,
    aiModelNeedRam,
    aiModelLoadFailed,
    aiModelDeleteTitle,
    aiModelDeleteBody,
    aiUnitMb,
    aiUnitGb,
    aiModelTest,
    aiModelTesting,
    aiModelTestPassed,
    aiModelTestWrong,
    aiModelTestFailed,
    aiModelConfirmTitle,
    aiModelConfirmBody,
    assistantTitle,
    assistantSubtitle,
    chatIntro,
    chatHint,
    chatSend,
    chatThinking,
    chatLooksAdd,
    chatNotUnderstood,
    chatFailed,
    chatExampleSpent,
    chatExampleWork,
    chatExampleSleep,
    quickTitle,
    quickIntro,
    quickHint,
    quickSend,
    quickWorking,
    quickNothing,
    quickUnclear,
    quickModelNote,
    quickKindExpense,
    quickKindIncome,
    quickKindTransfer,
    quickKindTime,
    quickKindMedicine,
    quickSave,
    quickSaveAll,
    quickRemove,
    quickSaved,
    quickSaving,
    quickSaveFailed,
    quickWarnLarge,
    quickWarnRepeat,
    quickProbUnknownAccount,
    quickProbNeedsAccount,
    quickProbSameAccount,
    quickProbNeedsMinutes,
    quickProbBadAmount,
    quickProbUnknownMedicine,
    quickProbNoSlot,
    quickProbNoCategory,
    quickChooseAccount,
    quickChooseCategory,
    quickChooseToAccount,
    quickMinutesLabel,
    quickAskAmount,
    quickAskMinutes,
    quickAskValue,
    quickAskSystolic,
    quickAskDiastolic,
    quickAskWhat,
    quickAskAccount,
    quickAnswer,
    quickDaysAgo,
    quickUnitKm,
    quickUnitBpm,
    quickPulse,
    askPeriodToday,
    askPeriodYesterday,
    askPeriodLastNight,
    askPeriodThisWeek,
    askPeriodLastWeek,
    askPeriodLast7,
    askPeriodLast30,
    askPeriodLastN,
    askPeriodThisMonth,
    askPeriodLastMonth,
    askPeriodThisYear,
    askPeriodLastYear,
    askPeriodAllTime,
    askPeriodOnDay,
    askSpent,
    askSpentOn,
    askEarned,
    askTransferred,
    askNoRecordsPeriod,
    askMore,
    askLess,
    askSame,
    askCashflow,
    askSpentPercent,
    askWhereMoney,
    askNoTopic,
    askWhereTime,
    askLatestExpenses,
    askBalances,
    askAverageMoney,
    askPerDay,
    askPerWeek,
    askPerMonth,
    askTracked,
    askTrackedOn,
    askTrackedMore,
    askTrackedLess,
    askAverageTime,
    askLongestEntries,
    askLatestEntries,
    askSleepTotal,
    askSleepAverage,
    askSleepShortest,
    askStatLatest,
    askStatAverage,
    askStatHighest,
    askStatLowest,
    askStatCount,
    askStatChangeUp,
    askStatChangeDown,
    askStatChangeNone,
    askExercise,
    askExerciseDistance,
    askReadings,
    askUnknownName,
    askForecast,
    askForecastSpent,
    askForecastPace,
    askForecastOneOffs,
    askForecastLeft,
    askForecastShort,
    askForecastNoBalance,
    askForecastOverBudget,
    askForecastUnderBudget,
    askForecastTooSoon,
    askAffordNoPrice,
    askAffordNoBalance,
    askAffordNo,
    askAffordTight,
    askAffordNow,
    askAffordYes,
    askAffordHave,
    askAffordToCome,
    askAffordNoPace,
    askAffordOverBudget,
    askAffordInBudget,
    askAffordIncomePart,
    askAffordIncomeMonths,
    askAffordSaves,
    askAffordSavesMonths,
    askAffordSavesOneMonth,
    askAffordNoSaving,
    askUnsupportedPlay,
    quickHintPlay,
    demoHealthInputPlay,
    demoHealthTitlePlay,
    demoHealthDetailPlay,
    moduleHealthDescPlay,
    documentsEmptyBodyPlay,
    settingsDocumentsDescPlay,
    askItemSpent,
    askItemPrices,
    askItemEach,
    askItemNone,
    askChangeMore,
    askChangeLess,
    askChangeSame,
    askChangeSameDays,
    askChangeRow,
    askChangeBiggest,
    askChangeNothingBefore,
    askUnsupported,
    askBudgetWithin,
    askBudgetNear,
    askBudgetOver,
    askGoalMet,
    askGoalToGo,
    askMedToday,
    askMedNext,
    askMedNextTomorrow,
    askMedNoNext,
    askMedAdherence,
    askSteps,
    askStepsAverage,
    askStepsDays,
    askStepsBest,
    askStepsGoalLeft,
    askStepsGoalMet,
    askStepsMore,
    askStepsLess,
    askStepsSame,
    askStepsNone,
    askNotUnderstood,
    askMetricBp,
    askMetricGlucose,
    askMetricWeight,
    settingsDocuments,
    settingsDocumentsDesc,
    documentsAddLabel,
    documentsPrivacy,
    documentsEmptyTitle,
    documentsEmptyBody,
    documentTypePrescription,
    documentTypeReport,
    documentTypeNote,
    documentFormAdd,
    documentFormEdit,
    documentFieldType,
    documentFieldTitle,
    documentHintTitle,
    documentFieldBody,
    documentHintBody,
    documentErrTitleEmpty,
    documentErrTitleLong,
    documentErrBodyEmpty,
    documentErrBodyLong,
    documentErrNotFound,
    documentDeleteTitle,
    documentDeleteBody,
    documentDelete,
    askDocsFound,
    askDocsNone,
    askMetricHeart,
    aiMissingTitle,
    aiReasonStorage,
    aiReasonRam,
    aiReasonDamaged,
    aiReasonServer,
    aiNote,
    aiDownloadingTitle,
    aiDownloadingLine,
    aiVerifyingTitle,
    aiWaitingWifiTitle,
    aiWaitingWifiLine,
    aiWaitingConnTitle,
    aiWaitingConnLine,
    aiPausedLine,
    aiActionMobile,
    aiActionContinue,
    aiNoticeTitle,
    aiNoticeBody,
    aiNoticeConfirm,
    aiNoticeSettings,
    aiNotDownloadedLine,
    aiActionDownload,
    ...currencyNames,
  ];
}
