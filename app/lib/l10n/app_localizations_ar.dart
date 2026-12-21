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
  String get demoBanner =>
      'بيانات تجريبية: الخادم غير متاح، فالطلبات محفوظة على هذا الجهاز.';

  @override
  String get retry => 'حاول مرة ثانية';

  @override
  String get errorLoad =>
      'ما قدرنا نحمّل القائمة. تأكد أن الخادم شغال وحاول مرة ثانية.';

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
  String get rewardsIntro =>
      'اكسب 10 نقاط عن كل ₪1، واستبدلها هنا أو عند الدفع.';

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
  String etaMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get etaUnderMinute => 'أقل من دقيقة';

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
  String get mapFrom => 'الفرع';

  @override
  String get mapTo => 'أنت';
}
