import 'carbon_activity.dart';

class CarbonActivityPage {
  const CarbonActivityPage({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  final List<CarbonActivity> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  bool get hasPrevious => page > 0;

  bool get hasNext => page + 1 < totalPages;

  factory CarbonActivityPage.fromJson(Map<String, dynamic> json) {
    final items = (json['content'] as List<dynamic>)
        .map(
          (item) =>
              CarbonActivity.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    return CarbonActivityPage(
      items: items,
      page: json['number'] as int? ?? 0,
      size: json['size'] as int? ?? items.length,
      totalElements: json['totalElements'] as int? ?? items.length,
      totalPages: json['totalPages'] as int? ?? (items.isEmpty ? 0 : 1),
    );
  }
}
