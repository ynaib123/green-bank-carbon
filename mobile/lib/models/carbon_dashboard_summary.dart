class CarbonDashboardSummary {
  const CarbonDashboardSummary({
    required this.totalCarbonKgCo2e,
    required this.activityCount,
  });

  final double totalCarbonKgCo2e;
  final int activityCount;

  factory CarbonDashboardSummary.fromJson(Map<String, dynamic> json) {
    return CarbonDashboardSummary(
      totalCarbonKgCo2e: (json['totalCarbonKgCo2e'] as num).toDouble(),
      activityCount: json['activityCount'] as int,
    );
  }
}
