class ActivityCategoryAdmin {
  const ActivityCategoryAdmin({
    required this.code,
    required this.displayName,
    required this.active,
  });

  final String code;
  final String displayName;
  final bool active;

  factory ActivityCategoryAdmin.fromJson(Map<String, dynamic> json) =>
      ActivityCategoryAdmin(
        code: json['code'] as String,
        displayName: json['displayName'] as String,
        active: json['active'] as bool,
      );

  Map<String, Object> toJson() => {
    'code': code,
    'displayName': displayName,
    'active': active,
  };
}

class CarbonFactorAdmin {
  const CarbonFactorAdmin({
    required this.id,
    required this.categoryCode,
    required this.region,
    required this.kgCo2ePerMad,
    required this.effectiveFrom,
    required this.active,
  });

  final int id;
  final String categoryCode;
  final String region;
  final double kgCo2ePerMad;
  final DateTime effectiveFrom;
  final bool active;

  factory CarbonFactorAdmin.fromJson(Map<String, dynamic> json) =>
      CarbonFactorAdmin(
        id: json['id'] as int,
        categoryCode: json['categoryCode'] as String,
        region: json['region'] as String,
        kgCo2ePerMad: (json['kgCo2ePerMad'] as num).toDouble(),
        effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
        active: json['active'] as bool,
      );

  Map<String, Object> toJson() => {
    'categoryCode': categoryCode,
    'region': region,
    'kgCo2ePerMad': kgCo2ePerMad,
    'effectiveFrom': effectiveFrom.toIso8601String().substring(0, 10),
    'active': active,
  };
}

class AdminUserSummary {
  const AdminUserSummary({
    required this.id,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final int id;
  final String email;
  final String role;
  final DateTime createdAt;

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) =>
      AdminUserSummary(
        id: json['id'] as int,
        email: json['email'] as String,
        role: json['role'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
