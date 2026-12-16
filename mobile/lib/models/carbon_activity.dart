enum CarbonSyncStatus { synced, pendingCreate, pendingUpdate, pendingDelete }

class CarbonActivity {
  const CarbonActivity({
    required this.id,
    required this.category,
    required this.amount,
    required this.currency,
    required this.carbonKg,
    required this.createdAt,
    this.countryCode = 'MA',
    this.channel = 'MOBILE',
    this.clientRequestId,
    this.syncStatus = CarbonSyncStatus.synced,
  });

  final int id;
  final String category;
  final double amount;
  final String currency;
  final double carbonKg;
  final DateTime createdAt;
  final String countryCode;
  final String channel;
  final String? clientRequestId;
  final CarbonSyncStatus syncStatus;

  CarbonActivity copyWith({
    String? category,
    double? amount,
    double? carbonKg,
    String? clientRequestId,
    CarbonSyncStatus? syncStatus,
  }) {
    return CarbonActivity(
      id: id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      currency: currency,
      carbonKg: carbonKg ?? this.carbonKg,
      createdAt: createdAt,
      countryCode: countryCode,
      channel: channel,
      clientRequestId: clientRequestId ?? this.clientRequestId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toStorageJson() => {
    'id': id,
    'merchantCategory': category,
    'amount': amount,
    'currency': currency,
    'carbonKg': carbonKg,
    'createdAt': createdAt.toIso8601String(),
    'countryCode': countryCode,
    'channel': channel,
    'clientRequestId': clientRequestId,
    'syncStatus': syncStatus.name,
  };

  factory CarbonActivity.fromJson(Map<String, dynamic> json) {
    final syncStatusName = json['syncStatus'] as String?;
    return CarbonActivity(
      id: json['id'] as int,
      category: json['merchantCategory'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      carbonKg: (json['carbonKg'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      countryCode: json['countryCode'] as String? ?? 'MA',
      channel: json['channel'] as String? ?? 'MOBILE',
      clientRequestId: json['clientRequestId'] as String?,
      syncStatus: CarbonSyncStatus.values.firstWhere(
        (status) => status.name == syncStatusName,
        orElse: () => CarbonSyncStatus.synced,
      ),
    );
  }
}
