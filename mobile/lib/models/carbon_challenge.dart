class CarbonChallenge {
  const CarbonChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.targetKgCo2e,
    required this.startsOn,
    required this.endsOn,
    required this.active,
  });

  final int id;
  final String title;
  final String description;
  final double targetKgCo2e;
  final DateTime startsOn;
  final DateTime endsOn;
  final bool active;

  factory CarbonChallenge.fromJson(Map<String, dynamic> json) {
    return CarbonChallenge(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      targetKgCo2e: (json['targetKgCo2e'] as num).toDouble(),
      startsOn: DateTime.parse(json['startsOn'] as String),
      endsOn: DateTime.parse(json['endsOn'] as String),
      active: json['active'] as bool,
    );
  }
}

class CarbonChallengeProgress {
  const CarbonChallengeProgress({
    required this.challengeId,
    required this.title,
    required this.targetKgCo2e,
    required this.currentKgCo2e,
    required this.withinTarget,
  });

  final int challengeId;
  final String title;
  final double targetKgCo2e;
  final double currentKgCo2e;
  final bool withinTarget;

  factory CarbonChallengeProgress.fromJson(Map<String, dynamic> json) {
    return CarbonChallengeProgress(
      challengeId: json['challengeId'] as int,
      title: json['title'] as String,
      targetKgCo2e: (json['targetKgCo2e'] as num).toDouble(),
      currentKgCo2e: (json['currentKgCo2e'] as num).toDouble(),
      withinTarget: json['withinTarget'] as bool,
    );
  }
}
