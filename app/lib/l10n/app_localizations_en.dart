// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Jahez';

  @override
  String greeting(String name) {
    return 'Ahlan, $name';
  }

  @override
  String get greetingSub => 'What are you craving today?';

  @override
  String get points => 'points';

  @override
  String pointsBalance(int points) {
    return '$points points';
  }

  @override
  String get tierGREEN => 'Green member';

  @override
  String get tierSILVER => 'Silver member';

  @override
  String get tierGOLD => 'Gold member';

  @override
  String toNextTier(int points, String tier) {
    return '$points points to $tier';
  }

  @override
  String get topTier => 'You\'re at the top tier';

  @override
  String get menuTab => 'Menu';

  @override
  String get ordersTab => 'Orders';

  @override
  String get rewardsTab => 'Rewards';

  @override
  String get all => 'All';

  @override
  String get add => 'Add';

  @override
  String addToOrder(String price) {
    return 'Add to order ($price)';
  }

  @override
  String kcal(int n) {
    return '$n kcal';
  }

  @override
  String get popular => 'Popular';

  @override
  String get quantity => 'Quantity';

  @override
  String get increase => 'Increase';

  @override
  String get decrease => 'Decrease';

  @override
  String get close => 'Close';

  @override
  String get yourOrder => 'Your order';

  @override
  String get cartEmpty => 'Your order is empty';

  @override
  String get cartEmptyHint => 'Pick something from the menu to get started.';

  @override
  String get pickupFrom => 'Pick up from';

  @override
  String get usePoints => 'Use points';

  @override
  String usePointsHint(int points) {
    return 'Every 100 points takes ₪1 off. You have $points.';
  }

  @override
  String get subtotal => 'Subtotal';

  @override
  String get discount => 'Points discount';

  @override
  String get total => 'Total';

  @override
  String earnPoints(int points) {
    return 'You\'ll earn $points points when you pick it up';
  }

  @override
  String get placeOrder => 'Place order';

  @override
  String get statusPLACED => 'Order received';

  @override
  String get statusPREPARING => 'Being prepared';

  @override
  String get statusREADY => 'Ready for pickup';

  @override
  String get statusPICKED_UP => 'Picked up';

  @override
  String get statusCANCELLED => 'Cancelled';

  @override
  String get hintPLACED => 'The kitchen has your order.';

  @override
  String get hintPREPARING => 'It\'s being made fresh right now.';

  @override
  String get hintREADY => 'Head to the counter and show this order number.';

  @override
  String get hintPICKED_UP => 'Enjoy your meal.';

  @override
  String get hintCANCELLED => 'This order was cancelled. Any points you used were returned.';

  @override
  String get confirmPickup => 'I\'ve picked it up';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String pointsEarned(int points) {
    return '+$points points';
  }

  @override
  String get pointsEarnedSub => 'Added to your balance';

  @override
  String orderNumber(String id) {
    return 'Order $id';
  }

  @override
  String get noOrders => 'No orders yet';

  @override
  String get noOrdersHint => 'Orders you place will show up here so you can track them.';

  @override
  String get browseMenu => 'Browse the menu';

  @override
  String get redeem => 'Redeem';

  @override
  String redeemedToast(String name) {
    return 'Redeemed: $name. Show this screen at the counter.';
  }

  @override
  String needMore(int points) {
    return '$points more';
  }

  @override
  String get pointsHistory => 'Points history';

  @override
  String get demoBanner => 'Demo data: the server isn\'t reachable, so orders stay on this device.';

  @override
  String get retry => 'Try again';

  @override
  String get errorLoad => 'The menu didn\'t load. Check that the backend is running, then try again.';

  @override
  String get switchLanguage => 'العربية';

  @override
  String get trackOrder => 'Track order';

  @override
  String items(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count items', one: '1 item');
    return '$_temp0';
  }

  @override
  String addedToOrder(String name) {
    return '$name added';
  }

  @override
  String get viewOrder => 'View order';

  @override
  String lifetime(int points) {
    return '$points lifetime points';
  }

  @override
  String get rewardsIntro => 'Earn 10 points for every ₪1. Spend them here or at checkout.';

  @override
  String get pickup => 'Pickup';

  @override
  String get delivery => 'Delivery';

  @override
  String get deliverTo => 'Deliver to';

  @override
  String get deliveryFee => 'Delivery fee';

  @override
  String nearestBranch(String branch) {
    return 'Made at $branch, the nearest branch';
  }

  @override
  String get statusOUT_FOR_DELIVERY => 'On the way';

  @override
  String get statusDELIVERED => 'Delivered';

  @override
  String hintOUT_FOR_DELIVERY(String name) {
    return '$name has your order and is heading to you.';
  }

  @override
  String get hintDELIVERED => 'Delivered. Enjoy your meal.';

  @override
  String get hintPREPARINGDelivery => 'It\'s being made fresh. A driver will pick it up next.';

  @override
  String get etaArrived => 'Arrived';

  @override
  String get arrivingIn => 'Arriving in';

  @override
  String get yourDriver => 'Your driver';

  @override
  String get recenter => 'Show whole route';

  @override
  String pointsOnDelivery(int points) {
    return 'You\'ll earn $points points when it\'s delivered';
  }

  @override
  String onStreet(String street) {
    return 'On $street';
  }

  @override
  String get askJahez => 'Ask Jahez';

  @override
  String get askPrompt1 => 'something sweet under ₪20';

  @override
  String get askPrompt2 => 'lunch for 2 under ₪70';

  @override
  String get askPrompt3 => 'a cold drink, nothing too sweet';

  @override
  String get askPrompt4 => 'a light vegan dinner';

  @override
  String get assistantEmpty => 'Tell me what you\'re craving, your budget, or how many people you\'re feeding.';

  @override
  String get askHint => 'Type what you feel like';

  @override
  String get send => 'Send';

  @override
  String addToBagTotal(String total) {
    return 'Add to bag ($total)';
  }

  @override
  String get addedToBag => 'Added to your bag';

  @override
  String aiBy(String model) {
    return 'Answered by $model via OpenRouter';
  }

  @override
  String get aiOffline => 'Answered from the menu rules (AI is off)';

  @override
  String get assistantError => 'I couldn\'t answer that just now. Try again?';

  @override
  String get picksByAi => 'Chosen by AI from your orders and the time of day';

  @override
  String get picksByRules => 'Based on your orders and the time of day';

  @override
  String get newChat => 'New chat';

  @override
  String get askTry => 'Try it';

  @override
  String get welcomeTitle => 'Beit Jala\'s kitchens, ready when you are';

  @override
  String get welcomeBody => 'Order ahead, follow your driver live and earn points with every order.';

  @override
  String get continueGuest => 'Try it as a guest';

  @override
  String get guestHint => 'One tap, no sign-up. You get a demo account with points to spend.';

  @override
  String get tryOtherRoles => 'Or look around as';

  @override
  String get tryStaff => 'Branch staff';

  @override
  String get tryDriver => 'Driver';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get orDivider => 'or';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailInvalid => 'Enter an email address, like name@example.com';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordMissing => 'Enter your password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get nameLabel => 'Your name';

  @override
  String get nameMissing => 'Enter your name';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get noAccount => 'New to Jahez? Create an account';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get welcomeBonus => 'New accounts start with 500 welcome points.';

  @override
  String get wakingServer => 'Waking the server. On the free plan this can take up to a minute.';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get resetBody => 'Enter your account email and we\'ll send you a link to choose a new password.';

  @override
  String get sendLink => 'Send link';

  @override
  String get resetSent => 'If an account uses that email, a reset link is on its way. It works for 30 minutes.';

  @override
  String get newPasswordTitle => 'Choose a new password';

  @override
  String get newPassword => 'New password';

  @override
  String get savePassword => 'Save and sign in';

  @override
  String get account => 'Account';

  @override
  String get signedInGoogle => 'Signed in with Google';

  @override
  String get signedInEmail => 'Signed in with email';

  @override
  String get demoAccountNote => 'You\'re on a demo account. Create your own to keep your points and orders.';

  @override
  String get createOwnAccount => 'Create my account';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get nameSaved => 'Name updated';

  @override
  String get changePassword => 'Change password';

  @override
  String get setPassword => 'Set a password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get passwordChanged => 'Password saved. Your other devices were signed out.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutEverywhere => 'Sign out of all devices';

  @override
  String get signOutEverywhereBody => 'This ends your session on every phone and computer, including this one.';

  @override
  String get language => 'Language';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleStaff => 'Branch staff';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get offlineDemo => 'Offline demo';

  @override
  String get statusREADYDelivery => 'Waiting for a driver';

  @override
  String get hintREADYDelivery => 'Your food is packed and a driver is on the way to the branch.';

  @override
  String get soldOut => 'Sold out';

  @override
  String get staffOrders => 'Orders';

  @override
  String get staffMenu => 'Menu';

  @override
  String get colNew => 'New';

  @override
  String get colCooking => 'In the kitchen';

  @override
  String get colReady => 'Ready';

  @override
  String get colOnTheWay => 'On the way';

  @override
  String get colDone => 'Done today';

  @override
  String get accept => 'Accept';

  @override
  String get reject => 'Reject';

  @override
  String get markReady => 'Mark ready';

  @override
  String get waitingCustomer => 'Waiting for the customer';

  @override
  String get waitingDriver => 'Waiting for a driver';

  @override
  String drivenBy(String name) {
    return 'With $name';
  }

  @override
  String get allBranches => 'All branches';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String get justNow => 'Just now';

  @override
  String get noOrdersHere => 'Nothing here right now.';

  @override
  String get available => 'Available';

  @override
  String get staffMenuHint =>
      'Switch an item off when it runs out. Customers see it as sold out straight away, and the assistant stops suggesting it.';

  @override
  String get kitchenTitle => 'Kitchen';

  @override
  String get staffTip => 'Tip: place an order as a guest in another tab and watch it arrive here.';

  @override
  String get driverJobs => 'Deliveries';

  @override
  String get availableJobs => 'Ready for pickup at the branch';

  @override
  String get noJobs => 'No deliveries waiting. New ones show up here when the kitchen marks them ready.';

  @override
  String get takeJob => 'Take this delivery';

  @override
  String get yourDelivery => 'Your delivery';

  @override
  String get markDelivered => 'Mark delivered';

  @override
  String get shareLocation => 'Share my live location';

  @override
  String get sharingLocation => 'Sharing your location with the customer';

  @override
  String get locationDenied => 'Location is off. The customer sees the planned route instead.';

  @override
  String driveTo(String place) {
    return 'To $place';
  }

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count items', one: '1 item');
    return '$_temp0';
  }

  @override
  String get driverTip =>
      'Tip: order delivery as a guest in another tab. When the kitchen marks it ready you have 15 seconds to take it before the simulated driver does.';

  @override
  String get deliveredThanks => 'Delivered. Nice work!';

  @override
  String get paymentTitle => 'Payment';

  @override
  String get payCard => 'Card';

  @override
  String get payCash => 'Cash';

  @override
  String get payCashDelivery => 'Pay the driver when your order arrives';

  @override
  String get payCashPickup => 'Pay at the counter when you collect';

  @override
  String get addCard => 'Add a card';

  @override
  String get changeCard => 'Change';

  @override
  String get cardNumber => 'Card number';

  @override
  String get cardExpiry => 'MM/YY';

  @override
  String get cardCvc => 'CVC';

  @override
  String get cardSave => 'Save card';

  @override
  String get cardInvalidNumber => 'Check the card number';

  @override
  String get cardInvalidExpiry => 'Check the expiry date';

  @override
  String get cardInvalidCvc => 'Check the security code';

  @override
  String get cardTestNote =>
      'Test mode, no real money moves. Use 4242 4242 4242 4242 with any future date. A card ending in 0002 is declined.';

  @override
  String get cardUseTest => 'Fill in a test card';

  @override
  String get cardKeptLocally => 'Only the card type and last four digits are kept on this device.';

  @override
  String get removeCard => 'Remove card';

  @override
  String paidWith(String card) {
    return 'Paid with $card';
  }

  @override
  String cashOnDelivery(String amount) {
    return '$amount in cash to the driver';
  }

  @override
  String cashAtCounter(String amount) {
    return '$amount to pay at the counter';
  }

  @override
  String get paidCash => 'Paid in cash';

  @override
  String refundedTo(String card) {
    return 'Refunded to $card';
  }

  @override
  String get paymentVoid => 'Nothing was charged';

  @override
  String get paymentPending => 'Waiting for your payment';

  @override
  String get finishPayment => 'Finish paying';

  @override
  String collectCash(String amount) {
    return 'Collect $amount in cash';
  }

  @override
  String get paidBadge => 'Paid';

  @override
  String cashBadge(String amount) {
    return 'Cash $amount';
  }

  @override
  String get promoAdd => 'Add a promo code';

  @override
  String get promoTitle => 'Promo code';

  @override
  String get promoHint => 'Enter a code';

  @override
  String get promoApply => 'Apply';

  @override
  String get promoRemove => 'Remove code';

  @override
  String promoLine(String code) {
    return 'Promo $code';
  }

  @override
  String get rateTitle => 'How was it?';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count stars', one: '1 star');
    return '$_temp0';
  }

  @override
  String get rateNoteHint => 'Anything the kitchen should know? (optional)';

  @override
  String get rateSend => 'Send rating';

  @override
  String get ratedThanks => 'Thanks for rating this order.';

  @override
  String ratingLabel(String average, int count) {
    return 'Rated $average from $count reviews';
  }

  @override
  String get searchHint => 'Search dishes and drinks';

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count dishes', one: '1 dish');
    return '$_temp0';
  }

  @override
  String get searchNone => 'Nothing matches that.';

  @override
  String get searchClear => 'Clear search and filters';

  @override
  String get filterVegetarian => 'Vegetarian';

  @override
  String filterUnder(String price) {
    return 'Under $price';
  }

  @override
  String get filterTopRated => 'Top rated';

  @override
  String get inboxTitle => 'Notifications';

  @override
  String get inboxEmpty => 'Order updates and offers will show up here.';

  @override
  String inboxUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications, $count unread',
      one: 'Notifications, 1 unread',
      zero: 'Notifications',
    );
    return '$_temp0';
  }

  @override
  String get tryManager => 'Manager';

  @override
  String get roleManager => 'Manager';

  @override
  String get dashTab => 'Dashboard';

  @override
  String dashPeriod(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {'7': '7 days', '28': '4 weeks', 'other': '12 weeks'});
    return '$_temp0';
  }

  @override
  String get dashSample => 'Sample data. Orders placed in this demo are added to the sales and dishes as they come in.';

  @override
  String get dashSales => 'Sales';

  @override
  String dashUp(String days, int percent) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'Up $percent% on the 7 days before',
      '28': 'Up $percent% on the 4 weeks before',
      'other': 'Up $percent% on the 12 weeks before',
    });
    return '$_temp0';
  }

  @override
  String dashDown(String days, int percent) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'Down $percent% on the 7 days before',
      '28': 'Down $percent% on the 4 weeks before',
      'other': 'Down $percent% on the 12 weeks before',
    });
    return '$_temp0';
  }

  @override
  String dashSame(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '7': 'Level with the 7 days before',
      '28': 'Level with the 4 weeks before',
      'other': 'Level with the 12 weeks before',
    });
    return '$_temp0';
  }

  @override
  String get dashOrders => 'Orders';

  @override
  String get dashAverageOrder => 'Average order';

  @override
  String get dashCancelled => 'Cancelled';

  @override
  String dashBestDay(String date) {
    return 'Best day: $date';
  }

  @override
  String dashBestWeek(String date) {
    return 'Best week: $date';
  }

  @override
  String dashSoFar(String date) {
    return '$date, so far';
  }

  @override
  String dashOrderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count orders', one: '1 order');
    return '$_temp0';
  }

  @override
  String get dashShowTable => 'Show as a table';

  @override
  String get dashShowChart => 'Show as a chart';

  @override
  String get dashDay => 'Day';

  @override
  String get dashWeek => 'Week';

  @override
  String get dashNoSales => 'No sales in this period yet.';

  @override
  String get dashDishes => 'Top dishes';

  @override
  String dashSold(String count) {
    return '$count sold';
  }

  @override
  String dashAllDishes(int count) {
    return 'Show all $count dishes';
  }

  @override
  String get dashFewerDishes => 'Show fewer';

  @override
  String get dashDelivery => 'Delivery times';

  @override
  String get dashOrderToDoor => 'on average, from order to door';

  @override
  String dashFaster(String time) {
    return '$time faster than before';
  }

  @override
  String dashSlower(String time) {
    return '$time slower than before';
  }

  @override
  String get dashKitchen => 'In the kitchen';

  @override
  String get dashWaiting => 'Waiting for a driver';

  @override
  String get dashDriving => 'On the road';

  @override
  String dashNineInTen(String time) {
    return 'Nine in ten arrive within $time.';
  }

  @override
  String get dashNoDeliveries => 'No deliveries arrived in this period.';

  @override
  String dashUnder(int to) {
    return 'Under $to min';
  }

  @override
  String dashBetween(int from, int to) {
    return '$from to $to min';
  }

  @override
  String dashOver(int from) {
    return '$from min or more';
  }

  @override
  String dashMinutes(int count) {
    return '$count min';
  }

  @override
  String dashMinSec(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String get dashBranches => 'Branches';

  @override
  String get dashBranch => 'Branch';

  @override
  String get dashDeliveryShort => 'Delivery';
}
