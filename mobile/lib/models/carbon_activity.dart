class CarbonActivity {
  const CarbonActivity({
    required this.id,
    required this.category,
    required this.amount,
    required this.currency,
    required this.carbonKg,
    required this.createdAt,
  });

  final int id;
  final String category;
  final double amount;
  final String currency;
  final double carbonKg;
  final DateTime createdAt;

  factory CarbonActivity.fromJson(Map<String, dynamic> json) {
    return CarbonActivity(
      id: json['id'] as int,
      category: json['merchantCategory'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      carbonKg: (json['carbonKg'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
