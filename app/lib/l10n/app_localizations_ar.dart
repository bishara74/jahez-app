// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'جاهز';

  @override
  String greeting(String name) {
    return 'أهلًا، $name';
  }

  @override
  String get greetingSub => 'شو نفسك تاكل اليوم؟';

  @override
  String get points => 'نقطة';

  @override
  String pointsBalance(int points) {
    return '$points نقطة';
  }

  @override
  String get tierGREEN => 'عضو أخضر';

  @override
  String get tierSILVER => 'عضو فضي';

  @override
  String get tierGOLD => 'عضو ذهبي';

  @override
  String toNextTier(int points, String tier) {
    return 'باقي $points نقطة للوصول إلى $tier';
  }

  @override
  String get topTier => 'وصلت لأعلى مستوى';

  @override
  String get menuTab => 'القائمة';

  @override
  String get ordersTab => 'طلباتي';

  @override
  String get rewardsTab => 'المكافآت';

  @override
  String get all => 'الكل';

  @override
  String get add => 'أضف';

  @override
  String addToOrder(String price) {
    return 'أضف للطلب ($price)';
  }

  @override
  String kcal(int n) {
    return '$n سعرة';
  }

  @override
  String get popular => 'الأكثر طلبًا';

  @override
  String get quantity => 'الكمية';

  @override
  String get increase => 'زيادة';

  @override
  String get decrease => 'إنقاص';

  @override
  String get close => 'إغلاق';

  @override
  String get yourOrder => 'طلبك';

  @override
  String get cartEmpty => 'طلبك فاضي';

  @override
  String get cartEmptyHint => 'اختر شيئًا من القائمة لتبدأ.';

  @override
  String get pickupFrom => 'الاستلام من';

  @override
  String get usePoints => 'استخدم النقاط';

  @override
  String usePointsHint(int points) {
    return 'كل 100 نقطة تخصم ₪1. رصيدك $points.';
  }

  @override
  String get subtotal => 'المجموع الفرعي';

  @override
  String get discount => 'خصم النقاط';

  @override
  String get total => 'الإجمالي';

  @override
  String earnPoints(int points) {
    return 'رح تكسب $points نقطة عند الاستلام';
  }

  @override
  String get placeOrder => 'أرسل الطلب';

  @override
  String get statusPLACED => 'تم استلام الطلب';

  @override
  String get statusPREPARING => 'قيد التحضير';

  @override
  String get statusREADY => 'جاهز للاستلام';

  @override
  String get statusPICKED_UP => 'تم الاستلام';

  @override
  String get statusCANCELLED => 'أُلغي';

  @override
  String get hintPLACED => 'طلبك وصل للمطبخ.';

  @override
  String get hintPREPARING => 'عم نحضّره طازة هلأ.';

  @override
  String get hintREADY => 'توجّه للكاونتر واعرض رقم الطلب.';

  @override
  String get hintPICKED_UP => 'صحتين وعافية.';

  @override
  String get hintCANCELLED => 'تم إلغاء الطلب وإرجاع النقاط المستخدمة.';

  @override
  String get confirmPickup => 'استلمت الطلب';

  @override
  String get cancelOrder => 'إلغاء الطلب';

  @override
  String pointsEarned(int points) {
    return '+$points نقطة';
  }

  @override
  String get pointsEarnedSub => 'انضافت لرصيدك';

  @override
  String orderNumber(String id) {
    return 'الطلب $id';
  }

  @override
  String get noOrders => 'ما في طلبات بعد';

  @override
  String get noOrdersHint => 'الطلبات اللي بتعملها بتظهر هون لتتابعها.';

  @override
  String get browseMenu => 'تصفح القائمة';

  @override
  String get redeem => 'استبدل';

  @override
  String redeemedToast(String name) {
    return 'تم الاستبدال: $name. اعرض هذه الشاشة على الكاونتر.';
  }

  @override
  String needMore(int points) {
    return 'ناقص $points';
  }

  @override
  String get pointsHistory => 'سجل النقاط';

  @override
  String get demoBanner => 'بيانات تجريبية: الخادم غير متاح، فالطلبات محفوظة على هذا الجهاز.';

  @override
  String get retry => 'حاول مرة ثانية';

  @override
  String get errorLoad => 'ما قدرنا نحمّل القائمة. تأكد أن الخادم شغال وحاول مرة ثانية.';

  @override
  String get switchLanguage => 'English';

  @override
  String get trackOrder => 'تتبع الطلب';

  @override
  String items(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنفًا',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String addedToOrder(String name) {
    return 'انضاف $name';
  }

  @override
  String get viewOrder => 'عرض الطلب';

  @override
  String lifetime(int points) {
    return '$points نقطة منذ البداية';
  }

  @override
  String get rewardsIntro => 'اكسب 10 نقاط عن كل ₪1، واستبدلها هنا أو عند الدفع.';

  @override
  String get pickup => 'استلام';

  @override
  String get delivery => 'توصيل';

  @override
  String get deliverTo => 'التوصيل إلى';

  @override
  String get deliveryFee => 'رسوم التوصيل';

  @override
  String nearestBranch(String branch) {
    return 'يُحضَّر في $branch، أقرب فرع لك';
  }

  @override
  String get statusOUT_FOR_DELIVERY => 'في الطريق';

  @override
  String get statusDELIVERED => 'تم التوصيل';

  @override
  String hintOUT_FOR_DELIVERY(String name) {
    return '$name استلم طلبك وهو بالطريق إليك.';
  }

  @override
  String get hintDELIVERED => 'وصل طلبك. صحتين وعافية.';

  @override
  String get hintPREPARINGDelivery => 'عم نحضّره طازة، وبعدها بيستلمه السائق.';

  @override
  String get etaArrived => 'وصل';

  @override
  String get arrivingIn => 'الوصول خلال';

  @override
  String get yourDriver => 'السائق';

  @override
  String get recenter => 'عرض المسار كاملًا';

  @override
  String pointsOnDelivery(int points) {
    return 'رح تكسب $points نقطة عند التوصيل';
  }

  @override
  String onStreet(String street) {
    return 'في $street';
  }

  @override
  String get askJahez => 'اسأل جاهز';

  @override
  String get askPrompt1 => 'إشي حلو بأقل من 20 شيكل';

  @override
  String get askPrompt2 => 'غدا لـ2 أشخاص بحدود 70 شيكل';

  @override
  String get askPrompt3 => 'مشروب بارد مش كتير حلو';

  @override
  String get askPrompt4 => 'عشا نباتي خفيف';

  @override
  String get assistantEmpty => 'قلّي شو نفسك، قديش ميزانيتك، أو لكم شخص الأكل.';

  @override
  String get askHint => 'اكتب شو نفسك';

  @override
  String get send => 'إرسال';

  @override
  String addToBagTotal(String total) {
    return 'أضف للسلة ($total)';
  }

  @override
  String get addedToBag => 'انضافوا للسلة';

  @override
  String aiBy(String model) {
    return 'الرد من $model عبر OpenRouter';
  }

  @override
  String get aiOffline => 'الرد من قواعد القائمة (الذكاء الاصطناعي مطفي)';

  @override
  String get assistantError => 'ما قدرت أرد هلأ. بتجرب كمان مرة؟';

  @override
  String get picksByAi => 'اختارها الذكاء الاصطناعي حسب طلباتك ووقت اليوم';

  @override
  String get picksByRules => 'حسب طلباتك ووقت اليوم';

  @override
  String get newChat => 'محادثة جديدة';

  @override
  String get askTry => 'جرّب';

  @override
  String get welcomeTitle => 'مطابخ بيت جالا، جاهزة متى أردت';

  @override
  String get welcomeBody => 'اطلب مسبقًا، وتابع السائق مباشرة، واجمع النقاط مع كل طلب.';

  @override
  String get continueGuest => 'جرّب كضيف';

  @override
  String get guestHint => 'بنقرة واحدة ومن دون تسجيل. تحصل على حساب تجريبي فيه نقاط.';

  @override
  String get tryOtherRoles => 'أو تجوّل بصفة';

  @override
  String get tryStaff => 'موظف الفرع';

  @override
  String get tryDriver => 'سائق';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get orDivider => 'أو';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailInvalid => 'أدخل بريدًا مثل name@example.com';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get passwordMissing => 'أدخل كلمة المرور';

  @override
  String get showPassword => 'أظهر كلمة المرور';

  @override
  String get hidePassword => 'أخفِ كلمة المرور';

  @override
  String get nameLabel => 'اسمك';

  @override
  String get nameMissing => 'أدخل اسمك';

  @override
  String get passwordHint => '8 أحرف على الأقل';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get noAccount => 'جديد على جاهز؟ أنشئ حسابًا';

  @override
  String get haveAccount => 'لديك حساب؟ سجّل الدخول';

  @override
  String get welcomeBonus => 'الحسابات الجديدة تبدأ بـ 500 نقطة ترحيبية.';

  @override
  String get wakingServer => 'نوقظ الخادم. قد يستغرق ذلك حتى دقيقة على الخطة المجانية.';

  @override
  String get resetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetBody => 'أدخل بريد حسابك وسنرسل لك رابطًا لاختيار كلمة مرور جديدة.';

  @override
  String get sendLink => 'أرسل الرابط';

  @override
  String get resetSent => 'إذا كان هناك حساب بهذا البريد فالرابط في طريقه إليك، وهو صالح لمدة 30 دقيقة.';

  @override
  String get newPasswordTitle => 'اختر كلمة مرور جديدة';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get savePassword => 'احفظ وسجّل الدخول';

  @override
  String get account => 'الحساب';

  @override
  String get signedInGoogle => 'مسجّل الدخول عبر Google';

  @override
  String get signedInEmail => 'مسجّل الدخول بالبريد الإلكتروني';

  @override
  String get demoAccountNote => 'أنت تستخدم حسابًا تجريبيًا. أنشئ حسابك لتحتفظ بنقاطك وطلباتك.';

  @override
  String get createOwnAccount => 'أنشئ حسابي';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get nameSaved => 'تم تحديث الاسم';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get setPassword => 'تعيين كلمة مرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get passwordChanged => 'حُفظت كلمة المرور وسُجّل الخروج من أجهزتك الأخرى.';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutEverywhere => 'تسجيل الخروج من كل الأجهزة';

  @override
  String get signOutEverywhereBody => 'سينهي هذا جلستك على كل هاتف وحاسوب، بما فيها هذا الجهاز.';

  @override
  String get language => 'اللغة';

  @override
  String get roleCustomer => 'زبون';

  @override
  String get roleStaff => 'موظف الفرع';

  @override
  String get roleDriver => 'سائق';

  @override
  String get roleAdmin => 'مدير';

  @override
  String get offlineDemo => 'عرض تجريبي دون اتصال';

  @override
  String get statusREADYDelivery => 'بانتظار سائق';

  @override
  String get hintREADYDelivery => 'طعامك مغلّف والسائق في طريقه إلى الفرع.';

  @override
  String get soldOut => 'نفد';

  @override
  String get staffOrders => 'الطلبات';

  @override
  String get staffMenu => 'القائمة';

  @override
  String get colNew => 'جديدة';

  @override
  String get colCooking => 'في المطبخ';

  @override
  String get colReady => 'جاهزة';

  @override
  String get colOnTheWay => 'في الطريق';

  @override
  String get colDone => 'أُنجزت اليوم';

  @override
  String get accept => 'قبول';

  @override
  String get reject => 'رفض';

  @override
  String get markReady => 'جاهز';

  @override
  String get waitingCustomer => 'بانتظار الزبون';

  @override
  String get waitingDriver => 'بانتظار سائق';

  @override
  String drivenBy(String name) {
    return 'مع $name';
  }

  @override
  String get allBranches => 'كل الفروع';

  @override
  String minutesAgo(int minutes) {
    return 'قبل $minutes دقيقة';
  }

  @override
  String get justNow => 'الآن';

  @override
  String get noOrdersHere => 'لا شيء هنا الآن.';

  @override
  String get available => 'متوفر';

  @override
  String get staffMenuHint => 'أطفئ الصنف عندما ينفد. سيراه الزبائن نافدًا فورًا ولن يقترحه المساعد.';

  @override
  String get kitchenTitle => 'المطبخ';

  @override
  String get staffTip => 'نصيحة: اطلب كضيف في تبويب آخر وشاهد الطلب يصل هنا.';

  @override
  String get driverJobs => 'التوصيلات';

  @override
  String get availableJobs => 'جاهزة للاستلام من الفرع';

  @override
  String get noJobs => 'لا توجد توصيلات بانتظارك. ستظهر هنا عندما يجهّزها المطبخ.';

  @override
  String get takeJob => 'خذ هذا التوصيل';

  @override
  String get yourDelivery => 'توصيلتك';

  @override
  String get markDelivered => 'تم التسليم';

  @override
  String get shareLocation => 'شارك موقعي المباشر';

  @override
  String get sharingLocation => 'تتم مشاركة موقعك مع الزبون';

  @override
  String get locationDenied => 'الموقع مغلق. سيرى الزبون المسار المخطط بدلًا منه.';

  @override
  String driveTo(String place) {
    return 'إلى $place';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنفًا',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String get driverTip =>
      'نصيحة: اطلب توصيلًا كضيف في تبويب آخر. عندما يجهّزه المطبخ لديك 15 ثانية لأخذه قبل السائق الافتراضي.';

  @override
  String get deliveredThanks => 'تم التسليم. أحسنت!';

  @override
  String get paymentTitle => 'الدفع';

  @override
  String get payCard => 'بطاقة';

  @override
  String get payCash => 'نقدًا';

  @override
  String get payCashDelivery => 'ادفع للسائق عند وصول طلبك';

  @override
  String get payCashPickup => 'ادفع عند الاستلام من الفرع';

  @override
  String get addCard => 'أضف بطاقة';

  @override
  String get changeCard => 'تغيير';

  @override
  String get cardNumber => 'رقم البطاقة';

  @override
  String get cardExpiry => 'شهر/سنة';

  @override
  String get cardCvc => 'رمز الأمان';

  @override
  String get cardSave => 'احفظ البطاقة';

  @override
  String get cardInvalidNumber => 'تأكد من رقم البطاقة';

  @override
  String get cardInvalidExpiry => 'تأكد من تاريخ الانتهاء';

  @override
  String get cardInvalidCvc => 'تأكد من رمز الأمان';

  @override
  String get cardTestNote =>
      'وضع تجريبي، لا تُدفع أموال حقيقية. استخدم 4242 4242 4242 4242 مع أي تاريخ قادم. البطاقة المنتهية بـ 0002 تُرفض.';

  @override
  String get cardUseTest => 'املأ بطاقة تجريبية';

  @override
  String get cardKeptLocally => 'نحتفظ بنوع البطاقة وآخر أربعة أرقام فقط على هذا الجهاز.';

  @override
  String get removeCard => 'احذف البطاقة';

  @override
  String paidWith(String card) {
    return 'مدفوع بـ $card';
  }

  @override
  String cashOnDelivery(String amount) {
    return '$amount نقدًا للسائق';
  }

  @override
  String cashAtCounter(String amount) {
    return '$amount تُدفع عند الاستلام';
  }

  @override
  String get paidCash => 'مدفوع نقدًا';

  @override
  String refundedTo(String card) {
    return 'أُعيد المبلغ إلى $card';
  }

  @override
  String get paymentVoid => 'لم يُخصم أي مبلغ';

  @override
  String get paymentPending => 'بانتظار إتمام الدفع';

  @override
  String get finishPayment => 'أكمل الدفع';

  @override
  String collectCash(String amount) {
    return 'استلم $amount نقدًا';
  }

  @override
  String get paidBadge => 'مدفوع';

  @override
  String cashBadge(String amount) {
    return 'نقدًا $amount';
  }

  @override
  String get promoAdd => 'أضف رمز خصم';

  @override
  String get promoTitle => 'رمز الخصم';

  @override
  String get promoHint => 'أدخل الرمز';

  @override
  String get promoApply => 'تطبيق';

  @override
  String get promoRemove => 'إزالة الرمز';

  @override
  String promoLine(String code) {
    return 'خصم $code';
  }

  @override
  String get rateTitle => 'كيف كان طلبك؟';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نجمة',
      few: '$count نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rateNoteHint => 'أي ملاحظة للمطبخ؟ (اختياري)';

  @override
  String get rateSend => 'أرسل التقييم';

  @override
  String get ratedThanks => 'شكرًا لتقييمك هذا الطلب.';

  @override
  String ratingLabel(String average, int count) {
    return 'التقييم $average من $count مراجعة';
  }

  @override
  String get searchHint => 'ابحث عن طبق أو مشروب';

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طبقًا',
      few: '$count أطباق',
      two: 'طبقان',
      one: 'طبق واحد',
    );
    return '$_temp0';
  }

  @override
  String get searchNone => 'لا شيء يطابق بحثك.';

  @override
  String get searchClear => 'امسح البحث والفلاتر';

  @override
  String get filterVegetarian => 'نباتي';

  @override
  String filterUnder(String price) {
    return 'أقل من $price';
  }

  @override
  String get filterTopRated => 'الأعلى تقييمًا';

  @override
  String get inboxTitle => 'الإشعارات';

  @override
  String get inboxEmpty => 'ستظهر هنا تحديثات طلباتك والعروض.';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الإشعارات، $count غير مقروءة',
      one: 'الإشعارات، واحد غير مقروء',
      zero: 'الإشعارات',
    );
    return '$_temp0';
  }

  @override
  String get tryManager => 'مدير';

  @override
  String get roleManager => 'مدير';

  @override
  String get dashTab => 'لوحة المتابعة';

  @override
  String dashPeriod(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {'7': '7 أيام', '28': '4 أسابيع', 'other': '12 أسبوعًا'});
    return '$_temp0';
  }

  @override
  String get dashSample => 'بيانات تجريبية. الطلبات الجديدة في هذه النسخة تُضاف إلى المبيعات والأطباق فور وصولها.';

  @override
  String get dashSales => 'المبيعات';

  @override
  String dashUp(String days, int percent) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'أعلى بنسبة $percent% من الأيام السبعة السابقة',
      '28': 'أعلى بنسبة $percent% من الأسابيع الأربعة السابقة',
      'other': 'أعلى بنسبة $percent% من الأسابيع الاثني عشر السابقة',
    });
    return '$_temp0';
  }

  @override
  String dashDown(String days, int percent) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'أقل بنسبة $percent% من الأيام السبعة السابقة',
      '28': 'أقل بنسبة $percent% من الأسابيع الأربعة السابقة',
      'other': 'أقل بنسبة $percent% من الأسابيع الاثني عشر السابقة',
    });
    return '$_temp0';
  }

  @override
  String dashSame(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'مثل الأيام السبعة السابقة',
      '28': 'مثل الأسابيع الأربعة السابقة',
      'other': 'مثل الأسابيع الاثني عشر السابقة',
    });
    return '$_temp0';
  }

  @override
  String get dashOrders => 'الطلبات';

  @override
  String get dashAverageOrder => 'متوسط الطلب';

  @override
  String get dashCancelled => 'الملغاة';

  @override
  String dashBestDay(String date) {
    return 'أفضل يوم: $date';
  }

  @override
  String dashBestWeek(String date) {
    return 'أفضل أسبوع: $date';
  }

  @override
  String dashSoFar(String date) {
    return '$date، حتى الآن';
  }

  @override
  String dashOrderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب',
      many: '$count طلبًا',
      few: '$count طلبات',
      two: 'طلبان',
      one: 'طلب واحد',
      zero: 'لا طلبات',
    );
    return '$_temp0';
  }

  @override
  String get dashShowTable => 'عرض كجدول';

  @override
  String get dashShowChart => 'عرض كرسم';

  @override
  String get dashDay => 'اليوم';

  @override
  String get dashWeek => 'الأسبوع';

  @override
  String get dashNoSales => 'لا مبيعات في هذه الفترة بعد.';

  @override
  String get dashDishes => 'الأطباق الأكثر مبيعًا';

  @override
  String dashSold(String count) {
    return 'بيع $count';
  }

  @override
  String dashAllDishes(int count) {
    return 'عرض كل الأطباق ($count)';
  }

  @override
  String get dashFewerDishes => 'عرض أقل';

  @override
  String get dashDelivery => 'أوقات التوصيل';

  @override
  String get dashOrderToDoor => 'في المتوسط، من الطلب حتى الباب';

  @override
  String dashFaster(String time) {
    return 'أسرع من السابق بـ$time';
  }

  @override
  String dashSlower(String time) {
    return 'أبطأ من السابق بـ$time';
  }

  @override
  String get dashKitchen => 'في المطبخ';

  @override
  String get dashWaiting => 'بانتظار السائق';

  @override
  String get dashDriving => 'على الطريق';

  @override
  String dashNineInTen(String time) {
    return 'تسعة من كل عشرة توصيلات تصل خلال $time.';
  }

  @override
  String get dashNoDeliveries => 'لم تصل أي توصيلات في هذه الفترة.';

  @override
  String dashUnder(int to) {
    return 'أقل من $to دقيقة';
  }

  @override
  String dashBetween(int from, int to) {
    return '$from إلى $to دقيقة';
  }

  @override
  String dashOver(int from) {
    return '$from دقيقة أو أكثر';
  }

  @override
  String dashMinutes(int count) {
    return '$count دقيقة';
  }

  @override
  String dashMinSec(int minutes, int seconds) {
    return '$minutes د $seconds ث';
  }

  @override
  String get dashBranches => 'الفروع';

  @override
  String get dashBranch => 'الفرع';

  @override
  String get dashDeliveryShort => 'التوصيل';
}
