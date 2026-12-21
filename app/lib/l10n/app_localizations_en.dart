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
}
