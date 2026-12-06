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
  String get convertAvailableLabel => 'المتبقي للتصريف:';

  @override
  String get convertUsdAmountLabel => 'المبلغ المراد تصريفه (\$)';

  @override
  String get convertRateLabel => 'سعر الصرف وقتها (1 دولار = ل.س)';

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
  String get toastConverted => 'تم تسجيل تصريف الدولار بنجاح';

  @override
  String get toastConversionDeleted => 'تم حذف عملية التصريف';

  @override
  String get addTransaction => 'إضافة عملية جديدة';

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
  String get exchangeRateLabel => 'سعر الصرف يومها (1 دولار = ل.س)';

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
  String get initialConvertRateLabel => 'سعر التصريف (1 دولار = ل.س)';

  @override
  String initialConvertSummary(String usd, String syp, String rem) {
    return 'تم تصريف $usd ← $syp · المتبقي بالدولار: $rem';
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
  String get toastRateUpdated => 'تم تحديث سعر الصرف الافتراضي';

  @override
  String get validationClientAmount => 'يرجى إدخال مبلغ أكبر من 0';

  @override
  String get validationClientTitle => 'يرجى إدخال العنوان';

  @override
  String get validationClientRate => 'سعر الصرف يجب أن يكون أكبر من 0';

  @override
  String get validationConvertExceeds =>
      'المبلغ المصرّف لا يمكن أن يتجاوز إجمالي الدخل';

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
}
