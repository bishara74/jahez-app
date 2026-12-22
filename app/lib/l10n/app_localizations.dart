import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar'), Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Jahez'**
  String get appTitle;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Ahlan, {name}'**
  String greeting(String name);

  /// No description provided for @greetingSub.
  ///
  /// In en, this message translates to:
  /// **'What are you craving today?'**
  String get greetingSub;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'points'**
  String get points;

  /// No description provided for @pointsBalance.
  ///
  /// In en, this message translates to:
  /// **'{points} points'**
  String pointsBalance(int points);

  /// No description provided for @tierGREEN.
  ///
  /// In en, this message translates to:
  /// **'Green member'**
  String get tierGREEN;

  /// No description provided for @tierSILVER.
  ///
  /// In en, this message translates to:
  /// **'Silver member'**
  String get tierSILVER;

  /// No description provided for @tierGOLD.
  ///
  /// In en, this message translates to:
  /// **'Gold member'**
  String get tierGOLD;

  /// No description provided for @toNextTier.
  ///
  /// In en, this message translates to:
  /// **'{points} points to {tier}'**
  String toNextTier(int points, String tier);

  /// No description provided for @topTier.
  ///
  /// In en, this message translates to:
  /// **'You\'re at the top tier'**
  String get topTier;

  /// No description provided for @menuTab.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuTab;

  /// No description provided for @ordersTab.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get ordersTab;

  /// No description provided for @rewardsTab.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get rewardsTab;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addToOrder.
  ///
  /// In en, this message translates to:
  /// **'Add to order ({price})'**
  String addToOrder(String price);

  /// No description provided for @kcal.
  ///
  /// In en, this message translates to:
  /// **'{n} kcal'**
  String kcal(int n);

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @yourOrder.
  ///
  /// In en, this message translates to:
  /// **'Your order'**
  String get yourOrder;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your order is empty'**
  String get cartEmpty;

  /// No description provided for @cartEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Pick something from the menu to get started.'**
  String get cartEmptyHint;

  /// No description provided for @pickupFrom.
  ///
  /// In en, this message translates to:
  /// **'Pick up from'**
  String get pickupFrom;

  /// No description provided for @usePoints.
  ///
  /// In en, this message translates to:
  /// **'Use points'**
  String get usePoints;

  /// No description provided for @usePointsHint.
  ///
  /// In en, this message translates to:
  /// **'Every 100 points takes ₪1 off. You have {points}.'**
  String usePointsHint(int points);

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Points discount'**
  String get discount;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @earnPoints.
  ///
  /// In en, this message translates to:
  /// **'You\'ll earn {points} points when you pick it up'**
  String earnPoints(int points);

  /// No description provided for @placeOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get placeOrder;

  /// No description provided for @statusPLACED.
  ///
  /// In en, this message translates to:
  /// **'Order received'**
  String get statusPLACED;

  /// No description provided for @statusPREPARING.
  ///
  /// In en, this message translates to:
  /// **'Being prepared'**
  String get statusPREPARING;

  /// No description provided for @statusREADY.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get statusREADY;

  /// No description provided for @statusPICKED_UP.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get statusPICKED_UP;

  /// No description provided for @statusCANCELLED.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCANCELLED;

  /// No description provided for @hintPLACED.
  ///
  /// In en, this message translates to:
  /// **'The kitchen has your order.'**
  String get hintPLACED;

  /// No description provided for @hintPREPARING.
  ///
  /// In en, this message translates to:
  /// **'It\'s being made fresh right now.'**
  String get hintPREPARING;

  /// No description provided for @hintREADY.
  ///
  /// In en, this message translates to:
  /// **'Head to the counter and show this order number.'**
  String get hintREADY;

  /// No description provided for @hintPICKED_UP.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your meal.'**
  String get hintPICKED_UP;

  /// No description provided for @hintCANCELLED.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled. Any points you used were returned.'**
  String get hintCANCELLED;

  /// No description provided for @confirmPickup.
  ///
  /// In en, this message translates to:
  /// **'I\'ve picked it up'**
  String get confirmPickup;

  /// No description provided for @cancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get cancelOrder;

  /// No description provided for @pointsEarned.
  ///
  /// In en, this message translates to:
  /// **'+{points} points'**
  String pointsEarned(int points);

  /// No description provided for @pointsEarnedSub.
  ///
  /// In en, this message translates to:
  /// **'Added to your balance'**
  String get pointsEarnedSub;

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String orderNumber(String id);

  /// No description provided for @noOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrders;

  /// No description provided for @noOrdersHint.
  ///
  /// In en, this message translates to:
  /// **'Orders you place will show up here so you can track them.'**
  String get noOrdersHint;

  /// No description provided for @browseMenu.
  ///
  /// In en, this message translates to:
  /// **'Browse the menu'**
  String get browseMenu;

  /// No description provided for @redeem.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get redeem;

  /// No description provided for @redeemedToast.
  ///
  /// In en, this message translates to:
  /// **'Redeemed: {name}. Show this screen at the counter.'**
  String redeemedToast(String name);

  /// No description provided for @needMore.
  ///
  /// In en, this message translates to:
  /// **'{points} more'**
  String needMore(int points);

  /// No description provided for @pointsHistory.
  ///
  /// In en, this message translates to:
  /// **'Points history'**
  String get pointsHistory;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo data: the server isn\'t reachable, so orders stay on this device.'**
  String get demoBanner;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @errorLoad.
  ///
  /// In en, this message translates to:
  /// **'The menu didn\'t load. Check that the backend is running, then try again.'**
  String get errorLoad;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get switchLanguage;

  /// No description provided for @trackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track order'**
  String get trackOrder;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String items(int count);

  /// No description provided for @addedToOrder.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String addedToOrder(String name);

  /// No description provided for @viewOrder.
  ///
  /// In en, this message translates to:
  /// **'View order'**
  String get viewOrder;

  /// No description provided for @lifetime.
  ///
  /// In en, this message translates to:
  /// **'{points} lifetime points'**
  String lifetime(int points);

  /// No description provided for @rewardsIntro.
  ///
  /// In en, this message translates to:
  /// **'Earn 10 points for every ₪1. Spend them here or at checkout.'**
  String get rewardsIntro;

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get delivery;

  /// No description provided for @deliverTo.
  ///
  /// In en, this message translates to:
  /// **'Deliver to'**
  String get deliverTo;

  /// No description provided for @deliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get deliveryFee;

  /// No description provided for @nearestBranch.
  ///
  /// In en, this message translates to:
  /// **'Made at {branch}, the nearest branch'**
  String nearestBranch(String branch);

  /// No description provided for @statusOUT_FOR_DELIVERY.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusOUT_FOR_DELIVERY;

  /// No description provided for @statusDELIVERED.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDELIVERED;

  /// No description provided for @hintOUT_FOR_DELIVERY.
  ///
  /// In en, this message translates to:
  /// **'{name} has your order and is heading to you.'**
  String hintOUT_FOR_DELIVERY(String name);

  /// No description provided for @hintDELIVERED.
  ///
  /// In en, this message translates to:
  /// **'Delivered. Enjoy your meal.'**
  String get hintDELIVERED;

  /// No description provided for @hintPREPARINGDelivery.
  ///
  /// In en, this message translates to:
  /// **'It\'s being made fresh. A driver will pick it up next.'**
  String get hintPREPARINGDelivery;

  /// No description provided for @etaArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get etaArrived;

  /// No description provided for @arrivingIn.
  ///
  /// In en, this message translates to:
  /// **'Arriving in'**
  String get arrivingIn;

  /// No description provided for @yourDriver.
  ///
  /// In en, this message translates to:
  /// **'Your driver'**
  String get yourDriver;

  /// No description provided for @recenter.
  ///
  /// In en, this message translates to:
  /// **'Show whole route'**
  String get recenter;

  /// No description provided for @pointsOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'You\'ll earn {points} points when it\'s delivered'**
  String pointsOnDelivery(int points);

  /// No description provided for @onStreet.
  ///
  /// In en, this message translates to:
  /// **'On {street}'**
  String onStreet(String street);

  /// No description provided for @askJahez.
  ///
  /// In en, this message translates to:
  /// **'Ask Jahez'**
  String get askJahez;

  /// No description provided for @askPrompt1.
  ///
  /// In en, this message translates to:
  /// **'something sweet under ₪20'**
  String get askPrompt1;

  /// No description provided for @askPrompt2.
  ///
  /// In en, this message translates to:
  /// **'lunch for 2 under ₪70'**
  String get askPrompt2;

  /// No description provided for @askPrompt3.
  ///
  /// In en, this message translates to:
  /// **'a cold drink, nothing too sweet'**
  String get askPrompt3;

  /// No description provided for @askPrompt4.
  ///
  /// In en, this message translates to:
  /// **'a light vegan dinner'**
  String get askPrompt4;

  /// No description provided for @assistantEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tell me what you\'re craving, your budget, or how many people you\'re feeding.'**
  String get assistantEmpty;

  /// No description provided for @askHint.
  ///
  /// In en, this message translates to:
  /// **'Type what you feel like'**
  String get askHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @addToBagTotal.
  ///
  /// In en, this message translates to:
  /// **'Add to bag ({total})'**
  String addToBagTotal(String total);

  /// No description provided for @addedToBag.
  ///
  /// In en, this message translates to:
  /// **'Added to your bag'**
  String get addedToBag;

  /// No description provided for @aiBy.
  ///
  /// In en, this message translates to:
  /// **'Answered by {model} via OpenRouter'**
  String aiBy(String model);

  /// No description provided for @aiOffline.
  ///
  /// In en, this message translates to:
  /// **'Answered from the menu rules (AI is off)'**
  String get aiOffline;

  /// No description provided for @assistantError.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t answer that just now. Try again?'**
  String get assistantError;

  /// No description provided for @picksByAi.
  ///
  /// In en, this message translates to:
  /// **'Chosen by AI from your orders and the time of day'**
  String get picksByAi;

  /// No description provided for @picksByRules.
  ///
  /// In en, this message translates to:
  /// **'Based on your orders and the time of day'**
  String get picksByRules;

  /// No description provided for @newChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChat;

  /// No description provided for @askTry.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get askTry;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Beit Jala\'s kitchens, ready when you are'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Order ahead, follow your driver live and earn points with every order.'**
  String get welcomeBody;

  /// No description provided for @continueGuest.
  ///
  /// In en, this message translates to:
  /// **'Try it as a guest'**
  String get continueGuest;

  /// No description provided for @guestHint.
  ///
  /// In en, this message translates to:
  /// **'One tap, no sign-up. You get a demo account with points to spend.'**
  String get guestHint;

  /// No description provided for @tryOtherRoles.
  ///
  /// In en, this message translates to:
  /// **'Or look around as'**
  String get tryOtherRoles;

  /// No description provided for @tryStaff.
  ///
  /// In en, this message translates to:
  /// **'Branch staff'**
  String get tryStaff;

  /// No description provided for @tryDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get tryDriver;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address, like name@example.com'**
  String get emailInvalid;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordMissing;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get nameLabel;

  /// No description provided for @nameMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get nameMissing;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New to Jahez? Create an account'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// No description provided for @welcomeBonus.
  ///
  /// In en, this message translates to:
  /// **'New accounts start with 500 welcome points.'**
  String get welcomeBonus;

  /// No description provided for @wakingServer.
  ///
  /// In en, this message translates to:
  /// **'Waking the server. On the free plan this can take up to a minute.'**
  String get wakingServer;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email and we\'ll send you a link to choose a new password.'**
  String get resetBody;

  /// No description provided for @sendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get sendLink;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account uses that email, a reset link is on its way. It works for 30 minutes.'**
  String get resetSent;

  /// No description provided for @newPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get newPasswordTitle;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save and sign in'**
  String get savePassword;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @signedInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Signed in with Google'**
  String get signedInGoogle;

  /// No description provided for @signedInEmail.
  ///
  /// In en, this message translates to:
  /// **'Signed in with email'**
  String get signedInEmail;

  /// No description provided for @demoAccountNote.
  ///
  /// In en, this message translates to:
  /// **'You\'re on a demo account. Create your own to keep your points and orders.'**
  String get demoAccountNote;

  /// No description provided for @createOwnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create my account'**
  String get createOwnAccount;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @nameSaved.
  ///
  /// In en, this message translates to:
  /// **'Name updated'**
  String get nameSaved;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @setPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a password'**
  String get setPassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password saved. Your other devices were signed out.'**
  String get passwordChanged;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out of all devices'**
  String get signOutEverywhere;

  /// No description provided for @signOutEverywhereBody.
  ///
  /// In en, this message translates to:
  /// **'This ends your session on every phone and computer, including this one.'**
  String get signOutEverywhereBody;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @roleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get roleCustomer;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Branch staff'**
  String get roleStaff;

  /// No description provided for @roleDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get roleDriver;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @offlineDemo.
  ///
  /// In en, this message translates to:
  /// **'Offline demo'**
  String get offlineDemo;

  /// No description provided for @statusREADYDelivery.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a driver'**
  String get statusREADYDelivery;

  /// No description provided for @hintREADYDelivery.
  ///
  /// In en, this message translates to:
  /// **'Your food is packed and a driver is on the way to the branch.'**
  String get hintREADYDelivery;

  /// No description provided for @soldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get soldOut;

  /// No description provided for @staffOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get staffOrders;

  /// No description provided for @staffMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get staffMenu;

  /// No description provided for @colNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get colNew;

  /// No description provided for @colCooking.
  ///
  /// In en, this message translates to:
  /// **'In the kitchen'**
  String get colCooking;

  /// No description provided for @colReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get colReady;

  /// No description provided for @colOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get colOnTheWay;

  /// No description provided for @colDone.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get colDone;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @markReady.
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get markReady;

  /// No description provided for @waitingCustomer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer'**
  String get waitingCustomer;

  /// No description provided for @waitingDriver.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a driver'**
  String get waitingDriver;

  /// No description provided for @drivenBy.
  ///
  /// In en, this message translates to:
  /// **'With {name}'**
  String drivenBy(String name);

  /// No description provided for @allBranches.
  ///
  /// In en, this message translates to:
  /// **'All branches'**
  String get allBranches;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String minutesAgo(int minutes);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @noOrdersHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here right now.'**
  String get noOrdersHere;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @staffMenuHint.
  ///
  /// In en, this message translates to:
  /// **'Switch an item off when it runs out. Customers see it as sold out straight away, and the assistant stops suggesting it.'**
  String get staffMenuHint;

  /// No description provided for @kitchenTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get kitchenTitle;

  /// No description provided for @staffTip.
  ///
  /// In en, this message translates to:
  /// **'Tip: place an order as a guest in another tab and watch it arrive here.'**
  String get staffTip;

  /// No description provided for @driverJobs.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get driverJobs;

  /// No description provided for @availableJobs.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup at the branch'**
  String get availableJobs;

  /// No description provided for @noJobs.
  ///
  /// In en, this message translates to:
  /// **'No deliveries waiting. New ones show up here when the kitchen marks them ready.'**
  String get noJobs;

  /// No description provided for @takeJob.
  ///
  /// In en, this message translates to:
  /// **'Take this delivery'**
  String get takeJob;

  /// No description provided for @yourDelivery.
  ///
  /// In en, this message translates to:
  /// **'Your delivery'**
  String get yourDelivery;

  /// No description provided for @markDelivered.
  ///
  /// In en, this message translates to:
  /// **'Mark delivered'**
  String get markDelivered;

  /// No description provided for @shareLocation.
  ///
  /// In en, this message translates to:
  /// **'Share my live location'**
  String get shareLocation;

  /// No description provided for @sharingLocation.
  ///
  /// In en, this message translates to:
  /// **'Sharing your location with the customer'**
  String get sharingLocation;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is off. The customer sees the planned route instead.'**
  String get locationDenied;

  /// No description provided for @driveTo.
  ///
  /// In en, this message translates to:
  /// **'To {place}'**
  String driveTo(String place);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @driverTip.
  ///
  /// In en, this message translates to:
  /// **'Tip: order delivery as a guest in another tab. When the kitchen marks it ready you have 15 seconds to take it before the simulated driver does.'**
  String get driverTip;

  /// No description provided for @deliveredThanks.
  ///
  /// In en, this message translates to:
  /// **'Delivered. Nice work!'**
  String get deliveredThanks;

  /// No description provided for @paymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentTitle;

  /// No description provided for @payCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payCard;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// No description provided for @payCashDelivery.
  ///
  /// In en, this message translates to:
  /// **'Pay the driver when your order arrives'**
  String get payCashDelivery;

  /// No description provided for @payCashPickup.
  ///
  /// In en, this message translates to:
  /// **'Pay at the counter when you collect'**
  String get payCashPickup;

  /// No description provided for @addCard.
  ///
  /// In en, this message translates to:
  /// **'Add a card'**
  String get addCard;

  /// No description provided for @changeCard.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeCard;

  /// No description provided for @cardNumber.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get cardNumber;

  /// No description provided for @cardExpiry.
  ///
  /// In en, this message translates to:
  /// **'MM/YY'**
  String get cardExpiry;

  /// No description provided for @cardCvc.
  ///
  /// In en, this message translates to:
  /// **'CVC'**
  String get cardCvc;

  /// No description provided for @cardSave.
  ///
  /// In en, this message translates to:
  /// **'Save card'**
  String get cardSave;

  /// No description provided for @cardInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Check the card number'**
  String get cardInvalidNumber;

  /// No description provided for @cardInvalidExpiry.
  ///
  /// In en, this message translates to:
  /// **'Check the expiry date'**
  String get cardInvalidExpiry;

  /// No description provided for @cardInvalidCvc.
  ///
  /// In en, this message translates to:
  /// **'Check the security code'**
  String get cardInvalidCvc;

  /// No description provided for @cardTestNote.
  ///
  /// In en, this message translates to:
  /// **'Test mode, no real money moves. Use 4242 4242 4242 4242 with any future date. A card ending in 0002 is declined.'**
  String get cardTestNote;

  /// No description provided for @cardUseTest.
  ///
  /// In en, this message translates to:
  /// **'Fill in a test card'**
  String get cardUseTest;

  /// No description provided for @cardKeptLocally.
  ///
  /// In en, this message translates to:
  /// **'Only the card type and last four digits are kept on this device.'**
  String get cardKeptLocally;

  /// No description provided for @removeCard.
  ///
  /// In en, this message translates to:
  /// **'Remove card'**
  String get removeCard;

  /// No description provided for @paidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with {card}'**
  String paidWith(String card);

  /// No description provided for @cashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'{amount} in cash to the driver'**
  String cashOnDelivery(String amount);

  /// No description provided for @cashAtCounter.
  ///
  /// In en, this message translates to:
  /// **'{amount} to pay at the counter'**
  String cashAtCounter(String amount);

  /// No description provided for @paidCash.
  ///
  /// In en, this message translates to:
  /// **'Paid in cash'**
  String get paidCash;

  /// No description provided for @refundedTo.
  ///
  /// In en, this message translates to:
  /// **'Refunded to {card}'**
  String refundedTo(String card);

  /// No description provided for @paymentVoid.
  ///
  /// In en, this message translates to:
  /// **'Nothing was charged'**
  String get paymentVoid;

  /// No description provided for @paymentPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your payment'**
  String get paymentPending;

  /// No description provided for @finishPayment.
  ///
  /// In en, this message translates to:
  /// **'Finish paying'**
  String get finishPayment;

  /// No description provided for @collectCash.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount} in cash'**
  String collectCash(String amount);

  /// No description provided for @paidBadge.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidBadge;

  /// No description provided for @cashBadge.
  ///
  /// In en, this message translates to:
  /// **'Cash {amount}'**
  String cashBadge(String amount);

  /// No description provided for @promoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a promo code'**
  String get promoAdd;

  /// No description provided for @promoTitle.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoTitle;

  /// No description provided for @promoHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a code'**
  String get promoHint;

  /// No description provided for @promoApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get promoApply;

  /// No description provided for @promoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove code'**
  String get promoRemove;

  /// No description provided for @promoLine.
  ///
  /// In en, this message translates to:
  /// **'Promo {code}'**
  String promoLine(String code);

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'How was it?'**
  String get rateTitle;

  /// No description provided for @rateStars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String rateStars(int count);

  /// No description provided for @rateNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Anything the kitchen should know? (optional)'**
  String get rateNoteHint;

  /// No description provided for @rateSend.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get rateSend;

  /// No description provided for @ratedThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating this order.'**
  String get ratedThanks;

  /// No description provided for @ratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rated {average} from {count} reviews'**
  String ratingLabel(String average, int count);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search dishes and drinks'**
  String get searchHint;

  /// No description provided for @searchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dish} other{{count} dishes}}'**
  String searchCount(int count);

  /// No description provided for @searchNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that.'**
  String get searchNone;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search and filters'**
  String get searchClear;

  /// No description provided for @filterVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get filterVegetarian;

  /// No description provided for @filterUnder.
  ///
  /// In en, this message translates to:
  /// **'Under {price}'**
  String filterUnder(String price);

  /// No description provided for @filterTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get filterTopRated;

  /// No description provided for @inboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Order updates and offers will show up here.'**
  String get inboxEmpty;

  /// No description provided for @inboxUnread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Notifications} =1{Notifications, 1 unread} other{Notifications, {count} unread}}'**
  String inboxUnread(int count);

  /// No description provided for @tryManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get tryManager;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @dashTab.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashTab;

  /// No description provided for @dashPeriod.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 7{7 days} 28{4 weeks} other{12 weeks}}'**
  String dashPeriod(String days);

  /// No description provided for @dashSample.
  ///
  /// In en, this message translates to:
  /// **'Sample data. Orders placed in this demo are added to the sales and dishes as they come in.'**
  String get dashSample;

  /// No description provided for @dashSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get dashSales;

  /// No description provided for @dashUp.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 7{Up {percent}% on the 7 days before} 28{Up {percent}% on the 4 weeks before} other{Up {percent}% on the 12 weeks before}}'**
  String dashUp(String days, int percent);

  /// No description provided for @dashDown.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 7{Down {percent}% on the 7 days before} 28{Down {percent}% on the 4 weeks before} other{Down {percent}% on the 12 weeks before}}'**
  String dashDown(String days, int percent);

  /// No description provided for @dashSame.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 7{Level with the 7 days before} 28{Level with the 4 weeks before} other{Level with the 12 weeks before}}'**
  String dashSame(String days);

  /// No description provided for @dashOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get dashOrders;

  /// No description provided for @dashAverageOrder.
  ///
  /// In en, this message translates to:
  /// **'Average order'**
  String get dashAverageOrder;

  /// No description provided for @dashCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get dashCancelled;

  /// No description provided for @dashBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day: {date}'**
  String dashBestDay(String date);

  /// No description provided for @dashBestWeek.
  ///
  /// In en, this message translates to:
  /// **'Best week: {date}'**
  String dashBestWeek(String date);

  /// No description provided for @dashSoFar.
  ///
  /// In en, this message translates to:
  /// **'{date}, so far'**
  String dashSoFar(String date);

  /// No description provided for @dashOrderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order} other{{count} orders}}'**
  String dashOrderCount(int count);

  /// No description provided for @dashShowTable.
  ///
  /// In en, this message translates to:
  /// **'Show as a table'**
  String get dashShowTable;

  /// No description provided for @dashShowChart.
  ///
  /// In en, this message translates to:
  /// **'Show as a chart'**
  String get dashShowChart;

  /// No description provided for @dashDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get dashDay;

  /// No description provided for @dashWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get dashWeek;

  /// No description provided for @dashNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period yet.'**
  String get dashNoSales;

  /// No description provided for @dashDishes.
  ///
  /// In en, this message translates to:
  /// **'Top dishes'**
  String get dashDishes;

  /// No description provided for @dashSold.
  ///
  /// In en, this message translates to:
  /// **'{count} sold'**
  String dashSold(String count);

  /// No description provided for @dashAllDishes.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} dishes'**
  String dashAllDishes(int count);

  /// No description provided for @dashFewerDishes.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get dashFewerDishes;

  /// No description provided for @dashDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery times'**
  String get dashDelivery;

  /// No description provided for @dashOrderToDoor.
  ///
  /// In en, this message translates to:
  /// **'on average, from order to door'**
  String get dashOrderToDoor;

  /// No description provided for @dashFaster.
  ///
  /// In en, this message translates to:
  /// **'{time} faster than before'**
  String dashFaster(String time);

  /// No description provided for @dashSlower.
  ///
  /// In en, this message translates to:
  /// **'{time} slower than before'**
  String dashSlower(String time);

  /// No description provided for @dashKitchen.
  ///
  /// In en, this message translates to:
  /// **'In the kitchen'**
  String get dashKitchen;

  /// No description provided for @dashWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a driver'**
  String get dashWaiting;

  /// No description provided for @dashDriving.
  ///
  /// In en, this message translates to:
  /// **'On the road'**
  String get dashDriving;

  /// No description provided for @dashNineInTen.
  ///
  /// In en, this message translates to:
  /// **'Nine in ten arrive within {time}.'**
  String dashNineInTen(String time);

  /// No description provided for @dashNoDeliveries.
  ///
  /// In en, this message translates to:
  /// **'No deliveries arrived in this period.'**
  String get dashNoDeliveries;

  /// No description provided for @dashUnder.
  ///
  /// In en, this message translates to:
  /// **'Under {to} min'**
  String dashUnder(int to);

  /// No description provided for @dashBetween.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} min'**
  String dashBetween(int from, int to);

  /// No description provided for @dashOver.
  ///
  /// In en, this message translates to:
  /// **'{from} min or more'**
  String dashOver(int from);

  /// No description provided for @dashMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String dashMinutes(int count);

  /// No description provided for @dashMinSec.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} s'**
  String dashMinSec(int minutes, int seconds);

  /// No description provided for @dashBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get dashBranches;

  /// No description provided for @dashBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get dashBranch;

  /// No description provided for @dashDeliveryShort.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get dashDeliveryShort;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
