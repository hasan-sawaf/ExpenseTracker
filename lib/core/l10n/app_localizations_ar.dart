// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'متتبع المال والمصاريف';

  @override
  String get appSubtitle =>
      'تتبّع الدخل، المصاريف الحقيقية، وتحويل الدولار إلى الليرة السورية';

  @override
  String get navOverview => 'الملخص والرسوم';

  @override
  String get navAdd => 'إضافة عملية';

  @override
  String get navTransactions => 'السجل والفلاتر';

  @override
  String get todayRateLabel => 'سعر الصرف اليومي';

  @override
  String get rateUnitPrefix => '1 دولار =';

  @override
  String get rateUnitSuffix => 'ل.س';

  @override
  String get displayModeLabel => 'العرض';

  @override
  String get viewBoth => 'دولار + ليرة';

  @override
  String get viewUSD => 'دولار (\$)';

  @override
  String get viewSYP => 'ليرة (ل.س)';

  @override
  String get toggleThemeAria => 'تبديل الوضع الليلي أو النهاري';

  @override
  String get toggleLangAria => 'التبديل بين العربية والإنجليزية';

  @override
  String get increaseRateAria => 'زيادة سعر الصرف بمقدار 500';

  @override
  String get decreaseRateAria => 'إنقاص سعر الصرف بمقدار 500';

  @override
  String get usdBtn => 'دولار (\$)';

  @override
  String get sypBtn => 'ليرة (ل.س)';

  @override
  String get apiChecking => 'جارٍ التحقق...';

  @override
  String get apiOnline => 'متصل';

  @override
  String get apiOffline => 'غير متصل';

  @override
  String get monthlyOverview => 'الملخص الشهري';

  @override
  String get prevMonth => 'الشهر السابق';

  @override
  String get nextMonth => 'الشهر التالي';

  @override
  String get currentMonthBtn => 'هذا الشهر';

  @override
  String get quickAddExpense => 'مصروف';

  @override
  String get quickAddIncome => 'دخل';

  @override
  String get totalIncome => 'إجمالي الدخل';

  @override
  String get totalSpent => 'إجمالي المصاريف';

  @override
  String get netBalance => 'الصافي المتبقي';

  @override
  String get walletsLabel => 'الرصيد الفعلي باليد';

  @override
  String get usdWalletLabel => 'كاش دولار:';

  @override
  String get sypWalletLabel => 'كاش ليرة:';

  @override
  String incomeVsSpentHint(String pct) {
    return 'تم صرف $pct% من الدخل';
  }

  @override
  String get noIncomeRecorded => 'لا يوجد دخل مسجّل هذا الشهر';

  @override
  String get cashFlowTitle => 'تدفق الأموال';

  @override
  String get flowDaily => 'يومي (هذا الشهر)';

  @override
  String get flowMonthly => 'آخر 6 أشهر';

  @override
  String get flowIncomeLegend => 'الدخل';

  @override
  String get flowSpentLegend => 'المصاريف';

  @override
  String get flowNetLabel => 'الصافي';

  @override
  String get noChartData => 'لا توجد عمليات في هذه الفترة بعد.';

  @override
  String get categoryFlowTitle => 'توزيع الفئات';

  @override
  String get breakdownExpenses => 'المصاريف';

  @override
  String get breakdownIncome => 'الدخل';

  @override
  String get noBreakdownData => 'لا توجد بيانات مسجلة لهذا الشهر.';

  @override
  String get usdConversionsTitle => 'تصريف الدخل من الدولار إلى الليرة';

  @override
  String get noUsdIncomes => 'لا يوجد دخل بالدولار مسجّل هذا الشهر.';

  @override
  String convertedSummary(String converted, String total, String syp) {
    return 'تم تصريف $converted من $total ← $syp';
  }

  @override
  String remainingUsdLabel(String remaining) {
    return 'المتبقي بالدولار: $remaining';
  }

  @override
  String get convertActionBtn => 'تصريف \$ ← ل.س';

  @override
  String get convertModalTitle => 'تصريف دخل الدولار إلى الليرة السورية';

  @override
  String get convertAvailableLabel => 'المتبقي بالدولار:';

  @override
  String get convertUsdAmountLabel => 'المبلغ المصرّف (\$)';

  @override
  String get convertRateLabel => 'سعر التصريف (1\$ = ل.س)';

  @override
  String get convertDateLabel => 'تاريخ التصريف';

  @override
  String get convertNotesLabel => 'ملاحظة (اختياري)';

  @override
  String get convertNotesPlaceholder => 'مثال: صراف، تحويل جزء من الراتب';

  @override
  String convertReceivePreview(String syp) {
    return 'المبلغ المستلم: $syp';
  }

  @override
  String get convertSubmitBtn => 'تسجيل التصريف';

  @override
  String get convertHistoryLabel => 'عمليات التصريف المسجلة';

  @override
  String get convertAllBtn => 'تصريف كامل المتبقي';

  @override
  String get removeConversionAria => 'حذف عملية التصريف';

  @override
  String get toastConverted => 'تم التصريف بنجاح';

  @override
  String get toastConversionDeleted => 'تم حذف عملية التصريف';

  @override
  String get addTransaction => 'إضافة عملية';

  @override
  String get addPageSubtitle =>
      'سجّل مصروفاً يومياً أو دخلاً جديداً بالدولار أو الليرة السورية';

  @override
  String get recentAdditionsTitle => 'آخر العمليات المضافة';

  @override
  String get viewAllTransactionsBtn => 'عرض الكل';

  @override
  String get todayBtn => 'اليوم';

  @override
  String get yesterdayBtn => 'أمس';

  @override
  String get typeExpense => 'مصروف';

  @override
  String get typeIncome => 'دخل';

  @override
  String get titleLabel => 'العنوان';

  @override
  String get titlePlaceholderExpense => 'مثال: غداء، مواصلات، فاتورة نت';

  @override
  String get titlePlaceholderIncome => 'مثال: راتب شهري، عمل حر';

  @override
  String get amountLabel => 'المبلغ';

  @override
  String get currencyLabel => 'العملة';

  @override
  String get exchangeRateLabel => 'سعر الصرف الحالي (1 دولار = ل.س)';

  @override
  String get equivalentPrefix => 'يعادل:';

  @override
  String get categoryLabel => 'الفئة';

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get notesLabel => 'ملاحظات';

  @override
  String get optionalTag => '(اختياري)';

  @override
  String get notesPlaceholder => 'أضف أي تفاصيل إضافية...';

  @override
  String get saveExpenseBtn => 'إضافة مصروف';

  @override
  String get saveIncomeBtn => 'إضافة دخل';

  @override
  String get initialConvertToggle =>
      'هل صرّفت جزءاً من هذا الدخل إلى الليرة السورية؟';

  @override
  String get initialConvertAmountLabel => 'المبلغ المصرّف (\$)';

  @override
  String get initialConvertRateLabel => 'سعر التصريف (1\$ = ل.س)';

  @override
  String initialConvertSummary(String usd, String syp, String rem) {
    return 'بيدك الآن: $rem + $syp (تم تصريف $usd)';
  }

  @override
  String useAppRateChip(String rate) {
    return 'سعر التطبيق ($rate)';
  }

  @override
  String get historyHeading => 'سجل العمليات';

  @override
  String get searchPlaceholder => 'ابحث بالعنوان أو الملاحظات...';

  @override
  String get searchAria => 'البحث في العمليات';

  @override
  String get filtersBtn => 'تصفية';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterExpenses => 'المصاريف';

  @override
  String get filterIncome => 'الدخل';

  @override
  String get presetAll => 'كل الأوقات';

  @override
  String get presetToday => 'اليوم';

  @override
  String get presetWeek => 'هذا الأسبوع';

  @override
  String get presetMonth => 'هذا الشهر';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String multiCategoriesCount(int count) {
    return '$count فئات';
  }

  @override
  String get allCurrencies => 'كل العملات';

  @override
  String get fromDate => 'من تاريخ';

  @override
  String get toDate => 'إلى تاريخ';

  @override
  String get minUsd => 'أقل مبلغ \$';

  @override
  String get maxUsd => 'أعلى مبلغ \$';

  @override
  String get sortLabel => 'الترتيب';

  @override
  String get sortNewest => 'الأحدث أولاً';

  @override
  String get sortOldest => 'الأقدم أولاً';

  @override
  String get sortHighest => 'الأعلى مبلغاً (\$)';

  @override
  String get sortLowest => 'الأقل مبلغاً (\$)';

  @override
  String get resetFilters => 'إعادة ضبط';

  @override
  String get filteredIncome => 'الدخل:';

  @override
  String get filteredSpent => 'المصروف:';

  @override
  String get filteredNet => 'الصافي:';

  @override
  String get loadingText => 'جارٍ تحميل العمليات...';

  @override
  String get emptyExpenses => 'لا توجد عمليات مطابقة للفلاتر الحالية.';

  @override
  String get editTransaction => 'تعديل العملية';

  @override
  String get closeModal => 'إغلاق';

  @override
  String get cancel => 'إلغاء';

  @override
  String get saveChanges => 'حفظ التعديلات';

  @override
  String get editBtn => 'تعديل';

  @override
  String get deleteBtn => 'حذف';

  @override
  String get confirmDelete => 'هل أنت متأكد من حذف هذه العملية؟';

  @override
  String get confirmDeleteConversion => 'هل تريد حذف سجل التصريف هذا؟';

  @override
  String rateTag(String rate) {
    return '1 دولار = $rate ل.س';
  }

  @override
  String get toastAdded => 'تمت إضافة العملية بنجاح';

  @override
  String get toastUpdated => 'تم تحديث العملية بنجاح';

  @override
  String get toastDeleted => 'تم حذف العملية';

  @override
  String get toastRateUpdated => 'تم تحديث سعر الصرف';

  @override
  String get validationClientAmount => 'يرجى إدخال مبلغ أكبر من 0';

  @override
  String get validationClientTitle => 'يرجى إدخال العنوان';

  @override
  String get validationClientRate => 'سعر الصرف يجب أن يكون أكبر من 0';

  @override
  String get catFood => 'طعام وشراب';

  @override
  String get catTransport => 'مواصلات';

  @override
  String get catUtilities => 'فواتير وخدمات';

  @override
  String get catEntertainment => 'ترفيه';

  @override
  String get catShopping => 'تسوق';

  @override
  String get catHealth => 'صحة';

  @override
  String get catEducation => 'تعليم';

  @override
  String get catSalary => 'راتب';

  @override
  String get catFreelance => 'عمل حر';

  @override
  String get catBusiness => 'أرباح عمل';

  @override
  String get catGift => 'هدية';

  @override
  String get catInvestment => 'استثمار';

  @override
  String get catOther => 'أخرى';

  @override
  String get sypSymbol => 'ل.س';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingGetStarted => 'ابدأ الآن';

  @override
  String get onboardingSlide1Title => 'تتبّع أموالك اليومية';

  @override
  String get onboardingSlide1Desc =>
      'سجّل مصاريفك ودخلك في ثوانٍ مع ملخص شهري واضح ورصيد الكاش الفعلي بيدك.';

  @override
  String get onboardingSlide2Title => 'الدولار والليرة ببساطة';

  @override
  String get onboardingSlide2Desc =>
      'احفظ كل عملية بعملتها الأصلية بالدولار أو الليرة واعرض رصيدك الإجمالي فوراً حسب سعر الصرف الحالي.';

  @override
  String get onboardingSlide3Title => 'حسابك السحابي الخاص';

  @override
  String get onboardingSlide3Desc =>
      'أنشئ حسابك الشخصي لتبقى مسجّلاً بأمان وتحفظ سجلّك المالي بشكل خاص بك وحدك.';

  @override
  String get authWelcomeBack => 'مرحباً بعودتك';

  @override
  String get authLoginSubtitle => 'سجّل دخولك للوصول إلى متتبع المال الخاص بك';

  @override
  String get authCreateAccountTitle => 'إنشاء حساب جديد';

  @override
  String get authRegisterSubtitle =>
      'ابدأ بتتبع دخلك ومصاريفك ومحافظ الكاش الخاصة بك';

  @override
  String get authForgotTitle => 'استعادة كلمة المرور';

  @override
  String get authForgotSubtitle =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين';

  @override
  String get authFullNameLabel => 'الاسم الكامل';

  @override
  String get authFullNameHint => 'مثال: حسن صواف';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authPasswordHint => '6 أحرف على الأقل';

  @override
  String get authConfirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get authConfirmPasswordHint => 'أعد إدخال كلمة المرور';

  @override
  String get authSignInBtn => 'تسجيل الدخول';

  @override
  String get authCreateAccountBtn => 'إنشاء الحساب';

  @override
  String get authForgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get authSendResetLinkBtn => 'إرسال رابط الاستعادة';

  @override
  String get authBackToSignIn => 'العودة لتسجيل الدخول';

  @override
  String get authNoAccountPrompt => 'ليس لديك حساب؟';

  @override
  String get authHaveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get authResetEmailSent =>
      'تم إرسال رابط استعادة كلمة المرور! تحقّق من بريدك.';

  @override
  String get authSignOutBtn => 'تسجيل الخروج';

  @override
  String get authSignOutConfirmTitle => 'تسجيل الخروج من حسابك؟';

  @override
  String get authSignOutConfirmMessage =>
      'ستحتاج لتسجيل الدخول مجدداً للوصول إلى عملياتك.';

  @override
  String get authSignedOutToast => 'تم تسجيل الخروج بنجاح';

  @override
  String authSignedInWelcome(String name) {
    return 'أهلاً بك، $name!';
  }

  @override
  String get authAccountTitle => 'الحساب والإعدادات';

  @override
  String get authSyncActive => 'المزامنة السحابية مفعّلة';

  @override
  String get authLocalPrivateMode => 'تخزين محلي خاص';

  @override
  String get authPersonalDataNote =>
      'عملياتك محفوظة بشكل خاص ومرتبطة بحسابك وحده.';

  @override
  String get authAppearanceLabel => 'المظهر';

  @override
  String get authLightMode => 'نهاري';

  @override
  String get authDarkMode => 'ليلي';

  @override
  String get authLanguageLabel => 'اللغة';

  @override
  String get authLanguageEnglish => 'English';

  @override
  String get authLanguageArabic => 'العربية';

  @override
  String get authDisplayCurrencyLabel => 'عملة العرض';

  @override
  String get authValidationNameRequired => 'يرجى إدخال اسمك';

  @override
  String get authValidationEmailInvalid => 'يرجى إدخال بريد إلكتروني صحيح';

  @override
  String get authValidationPasswordShort =>
      'كلمة المرور يجب أن تكون 6 أحرف على الأقل';

  @override
  String get authValidationPasswordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authErrInvalidEmail => 'عنوان البريد الإلكتروني غير صالح.';

  @override
  String get authErrWrongCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authErrEmailInUse =>
      'يوجد حساب مسجّل بهذا البريد الإلكتروني بالفعل.';

  @override
  String get authErrWeakPassword =>
      'يرجى اختيار كلمة مرور أقوى (6 أحرف على الأقل).';

  @override
  String get authErrUserDisabled => 'تم تعطيل هذا الحساب.';

  @override
  String get authErrTooManyRequests =>
      'محاولات كثيرة جداً. يرجى الانتظار قليلاً والمحاولة مجدداً.';

  @override
  String get authErrNetwork =>
      'لا يوجد اتصال بالإنترنت. تحقّق من الشبكة وحاول مجدداً.';

  @override
  String get authErrServiceUnavailable =>
      'تسجيل الدخول بالبريد الإلكتروني غير مفعّل بعد على المشروع السحابي.';

  @override
  String get authErrGeneric => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get exchangeRateSheetTitle => 'سعر الصرف وعملة العرض';

  @override
  String get exchangeRateHelper =>
      'سعر الصرف الحالي المستخدم لحساب وعرض المعادل بين الدولار والليرة.';

  @override
  String get saveRateBtn => 'تطبيق السعر';

  @override
  String get pickDateBtn => 'اختر تاريخاً';

  @override
  String get editRateTapHint => 'تعديل السعر';

  @override
  String get selectMonthTitle => 'اختر الشهر';

  @override
  String activeFiltersCount(int count) {
    return '$count نشط';
  }

  @override
  String get applyFiltersBtn => 'تطبيق الفلاتر';

  @override
  String get transactionDetailsTitle => 'تفاصيل العملية';

  @override
  String get dateGroupToday => 'اليوم';

  @override
  String get dateGroupYesterday => 'أمس';

  @override
  String greetingHi(String name) {
    return 'مرحباً، $name';
  }

  @override
  String get navOverviewShort => 'الملخص';

  @override
  String get navAddShort => 'إضافة';

  @override
  String get navHistoryShort => 'السجل';

  @override
  String get showPasswordTooltip => 'إظهار كلمة المرور';

  @override
  String get hidePasswordTooltip => 'إخفاء كلمة المرور';

  @override
  String get clearFieldTooltip => 'مسح';

  @override
  String entriesCountLabel(int count) {
    return '$count عملية';
  }

  @override
  String get noNotesLabel => 'لا توجد ملاحظات';

  @override
  String get authOrDivider => 'أو';

  @override
  String get authContinueWithGoogle => 'المتابعة بحساب جوجل';

  @override
  String get authErrGoogleCanceled => 'تم إلغاء تسجيل الدخول بجوجل.';

  @override
  String get authErrGoogleNotConfigured =>
      'تسجيل الدخول بجوجل غير مهيّأ بعد في المشروع السحابي.';

  @override
  String get navProfileShort => 'حسابي';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get profileQuickRateTitle => 'سعر الصرف اليومي';

  @override
  String get filtersPeriodLabel => 'الفترة';

  @override
  String get filtersCustomDates => 'تواريخ مخصصة';

  @override
  String get filterQuickAll => 'الكل';

  @override
  String get filterQuickWeek => 'الأسبوع';

  @override
  String get filterQuickMonth => 'الشهر';

  @override
  String get sortNewestShort => 'الأحدث';

  @override
  String get sortOldestShort => 'الأقدم';

  @override
  String get sortHighestShort => 'الأعلى';

  @override
  String get sortLowestShort => 'الأقل';

  @override
  String get searchSimplePlaceholder => 'ابحث في العمليات...';

  @override
  String get currentUsdBalanceLabel => 'الرصيد بالدولار';

  @override
  String get currentSypBalanceLabel => 'الرصيد بالليرة';

  @override
  String convertedAtRateHint(String rate) {
    return 'الإجمالي بسعر 1\$ = $rate ل.س';
  }

  @override
  String get tapChartHint => 'اضغط على أي عمود أو قسم للتفاصيل';

  @override
  String dayShortLabel(int day) {
    return 'يوم $day';
  }

  @override
  String get topSpendingTitle => 'أكثر المصاريف';

  @override
  String get incomeSourcesTitle => 'مصادر الدخل';

  @override
  String get deleteTransactionTitle => 'حذف هذه العملية؟';

  @override
  String get deleteTransactionMessage =>
      'سيتم حذف العملية نهائياً من السجل وتحديث أرصدتك فوراً.';

  @override
  String get deleteConversionTitle => 'حذف عملية التصريف؟';

  @override
  String get deleteConversionMessage =>
      'سيُعاد المبلغ المصرّف إلى رصيد الدولار بيدك.';

  @override
  String get syncStatusSynced => 'المزامنة السحابية مفعّلة';

  @override
  String get syncStatusSyncing => 'جارٍ مزامنة التغييرات...';

  @override
  String syncStatusPending(int count) {
    return '$count بانتظار الرفع';
  }

  @override
  String get syncStatusOffline => 'غير متصل · تُحفظ التغييرات محلياً';

  @override
  String syncStatusOfflinePending(int count) {
    return 'غير متصل · $count محفوظ محلياً';
  }

  @override
  String get syncNowBtn => 'مزامنة الآن';

  @override
  String authSignOutPendingNote(int count) {
    return 'لديك $count تغييرات غير مرفوعة محفوظة بشكل خاص لهذا الحساب على هذا الجهاز، وسيتم رفعها تلقائياً عند تسجيل الدخول مجدداً بالإنترنت.';
  }

  @override
  String get navExchange => 'تصريف الدولار';

  @override
  String get navExchangeShort => 'تصريف';

  @override
  String get exchangePageSubtitle => 'صرّف دخلك بالدولار إلى ليرة سورية بسهولة';

  @override
  String get exchangeFilterAll => 'الكل';

  @override
  String get exchangeFilterAvailable => 'متاح للتصريف';

  @override
  String get exchangeFilterCompleted => 'مكتمل';

  @override
  String get exchangeReadyUsdLabel => 'دولار متاح للتصريف';

  @override
  String get exchangeTotalSypReceivedLabel => 'إجمالي الليرة المستلمة';

  @override
  String get fullyExchangedBadge => 'تم تصريف كامل المبلغ إلى الليرة';

  @override
  String get fullyExchangedNotice =>
      'تم تصريف كامل هذا المبلغ إلى الليرة السورية بالفعل.';

  @override
  String get addUsdIncomeBtn => 'إضافة دخل بالدولار';

  @override
  String get noAvailableExchanges =>
      'تم تصريف جميع مداخيلك بالدولار إلى الليرة بالكامل.';

  @override
  String get noCompletedExchanges => 'لا توجد مداخيل دولار مصرّفة بالكامل بعد.';

  @override
  String get originalAmountLabel => 'المبلغ الأصلي';

  @override
  String get exchangedAmountLabel => 'المصرّف';

  @override
  String get remainingAmountLabel => 'المتبقي';

  @override
  String get filterTypeLabel => 'النوع';

  @override
  String get scopeMonth => 'الشهر';

  @override
  String get scopeYear => 'السنة';

  @override
  String get scopeAllTime => 'الكل';

  @override
  String get prevYear => 'السنة السابقة';

  @override
  String get nextYear => 'السنة التالية';

  @override
  String get currentYearBtn => 'هذه السنة';

  @override
  String get selectYearTitle => 'اختر السنة';

  @override
  String get noIncomeRecordedPeriod => 'لا يوجد دخل مسجّل في هذه الفترة';

  @override
  String get noBreakdownDataPeriod => 'لا توجد سجلات مطابقة لهذه الفترة.';

  @override
  String get sypUnitNew => 'جديد';

  @override
  String get sypUnitOld => 'قديم';

  @override
  String get rateModeManual => 'يدوي';

  @override
  String get rateModeLiveApi => 'مباشر';

  @override
  String get rateSourceMarket => 'السوق';

  @override
  String get rateSourceCentralBank => 'المركزي';

  @override
  String get rateBuyLabel => 'شراء';

  @override
  String get rateMidLabel => 'الوسطي';

  @override
  String get rateSellLabel => 'مبيع';

  @override
  String get applyLiveRateBtn => 'اعتماد السعر المباشر';

  @override
  String get refreshRateTooltip => 'تحديث السعر المباشر';

  @override
  String liveRateUpdatedLabel(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String get liveRateLoadingLabel => 'جاري جلب أحدث سعر صرف...';

  @override
  String get liveRateOfflineCachedHint =>
      'غير متصل — يتم عرض آخر سعر مباشر محفوظ.';

  @override
  String get liveRateFetchError =>
      'تعذّر جلب السعر المباشر. تحقّق من الاتصال وحاول مجدداً.';

  @override
  String get liveRateLimitError =>
      'طلبات كثيرة جداً. يرجى الانتظار قليلاً ثم المحاولة مجدداً.';

  @override
  String get retryBtn => 'إعادة المحاولة';

  @override
  String get toastLiveRateActivated => 'تم تفعيل سعر الصرف المباشر';

  @override
  String get refreshAppTooltip => 'تحديث';

  @override
  String get appRefreshedToast => 'تم تحديث البيانات';

  @override
  String get appRefreshedOfflineToast => 'غير متصل — تم تحديث البيانات المحلية';

  @override
  String get authErrUseGoogleInstead =>
      'هذا البريد مسجّل عبر Google. يرجى الضغط على المتابعة عبر Google لتسجيل الدخول.';

  @override
  String get authErrUseEmailInstead =>
      'هذا الحساب مسجّل بالبريد الإلكتروني وكلمة المرور. يرجى تسجيل الدخول بالبريد وكلمة المرور.';

  @override
  String get authErrAccountDeleted =>
      'تم حذف هذا الحساب نهائياً ولا يمكن استخدامه لتسجيل الدخول مجدداً.';

  @override
  String get authErrRecentLoginRequired =>
      'يرجى تأكيد بياناتك قبل حذف الحساب نهائياً.';

  @override
  String get authDeleteAccountBtn => 'حذف الحساب';

  @override
  String get authDeleteAccountConfirmTitle => 'حذف الحساب نهائياً؟';

  @override
  String get authDeleteAccountConfirmMessage =>
      'سيتم مسح جميع معاملاتك وتصريفاتك وبيانات حسابك نهائياً، ولن تتمكن من تسجيل الدخول مجدداً بهذا البريد الإلكتروني أو عبر حساب Google.';

  @override
  String get authDeleteTypePrompt => 'اكتب DELETE بأحرف كبيرة للتأكيد';

  @override
  String get authDeleteUppercaseHint =>
      'يرجى كتابة كلمة DELETE بأحرف إنجليزية كبيرة';

  @override
  String get authDeleteConfirmBtn => 'حذف نهائي';

  @override
  String get authAccountDeletedToast => 'تم حذف الحساب وجميع البيانات نهائياً';

  @override
  String get authReauthTitle => 'تأكيد كلمة المرور';

  @override
  String get authReauthMessage =>
      'لأمانك، أدخل كلمة المرور الحالية لإتمام حذف الحساب نهائياً.';

  @override
  String get expenseNoIncomeHint =>
      'لا يوجد دخل مسجّل بعد — أضف دخلاً قبل إضافة أي مصروف';

  @override
  String get expenseSwitchToIncomeBtn => 'إضافة دخل';

  @override
  String expenseAvailableLabel(String amount) {
    return 'الرصيد المتاح: $amount';
  }

  @override
  String get expenseFullySpentHint =>
      'الرصيد المتاح 0 — أضف دخلاً لتسجيل مصروفات جديدة';

  @override
  String get validationNoIncomeForExpense =>
      'لا يمكنك إضافة مصروف قبل تسجيل دخل متاح.';

  @override
  String validationExpenseExceedsBalance(String maxUsd, String maxSyp) {
    return 'المصروف يتجاوز رصيدك المتاح. الحد الأقصى المسموح: $maxUsd ($maxSyp).';
  }

  @override
  String get validationIncomeReduceBlocked =>
      'لا يمكن تقليل هذا الدخل إلى أقل من المصروفات المسجّلة.';

  @override
  String get validationIncomeDeleteBlocked =>
      'لا يمكن حذف هذا الدخل لأن المصروفات المسجّلة تعتمد عليه.';

  @override
  String get validationExpenseTitleRequired => 'يرجى إدخال عنوان لهذا المصروف.';

  @override
  String get validationAmountPositive => 'يرجى إدخال مبلغ أكبر من 0.';

  @override
  String get validationNotesTooLong => 'لا يمكن أن تتجاوز الملاحظات 500 حرف.';

  @override
  String get appVersionLabel => 'الإصدار';
}
