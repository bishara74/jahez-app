double _double(Object? v) => (v as num).toDouble();
int _int(Object? v) => (v as num).toInt();
List<T> _list<T>(Object? v, T Function(Map<String, dynamic> j) f) => [
  for (final j in v as List) f(j as Map<String, dynamic>),
];

/// The manager's numbers for one period, as the server adds them up.
class Dashboard {
  const Dashboard({
    required this.days,
    required this.from,
    required this.to,
    required this.sample,
    required this.totals,
    required this.previous,
    required this.daily,
    required this.dishes,
    required this.delivery,
    required this.previousDelivery,
    required this.branches,
  });

  final int days;
  final DateTime from, to;

  /// Includes made-up history (demo managers only).
  final bool sample;
  final SalesTotals totals, previous;
  final List<SalesDay> daily;

  /// Most sold first.
  final List<DishSales> dishes;
  final DeliveryTimes delivery, previousDelivery;

  /// Highest sales first.
  final List<BranchSales> branches;

  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
    days: _int(j['days']),
    from: DateTime.parse(j['from'] as String),
    to: DateTime.parse(j['to'] as String),
    sample: j['sample'] as bool,
    totals: SalesTotals.fromJson(j['totals'] as Map<String, dynamic>),
    previous: SalesTotals.fromJson(j['previous'] as Map<String, dynamic>),
    daily: _list(j['daily'], SalesDay.fromJson),
    dishes: _list(j['dishes'], DishSales.fromJson),
    delivery: DeliveryTimes.fromJson(j['delivery'] as Map<String, dynamic>),
    previousDelivery: DeliveryTimes.fromJson(j['previousDelivery'] as Map<String, dynamic>),
    branches: _list(j['branches'], BranchSales.fromJson),
  );
}

class SalesTotals {
  const SalesTotals(this.sales, this.orders, this.cancelled);
  final double sales;
  final int orders, cancelled;

  double get averageOrder => orders == 0 ? 0 : sales / orders;

  factory SalesTotals.fromJson(Map<String, dynamic> j) =>
      SalesTotals(_double(j['sales']), _int(j['orders']), _int(j['cancelled']));
}

/// Sales of one day, or of a week starting on [date] once grouped by [weeks].
class SalesDay {
  const SalesDay(this.date, this.sales, this.orders);
  final DateTime date;
  final double sales;
  final int orders;

  factory SalesDay.fromJson(Map<String, dynamic> j) =>
      SalesDay(DateTime.parse(j['date'] as String), _double(j['sales']), _int(j['orders']));

  /// Adds days up into weeks. Expects whole weeks, which every period on offer is.
  static List<SalesDay> weeks(List<SalesDay> days) => [
    for (var i = 0; i < days.length; i += 7)
      days.skip(i + 1).take(6).fold(days[i], (a, b) => SalesDay(a.date, a.sales + b.sales, a.orders + b.orders)),
  ];
}

class DishSales {
  const DishSales({
    required this.menuItemId,
    required this.nameEn,
    required this.nameAr,
    required this.emoji,
    required this.quantity,
    required this.sales,
  });
  final String menuItemId, nameEn, nameAr, emoji;
  final int quantity;
  final double sales;

  factory DishSales.fromJson(Map<String, dynamic> j) => DishSales(
    menuItemId: j['menuItemId'] as String,
    nameEn: j['nameEn'] as String,
    nameAr: j['nameAr'] as String,
    emoji: j['emoji'] as String,
    quantity: _int(j['quantity']),
    sales: _double(j['sales']),
  );
}

/// How long arrived deliveries took, in seconds. The three stages add up to [average].
class DeliveryTimes {
  const DeliveryTimes({
    required this.count,
    required this.average,
    required this.nineInTen,
    required this.kitchen,
    required this.waiting,
    required this.driving,
    required this.bands,
  });
  final int count, average, nineInTen, kitchen, waiting, driving;
  final List<DeliveryBand> bands;

  factory DeliveryTimes.fromJson(Map<String, dynamic> j) => DeliveryTimes(
    count: _int(j['count']),
    average: _int(j['average']),
    nineInTen: _int(j['nineInTen']),
    kitchen: _int(j['kitchen']),
    waiting: _int(j['waiting']),
    driving: _int(j['driving']),
    bands: _list(j['bands'], DeliveryBand.fromJson),
  );
}

/// Deliveries that took [from] minutes up to [to]; the last band has no end.
class DeliveryBand {
  const DeliveryBand(this.from, this.to, this.count);
  final int from;
  final int? to;
  final int count;

  factory DeliveryBand.fromJson(Map<String, dynamic> j) =>
      DeliveryBand(_int(j['fromMinutes']), (j['toMinutes'] as num?)?.toInt(), _int(j['count']));
}

class BranchSales {
  const BranchSales(this.branchId, this.sales, this.orders, this.averageDelivery);
  final String branchId;
  final double sales;
  final int orders;

  /// Seconds; zero when nothing was delivered.
  final int averageDelivery;

  factory BranchSales.fromJson(Map<String, dynamic> j) =>
      BranchSales(j['branchId'] as String, _double(j['sales']), _int(j['orders']), _int(j['averageDelivery']));
}
