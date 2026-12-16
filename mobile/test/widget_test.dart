import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:greenbank_mobile/data/carbon_api.dart';
import 'package:greenbank_mobile/main.dart';
import 'package:greenbank_mobile/models/carbon_admin_data.dart';
import 'package:greenbank_mobile/models/carbon_activity.dart';
import 'package:greenbank_mobile/models/carbon_activity_page.dart';
import 'package:greenbank_mobile/models/carbon_challenge.dart';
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
  final List<CarbonChallenge> challenges = [
    CarbonChallenge(
      id: 8,
      title: 'Semaine légère',
      description: 'Garde tes émissions sous contrôle cette semaine.',
      targetKgCo2e: 10,
      startsOn: DateTime(2026, 12, 1),
      endsOn: DateTime(2026, 12, 31),
      active: true,
    ),
  ];
  final List<CarbonChallengeProgress> challengeProgress = [];
  String? error;
  String lastActivitySearch = '';
  String lastActivityCategory = '';
  int lastActivityPage = 0;
  int lastActivityTotalElements = 0;
  int lastActivityTotalPages = 0;

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    if (error != null) throw Exception(error);
    return activities;
  }

  @override
  Future<CarbonActivityPage> fetchActivityPage({
    required int page,
    required int size,
    String category = '',
    String search = '',
  }) async {
    if (error != null) throw Exception(error);
    lastActivityPage = page;
    lastActivityCategory = category;
    lastActivitySearch = search;
    final filtered =
        activities
            .where(
              (activity) =>
                  (category.isEmpty ||
                      activity.category.toLowerCase().contains(
                        category.toLowerCase(),
                      )) &&
                  (search.isEmpty ||
                      activity.category.toLowerCase().contains(
                        search.toLowerCase(),
                      ) ||
                      activity.currency.toLowerCase().contains(
                        search.toLowerCase(),
                      )),
            )
            .toList()
          ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    final start = page * size;
    final end = start + size < filtered.length ? start + size : filtered.length;
    lastActivityTotalElements = filtered.length;
    lastActivityTotalPages = (filtered.length / size).ceil();
    return CarbonActivityPage(
      items: start >= filtered.length ? const [] : filtered.sublist(start, end),
      page: page,
      size: size,
      totalElements: filtered.length,
      totalPages: lastActivityTotalPages,
    );
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async =>
      CarbonDashboardSummary(
        totalCarbonKgCo2e: activities.fold(
          0,
          (total, activity) => total + activity.carbonKg,
        ),
        activityCount: activities.length,
        byCategory: [
          for (final category
              in activities.map((item) => item.category).toSet())
            CategoryCarbonEmission(
              category: category,
              carbonKgCo2e: activities
                  .where((item) => item.category == category)
                  .fold(0, (total, item) => total + item.carbonKg),
            ),
        ],
      );

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
    String? clientRequestId,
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

  @override
  Future<CarbonActivity> updateActivity({
    required CarbonActivity activity,
    required String category,
    required double amount,
  }) async {
    final updated = activity.copyWith(category: category, amount: amount);
    final index = activities.indexWhere((item) => item.id == activity.id);
    activities[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteActivity(int id) async {
    activities.removeWhere((activity) => activity.id == id);
  }

  @override
  Future<List<CarbonChallenge>> fetchChallenges() async => challenges;

  @override
  Future<List<CarbonChallengeProgress>> fetchMyChallengeProgress() async =>
      challengeProgress;

  @override
  Future<CarbonChallengeProgress> joinChallenge(int challengeId) async {
    final challenge = challenges.singleWhere((item) => item.id == challengeId);
    final progress = CarbonChallengeProgress(
      challengeId: challenge.id,
      title: challenge.title,
      targetKgCo2e: challenge.targetKgCo2e,
      currentKgCo2e: 0.1,
      withinTarget: true,
    );
    challengeProgress.add(progress);
    return progress;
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
    await tester.scrollUntilVisible(
      find.text('Transport'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Transport'), findsWidgets);
    expect(find.text('25.00 MAD · 15/12/2026'), findsOneWidget);
    expect(find.text('Cette semaine'), findsOneWidget);
    expect(find.text('Par catégorie'), findsOneWidget);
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

  testWidgets('edits an activity from its action menu', (tester) async {
    final repository = FakeCarbonRepository();
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Activités').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Options de l’activité').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options de l’activité').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '55.75');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.activities.single.amount, 55.75);
    expect(find.text('Activité modifiée.'), findsOneWidget);
  });

  testWidgets('searches, filters, and paginates activities', (tester) async {
    final repository = FakeCarbonRepository()
      ..activities = List.generate(
        12,
        (index) => CarbonActivity(
          id: index + 1,
          category: index.isEven ? 'TRANSPORT' : 'GROCERIES',
          amount: 25 + index.toDouble(),
          currency: 'MAD',
          carbonKg: 0.1,
          createdAt: DateTime(2026, 12, 15).add(Duration(days: index)),
        ),
      );
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Activités').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'TRANSPORT');
    await tester.tap(find.widgetWithText(FilledButton, 'Rechercher'));
    await tester.pumpAndSettle();
    expect(repository.lastActivitySearch, 'TRANSPORT');
    expect(repository.lastActivityPage, 0);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses').last);
    await tester.pumpAndSettle();
    expect(repository.lastActivityCategory, 'GROCERIES');

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toutes').last);
    await tester.pumpAndSettle();
    expect(repository.lastActivityCategory, isEmpty);
    expect(repository.lastActivitySearch, isEmpty);
    expect(repository.lastActivityTotalElements, 12);
    expect(repository.lastActivityTotalPages, 2);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Suivant'));
    await tester.pumpAndSettle();
    expect(repository.lastActivityPage, 1);
  });

  testWidgets('confirms before deleting an activity', (tester) async {
    final repository = FakeCarbonRepository();
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Activités').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Options de l’activité').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options de l’activité').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer').first);
    await tester.pumpAndSettle();
    expect(repository.activities, hasLength(1));

    await tester.tap(find.text('Supprimer').last);
    await tester.pumpAndSettle();

    expect(repository.activities, isEmpty);
    expect(find.text('Activité supprimée.'), findsOneWidget);
  });

  testWidgets('joins a challenge and displays its progress', (tester) async {
    final repository = FakeCarbonRepository();
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Défis'));
    await tester.pumpAndSettle();
    expect(find.text('Semaine légère'), findsOneWidget);

    await tester.ensureVisible(find.text('Rejoindre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rejoindre'));
    await tester.pumpAndSettle();

    expect(repository.challengeProgress, hasLength(1));
    expect(find.text('Sous le plafond'), findsOneWidget);
    expect(find.text('1 % du budget carbone consommé'), findsOneWidget);
  });

  testWidgets('surfaces API errors and offers retry', (tester) async {
    final repository = FakeCarbonRepository()..error = 'API indisponible';
    await tester.pumpWidget(GreenBankApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Impossible de charger les activités.'), findsOneWidget);
    expect(find.textContaining('API indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('shows administration screens only for administrator sessions', (
    tester,
  ) async {
    final adminRepository = FakeCarbonAdminRepository();
    await tester.pumpWidget(
      GreenBankApp(
        repository: FakeCarbonRepository(),
        adminRepository: adminRepository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Green Bank · Admin'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Tableau'), findsNothing);
    expect(find.text('Activités'), findsNothing);
    expect(
      Theme.of(tester.element(find.text('Administration'))).brightness,
      Brightness.dark,
    );

    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('Catégories'), findsOneWidget);
    await tester.tap(find.text('Comptes'));
    await tester.pumpAndSettle();
    expect(find.text('student@example.com'), findsOneWidget);
  });

  testWidgets('does not show administration navigation to regular users', (
    tester,
  ) async {
    await tester.pumpWidget(
      GreenBankApp(
        repository: FakeCarbonRepository(),
        adminRepository: FakeCarbonAdminRepository(admin: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsNothing);
  });
}

class FakeCarbonAdminRepository implements CarbonAdminRepository {
  FakeCarbonAdminRepository({this.admin = true});

  final bool admin;

  @override
  bool get canAdmin => admin;

  @override
  Future<List<ActivityCategoryAdmin>> fetchAdminCategories() async => [
    const ActivityCategoryAdmin(
      code: 'TRANSPORT',
      displayName: 'Transport',
      active: true,
    ),
  ];

  @override
  Future<List<CarbonFactorAdmin>> fetchAdminFactors() async => [];

  @override
  Future<List<CarbonChallenge>> fetchAdminChallenges() async => [];

  @override
  Future<List<AdminUserSummary>> fetchAdminUsers() async => [
    AdminUserSummary(
      id: 7,
      email: 'student@example.com',
      role: 'USER',
      createdAt: DateTime(2026, 12, 15),
    ),
  ];

  @override
  Future<ActivityCategoryAdmin> createAdminCategory(
    ActivityCategoryAdmin category,
  ) async => category;

  @override
  Future<ActivityCategoryAdmin> updateAdminCategory(
    ActivityCategoryAdmin category,
  ) async => category;

  @override
  Future<void> deleteAdminCategory(String code) async {}

  @override
  Future<CarbonFactorAdmin> createAdminFactor(CarbonFactorAdmin factor) async =>
      factor;

  @override
  Future<CarbonFactorAdmin> updateAdminFactor(CarbonFactorAdmin factor) async =>
      factor;

  @override
  Future<void> deleteAdminFactor(int id) async {}

  @override
  Future<CarbonChallenge> createAdminChallenge(
    CarbonChallenge challenge,
  ) async => challenge;

  @override
  Future<CarbonChallenge> updateAdminChallenge(
    CarbonChallenge challenge,
  ) async => challenge;

  @override
  Future<void> deleteAdminChallenge(int id) async {}
}
