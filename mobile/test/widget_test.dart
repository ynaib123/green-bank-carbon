import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:greenbank_mobile/data/carbon_api.dart';
import 'package:greenbank_mobile/main.dart';
import 'package:greenbank_mobile/models/carbon_activity.dart';
import 'package:greenbank_mobile/models/carbon_dashboard_summary.dart';

class FakeCarbonRepository implements CarbonActivityRepository {
  List<CarbonActivity> activities = [
    CarbonActivity(
      id: 1,
      category: 'TRANSPORT',
      amount: 25,
      currency: 'MAD',
      carbonKg: 0.1,
      createdAt: DateTime(2026, 12, 15),
    ),
  ];
  String? error;

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    if (error != null) throw Exception(error);
    return activities;
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async =>
      CarbonDashboardSummary(
        totalCarbonKgCo2e: activities.fold(
          0,
          (total, activity) => total + activity.carbonKg,
        ),
        activityCount: activities.length,
      );

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
  }) async {
    final activity = CarbonActivity(
      id: activities.length + 1,
      category: category,
      amount: amount,
      currency: 'MAD',
      carbonKg: 0.2,
      createdAt: DateTime(2026, 12, 15),
    );
    activities = [...activities, activity];
    return activity;
  }
}

void main() {
  testWidgets('shows carbon summary and activity from the repository', (
    tester,
  ) async {
    await tester.pumpWidget(GreenBankApp(repository: FakeCarbonRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Green Bank Carbon'), findsOneWidget);
    expect(find.text('0.100 kg CO₂e'), findsOneWidget);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('25.00 MAD · 15/12/2026'), findsOneWidget);
  });

  testWidgets('validates and creates an activity', (tester) async {
    final repository = FakeCarbonRepository();
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Saisis un montant supérieur à 0.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '42.50');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.activities, hasLength(2));
    expect(find.text('Activité enregistrée.'), findsOneWidget);
    expect(find.text('0.300 kg CO₂e'), findsOneWidget);
  });

  testWidgets('surfaces API errors and offers retry', (tester) async {
    final repository = FakeCarbonRepository()..error = 'API indisponible';
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Impossible de charger les activités.'), findsOneWidget);
    expect(find.textContaining('API indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}
