import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jahez_app/data/auth/auth_session.dart';
import 'package:jahez_app/data/models/dashboard.dart';
import 'package:jahez_app/data/repositories/jahez_repository.dart';
import 'package:jahez_app/data/services/api_service.dart';
import 'package:jahez_app/data/services/demo_service.dart';
import 'package:jahez_app/data/services/role_api.dart';
import 'package:jahez_app/main.dart';
import 'package:jahez_app/ui/cart/cart_model.dart';
import 'package:jahez_app/ui/core/app_settings.dart';
import 'package:jahez_app/ui/manager/figures.dart';
import 'package:jahez_app/ui/manager/stitch_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every day sells ₪100 in 2 orders, except the third, which sells ₪300.
Map<String, dynamic> dashboard(int days, {String? branchId, bool empty = false}) => {
  'days': days,
  'from': '2026-12-01',
  'to': DateTime.utc(2026, 12, days).toIso8601String().substring(0, 10),
  'sample': true,
  'totals': {'sales': empty ? 0 : 2900.0, 'orders': empty ? 0 : 56, 'cancelled': empty ? 0 : 2},
  'previous': {'sales': empty ? 0 : 2500.0, 'orders': empty ? 0 : 50, 'cancelled': 0},
  'daily': [
    for (var i = 0; i < days; i++)
      {
        'date': DateTime.utc(2026, 12, 1 + i).toIso8601String().substring(0, 10),
        'sales': empty
            ? 0
            : i == 2
            ? 300
            : 100,
        'orders': empty ? 0 : 2,
      },
  ],
  'dishes': [
    if (!empty)
      for (final (i, id) in ['tb-musakhan', 'zt-qahwa', 'th-cone', 'tb-lentil', 'zt-mint', 'th-shake'].indexed)
        {
          'menuItemId': id,
          'nameEn': 'Dish ${i + 1}',
          'nameAr': 'طبق ${i + 1}',
          'emoji': '🍲',
          'quantity': 60 - i,
          'sales': 500,
        },
  ],
  'delivery': delivery(empty ? 0 : 20, 1800),
  'previousDelivery': delivery(empty ? 0 : 20, 1920),
  'branches': [
    for (final id in ['rmh-center', 'bjl-old', 'bth-old', 'nbl-rafidia'])
      if (branchId == null || branchId == id)
        {'branchId': id, 'sales': empty ? 0 : 725, 'orders': empty ? 0 : 14, 'averageDelivery': empty ? 0 : 1800},
  ],
};

Map<String, dynamic> delivery(int count, int average) => {
  'count': count,
  'average': average,
  'nineInTen': 2400,
  'kitchen': average - 1000,
  'waiting': 300,
  'driving': 700,
  'bands': [
    {'fromMinutes': 0, 'toMinutes': 20, 'count': count ~/ 4},
    {'fromMinutes': 20, 'toMinutes': 30, 'count': count ~/ 2},
    {'fromMinutes': 50, 'toMinutes': null, 'count': count ~/ 4},
  ],
};

void main() {
  late List<Uri> asked;
  late http.Response Function(Uri uri) answer;
  final settings = AppSettings();

  setUp(() {
    rootBundle.clear(); // cached loads never finish in the next test's clock
    asked = [];
    answer = (uri) => http.Response(
      jsonEncode(dashboard(int.parse(uri.queryParameters['days']!), branchId: uri.queryParameters['branchId'])),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> open(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final session = AuthSession(
      'http://test',
      client: MockClient(
        (r) async => r.url.path.endsWith('/auth/demo')
            ? http.Response(
                jsonEncode({
                  'accessToken': 'a',
                  'expiresIn': 900,
                  'refreshToken': 'r',
                  'user': {'id': 'm', 'name': 'Rana', 'role': jsonDecode(r.body)['role'], 'demo': true},
                }),
                200,
              )
            : http.Response('{}', 200),
      ),
    );
    final api = ApiService(
      'http://test',
      auth: session,
      client: MockClient((r) async {
        asked.add(r.url);
        return answer(r.url);
      }),
    );
    final repo = JahezRepository(api: DemoService(), demo: DemoService(), session: session, forceDemo: true);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider(create: (_) => CartModel()),
          ChangeNotifierProvider.value(value: session),
          Provider.value(value: RoleApi(api)),
          ChangeNotifierProvider.value(value: repo),
        ],
        child: const JahezApp(),
      ),
    );
    await tester.runAsync(session.restore);
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Manager'));
    await tester.tap(find.text('Manager'));
    for (var i = 0; i < 20 && repo.state != LoadState.ready; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    }
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  }

  testWidgets('a manager lands on the numbers and can change period and branch', (tester) async {
    await open(tester, const Size(1300, 1800));
    expect(find.text('₪2,900'), findsOneWidget);
    expect(find.text('Up 16% on the 4 weeks before'), findsOneWidget);
    expect(find.text('${ltr('₪300')}, 2 orders'), findsOneWidget);
    expect(find.text('Best day: Thursday 3 Dec'), findsOneWidget);
    expect(find.text('Dish 1'), findsOneWidget);
    expect(find.text('Dish 6'), findsNothing);
    expect(find.text('2 min faster than before'), findsOneWidget);
    expect(find.text('Nine in ten arrive within 40 min.'), findsOneWidget);

    await tester.tap(find.text('Show all 6 dishes'));
    await tester.pump();
    expect(find.text('Dish 6'), findsOneWidget);

    await tester.tap(find.text('7 days'));
    await settle(tester);
    expect(asked.last.queryParameters, {'days': '7'});
    expect(find.text('Up 16% on the 7 days before'), findsOneWidget);

    await tester.tap(find.text('Beit Jala Old Town'));
    await settle(tester);
    expect(asked.last.queryParameters, {'days': '7', 'branchId': 'bjl-old'});
    expect(find.text('Branches'), findsNothing);
    await tester.tap(find.text('Beit Jala Old Town')); // now only the filter says so
    await tester.pumpAndSettle();
    await tester.tap(find.text('All branches'));
    await settle(tester);
    expect(asked.last.queryParameters, {'days': '7'});
  });

  testWidgets('each column can be read by tap, by keyboard and as a table', (tester) async {
    await open(tester, const Size(1300, 1800));
    final chart = tester.getRect(find.byType(StitchChart));
    await tester.tapAt(chart.centerRight - const Offset(4, 0));
    await tester.pump();
    expect(find.text('Monday 28 Dec, so far'), findsOneWidget);
    Focus.of(tester.element(find.descendant(of: find.byType(StitchChart), matching: find.byType(MouseRegion)).first))
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('Sunday 27 Dec'), findsOneWidget);

    await tester.tap(find.byTooltip('Show as a table'));
    await tester.pump();
    expect(find.byType(StitchChart), findsNothing);
    expect(find.text('Thursday 3 Dec'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text, in both languages, busy or empty', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, const Size(340, 5000));
    expect(tester.takeException(), isNull);
    settings.toggleLanguage();
    addTearDown(() => settings.isArabic ? settings.toggleLanguage() : null);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('أفضل يوم: الخميس 3 ديسمبر'), findsOneWidget);

    answer = (uri) => http.Response(jsonEncode(dashboard(7, empty: true)), 200);
    await tester.tap(find.text('7 أيام'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('لم تصل أي توصيلات في هذه الفترة.'), findsOneWidget);
    expect(find.byType(StitchChart), findsNothing);
  });

  testWidgets('says what went wrong and tries again', (tester) async {
    final good = answer;
    answer = (_) => http.Response('{"error":"The kitchen is closed."}', 500);
    await open(tester, const Size(420, 1600));
    expect(find.text('The kitchen is closed.'), findsOneWidget);
    answer = good;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('₪2,900'), findsOneWidget);
  });

  test('weeks add up seven days each', () {
    final days = [for (var i = 0; i < 14; i++) SalesDay(DateTime(2026, 12, 1 + i), 10, 1)];
    final weeks = SalesDay.weeks(days);
    expect(weeks.map((w) => w.sales), [70, 70]);
    expect(weeks.last.date, DateTime(2026, 12, 8));
  });

  test('figures round honestly', () {
    expect(axisTicks(5762), [0, 2000, 4000, 6000]);
    expect(axisTicks(0), [0, 1]);
    // 12.6 + 4.6 + 12.4 min is 29.6, so the parts must make 30.
    final parts = wholeMinutes([756, 276, 744]);
    expect(parts.fold(0, (a, b) => a + b), 30 * 60);
    expect(percent(1, 500), ltr('<1%'));
    expect(change(5, 0), isNull);
  });
}
