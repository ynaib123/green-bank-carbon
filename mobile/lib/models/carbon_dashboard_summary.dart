class CarbonDashboardSummary {
  const CarbonDashboardSummary({
    required this.totalCarbonKgCo2e,
    required this.activityCount,
    this.byCategory = const [],
  });

  final double totalCarbonKgCo2e;
  final int activityCount;
  final List<CategoryCarbonEmission> byCategory;

  factory CarbonDashboardSummary.fromJson(Map<String, dynamic> json) {
    return CarbonDashboardSummary(
      totalCarbonKgCo2e: (json['totalCarbonKgCo2e'] as num).toDouble(),
      activityCount: json['activityCount'] as int,
      byCategory: (json['byCategory'] as List<dynamic>? ?? const [])
          .map(
            (item) => CategoryCarbonEmission.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}

class CategoryCarbonEmission {
  const CategoryCarbonEmission({
    required this.category,
    required this.carbonKgCo2e,
  });

  final String category;
  final double carbonKgCo2e;

  factory CategoryCarbonEmission.fromJson(Map<String, dynamic> json) {
    return CategoryCarbonEmission(
      category: json['category'] as String,
      carbonKgCo2e: (json['carbonKgCo2e'] as num).toDouble(),
    );
  }
}
