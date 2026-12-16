import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/carbon_api.dart';
import '../../data/offline_carbon_repository.dart';
import '../../models/carbon_activity.dart';
import '../../models/carbon_activity_page.dart';
import '../../models/carbon_challenge.dart';
import '../../models/carbon_dashboard_summary.dart';
import '../admin/admin_page.dart';

class CarbonHomePage extends StatelessWidget {
  const CarbonHomePage({
    super.key,
    required this.repository,
    this.adminRepository,
    this.onLogout,
  });

  final CarbonActivityRepository repository;
  final CarbonAdminRepository? adminRepository;
  final Future<void> Function()? onLogout;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ActivityListFilters(),
    child: _CarbonHomeContent(
      repository: repository,
      adminRepository: adminRepository,
      onLogout: onLogout,
    ),
  );
}

class ActivityListFilters extends ChangeNotifier {
  String? category;
  String search = '';
  int page = 0;

  void setCategory(String? value) {
    if (category == value && page == 0) return;
    category = value;
    page = 0;
    notifyListeners();
  }

  void setSearch(String value) {
    final normalized = value.trim();
    if (search == normalized && page == 0) return;
    search = normalized;
    page = 0;
    notifyListeners();
  }

  void setPage(int value) {
    if (value < 0) return;
    if (page == value) return;
    page = value;
    notifyListeners();
  }
}

class _CarbonHomeContent extends StatefulWidget {
  const _CarbonHomeContent({
    required this.repository,
    this.adminRepository,
    this.onLogout,
  });

  final CarbonActivityRepository repository;
  final CarbonAdminRepository? adminRepository;
  final Future<void> Function()? onLogout;

  @override
  State<_CarbonHomeContent> createState() => _CarbonHomePageState();
}

class _CarbonHomePageState extends State<_CarbonHomeContent> {
  static const _categories = [
    'TRANSPORT',
    'GROCERIES',
    'ELECTRONICS',
    'CLOTHING',
    'RESTAURANT',
  ];

  List<CarbonActivity> _activities = [];
  CarbonActivityPage? _activityPage;
  CarbonDashboardSummary? _summary;
  List<CarbonChallenge> _challenges = [];
  List<CarbonChallengeProgress> _challengeProgress = [];
  int _activityPageRequest = 0;
  static const _activityPageSize = 10;
  bool _isLoading = true;
  bool _activityPageLoading = true;
  bool _challengesLoading = true;
  String? _loadError;
  String? _activityPageError;
  String? _challengeError;
  OfflineSyncStatus? _offlineStatus;
  int _lastPendingSyncCount = 0;
  final _activitySearchController = TextEditingController();

  int get _selectedTab {
    const tabs = ['dashboard', 'activities', 'challenges', 'admin'];
    final requestedTab = GoRouterState.of(context).uri.queryParameters['tab'];
    final index = tabs.indexOf(requestedTab ?? 'dashboard');
    final visibleTabCount = widget.adminRepository?.canAdmin == true ? 4 : 3;
    return index >= 0 && index < visibleTabCount ? index : 0;
  }

  ActivityListFilters get _activityFilters =>
      context.read<ActivityListFilters>();

  @override
  void initState() {
    super.initState();
    final Object repository = widget.repository;
    if (repository is OfflineSyncStatus) {
      _offlineStatus = repository;
      _lastPendingSyncCount = repository.pendingSyncCount;
      repository.addListener(_onOfflineStatusChanged);
    }
    _loadActivities();
    _loadActivityPage();
    _loadChallenges();
  }

  @override
  void dispose() {
    _offlineStatus?.removeListener(_onOfflineStatusChanged);
    _activitySearchController.dispose();
    super.dispose();
  }

  void _onOfflineStatusChanged() {
    final previousCount = _lastPendingSyncCount;
    _lastPendingSyncCount = _offlineStatus?.pendingSyncCount ?? 0;
    if (!mounted) return;
    setState(() {});
    if (previousCount > 0 && _lastPendingSyncCount == 0) {
      unawaited(_loadActivities());
      unawaited(_loadActivityPage());
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadActivities(),
      _loadActivityPage(),
      _loadChallenges(),
    ]);
  }

  Future<void> _loadActivities() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final result = await Future.wait([
        widget.repository.fetchActivities(),
        widget.repository.fetchDashboard(),
      ]);
      if (!mounted) return;
      setState(() {
        _activities = result[0] as List<CarbonActivity>;
        _summary = result[1] as CarbonDashboardSummary;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadActivityPage() async {
    if (!mounted) return;
    final request = ++_activityPageRequest;
    final filters = _activityFilters;
    setState(() {
      _activityPageLoading = true;
      _activityPageError = null;
    });
    try {
      final page = await widget.repository.fetchActivityPage(
        page: filters.page,
        size: _activityPageSize,
        category: filters.category ?? '',
        search: filters.search,
      );
      if (!mounted || request != _activityPageRequest) return;
      if (page.page < filters.page) {
        filters.setPage(page.page);
      }
      setState(() {
        _activityPage = page;
        _activityPageLoading = false;
      });
    } catch (error) {
      if (!mounted || request != _activityPageRequest) return;
      setState(() {
        _activityPageError = error.toString();
        _activityPageLoading = false;
      });
    }
  }

  Future<void> _loadChallenges() async {
    if (!mounted) return;
    setState(() {
      _challengesLoading = true;
      _challengeError = null;
    });
    List<CarbonChallenge>? challenges;
    List<CarbonChallengeProgress>? progress;
    final errors = <String>[];
    try {
      challenges = await widget.repository.fetchChallenges();
    } catch (error) {
      errors.add(error.toString());
    }
    try {
      progress = await widget.repository.fetchMyChallengeProgress();
    } catch (error) {
      errors.add(error.toString());
    }
    if (!mounted) return;
    setState(() {
      if (challenges != null) _challenges = challenges;
      if (progress != null) _challengeProgress = progress;
      _challengeError = errors.isEmpty ? null : errors.join('\n');
      _challengesLoading = false;
    });
  }

  Future<void> _showActivityForm({CarbonActivity? activity}) async {
    final formKey = GlobalKey<FormState>();
    var amountText = activity?.amount.toStringAsFixed(2) ?? '';
    var category = activity?.category ?? _categories.first;
    var isSaving = false;
    String? saveError;
    final categories = [
      ..._categories,
      if (activity != null && !_categories.contains(activity.category))
        activity.category,
    ];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            activity == null ? 'Ajouter une activité' : 'Modifier l’activité',
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(
                        labelText: 'Catégorie',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: categories
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(_categoryLabel(value)),
                            ),
                          )
                          .toList(),
                      onChanged: isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() => category = value);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: amountText,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Montant dépensé',
                        suffixText: 'MAD',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (value) => amountText = value,
                      validator: (value) {
                        final amount = double.tryParse(
                          (value ?? '').replaceAll(',', '.'),
                        );
                        if (amount == null || amount <= 0) {
                          return 'Saisis un montant supérieur à 0.';
                        }
                        return null;
                      },
                    ),
                    if (saveError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton.icon(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      final amount = double.parse(
                        amountText.replaceAll(',', '.'),
                      );
                      setDialogState(() {
                        isSaving = true;
                        saveError = null;
                      });
                      try {
                        CarbonActivity saved;
                        if (activity == null) {
                          saved = await widget.repository.createActivity(
                            category: category,
                            amount: amount,
                          );
                        } else {
                          saved = await widget.repository.updateActivity(
                            activity: activity,
                            category: category,
                            amount: amount,
                          );
                        }
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        await _loadActivities();
                        await _loadActivityPage();
                        _showMessage(
                          saved.syncStatus == CarbonSyncStatus.synced
                              ? activity == null
                                    ? 'Activité enregistrée.'
                                    : 'Activité modifiée.'
                              : 'Activité enregistrée hors-ligne, synchronisation en attente.',
                        );
                      } catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            isSaving = false;
                            saveError = 'Enregistrement impossible : $error';
                          });
                        }
                      }
                    },
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(isSaving ? 'Enregistrement…' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteActivity(CarbonActivity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Supprimer cette activité ?'),
        content: const Text(
          'Cette action est définitive et retirera cette dépense de tes statistiques.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.deleteActivity(activity.id);
      await _loadActivities();
      await _loadActivityPage();
      _showMessage(
        _offlineStatus != null && _offlineStatus!.pendingSyncCount > 0
            ? 'Suppression en attente de synchronisation.'
            : 'Activité supprimée.',
      );
    } catch (error) {
      _showMessage('Suppression impossible : $error');
    }
  }

  Future<void> _joinChallenge(CarbonChallenge challenge) async {
    try {
      await widget.repository.joinChallenge(challenge.id);
      await _loadChallenges();
      _showMessage('Tu as rejoint « ${challenge.title} ».');
    } catch (error) {
      _showMessage('Inscription impossible : $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.space_dashboard_outlined),
        selectedIcon: Icon(Icons.space_dashboard_rounded),
        label: 'Accueil',
      ),
      const NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long_rounded),
        label: 'Activités',
      ),
      const NavigationDestination(
        icon: Icon(Icons.emoji_events_outlined),
        selectedIcon: Icon(Icons.emoji_events_rounded),
        label: 'Défis',
      ),
      if (widget.adminRepository?.canAdmin == true)
        const NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: Icon(Icons.admin_panel_settings_rounded),
          label: 'Admin',
        ),
    ];
    final syncStatus = _offlineStatus;
    final showSyncStatus =
        syncStatus != null &&
        (syncStatus.isOffline ||
            syncStatus.pendingSyncCount > 0 ||
            syncStatus.lastSyncError != null);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.eco_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            const Text(
              'Green Bank Carbon',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
        actions: [
          if (_offlineStatus != null &&
              (_offlineStatus!.isOffline ||
                  _offlineStatus!.pendingSyncCount > 0 ||
                  _offlineStatus!.lastSyncError != null))
            IconButton(
              tooltip:
                  _offlineStatus!.lastSyncError ??
                  (_offlineStatus!.isOffline
                      ? 'Mode hors-ligne'
                      : '${_offlineStatus!.pendingSyncCount} élément(s) à synchroniser'),
              onPressed: _offlineStatus!.syncPending,
              icon: Icon(
                _offlineStatus!.isOffline
                    ? Icons.cloud_off_rounded
                    : Icons.sync_rounded,
              ),
            ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _isLoading || _challengesLoading ? null : _refreshAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Déconnexion',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
          const SizedBox(width: 8),
        ],
        bottom: syncStatus != null && showSyncStatus
            ? PreferredSize(
                preferredSize: const Size.fromHeight(42),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 9,
                  ),
                  color: syncStatus.lastSyncError != null
                      ? Theme.of(context).colorScheme.errorContainer
                      : syncStatus.isOffline
                      ? Theme.of(context).colorScheme.tertiaryContainer
                      : Theme.of(context).colorScheme.secondaryContainer,
                  child: Text(
                    syncStatus.lastSyncError ??
                        (syncStatus.isOffline
                            ? 'Mode hors-ligne · les changements seront synchronisés à la reconnexion.'
                            : '${syncStatus.pendingSyncCount} élément(s) en attente de synchronisation.'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: RefreshIndicator(
              onRefresh: _refreshAll,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.015, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_selectedTab),
                  child: _selectedTab == 0
                      ? _dashboardContent()
                      : _selectedTab == 1
                      ? _activitiesContent()
                      : _selectedTab == 2
                      ? _challengesContent()
                      : AdminPage(repository: widget.adminRepository!),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: _goToTab,
        destinations: destinations,
      ),
      floatingActionButton: _selectedTab >= 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showActivityForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter'),
            ),
    );
  }

  void _goToTab(int index) {
    const tabs = ['dashboard', 'activities', 'challenges', 'admin'];
    if (index < 0 || index >= tabs.length) return;
    context.goNamed('app', queryParameters: {'tab': tabs[index]});
  }

  Widget _dashboardContent() {
    final recent = _activities.take(4).toList();
    return ListView(
      key: const PageStorageKey('dashboard-scroll'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        const _PageHeading(
          eyebrow: 'TON ESPACE ÉCO-RESPONSABLE',
          title: 'Ton empreinte carbone',
          subtitle:
              'Comprends l’impact de tes dépenses et avance à ton rythme.',
        ),
        const SizedBox(height: 14),
        _CarbonHeroCard(
          isLoading: _isLoading,
          total: _summary?.totalCarbonKgCo2e ?? 0,
          activityCount: _summary?.activityCount ?? 0,
        ),
        if (_loadError != null) ...[
          const SizedBox(height: 14),
          _ErrorMessage(
            title: 'Impossible de charger les activités.',
            message: _loadError!,
            onRetry: _loadActivities,
          ),
        ],
        const SizedBox(height: 14),
        _EcoInsightCard(
          summary: _summary,
          isLoading: _isLoading,
          categoryLabel: _categoryLabel,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth > 680
                ? (constraints.maxWidth - 24) / 3
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    icon: Icons.receipt_long_outlined,
                    label: 'Activités ce mois',
                    value: _isLoading ? '…' : '${_summary?.activityCount ?? 0}',
                    accent: const Color(0xFF3B7A61),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    icon: Icons.category_outlined,
                    label: 'Catégories actives',
                    value: _isLoading
                        ? '…'
                        : '${_summary?.byCategory.length ?? 0}',
                    accent: const Color(0xFFB87933),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    icon: Icons.emoji_events_outlined,
                    label: 'Défis rejoints',
                    value: _challengesLoading
                        ? '…'
                        : '${_challengeProgress.length}',
                    accent: const Color(0xFF7C69B5),
                  ),
                ),
              ],
            );
          },
        ),
        if (_loadError != null) const SizedBox.shrink(),
        const SizedBox(height: 28),
        const _SectionHeading(
          title: 'Tes tendances',
          subtitle: 'Un aperçu clair de ton impact récent.',
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth > 760
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _WeeklyEmissionCard(activities: _activities),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _CategoryBreakdownCard(
                    categories: _summary?.byCategory ?? const [],
                    isLoading: _isLoading,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        _SectionHeading(
          title: 'Activités récentes',
          subtitle: _activities.isEmpty
              ? 'Tes dépenses apparaîtront ici.'
              : 'Tes dernières dépenses enregistrées.',
          trailing: TextButton(
            onPressed: () => _goToTab(1),
            child: const Text('Tout voir'),
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoading && _activities.isEmpty)
          const _LoadingPanel()
        else if (recent.isEmpty)
          const _EmptyPanel(
            icon: Icons.eco_outlined,
            title: 'Aucune activité pour le moment',
            message: 'Ajoute une dépense pour commencer à suivre ton impact.',
          )
        else
          ...recent.map(
            (activity) => _ActivityCard(
              activity: activity,
              onEdit: () => _showActivityForm(activity: activity),
              onDelete: () => _deleteActivity(activity),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _activitiesContent() {
    final filters = context.watch<ActivityListFilters>();
    final page = _activityPage;
    final activities = page?.items ?? const <CarbonActivity>[];
    final availableCategories = {
      ..._categories,
      ..._activities.map((activity) => activity.category),
      ...activities.map((activity) => activity.category),
    }.toList()..sort();
    return ListView(
      key: const PageStorageKey('activities-scroll'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        const _PageHeading(
          eyebrow: 'SUIVI DES DÉPENSES',
          title: 'Tes activités',
          subtitle: 'Modifie ou supprime une activité à tout moment.',
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _activitySearchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    filters.setSearch(value);
                    FocusScope.of(context).unfocus();
                    _loadActivityPage();
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: 'Rechercher',
                    hintText: 'Catégorie, pays, canal ou devise',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Effacer la recherche',
                      onPressed: () {
                        _activitySearchController.clear();
                        filters.setSearch('');
                        FocusScope.of(context).unfocus();
                        _loadActivityPage();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey(filters.category),
                  initialValue: filters.category ?? '',
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Catégorie',
                    prefixIcon: Icon(Icons.filter_list_rounded),
                  ),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Toutes')),
                    ...availableCategories.map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(_categoryLabel(category)),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    filters.setCategory(
                      value == null || value.isEmpty ? null : value,
                    );
                    FocusScope.of(context).unfocus();
                    _loadActivityPage();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (filters.search.isNotEmpty || filters.category != null)
                      TextButton.icon(
                        onPressed: _activityPageLoading
                            ? null
                            : () {
                                _activitySearchController.clear();
                                filters.setSearch('');
                                filters.setCategory(null);
                                FocusScope.of(context).unfocus();
                                _loadActivityPage();
                              },
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('Réinitialiser'),
                      ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: _activityPageLoading
                          ? null
                          : () {
                              filters.setSearch(
                                _activitySearchController.text,
                              );
                              FocusScope.of(context).unfocus();
                              _loadActivityPage();
                            },
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Rechercher'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (page != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: page.hasPrevious && !_activityPageLoading
                    ? () {
                        filters.setPage(page.page - 1);
                        _loadActivityPage();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
                label: const Text('Précédent'),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${page.page + 1} / ${page.totalPages == 0 ? 1 : page.totalPages}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: page.hasNext && !_activityPageLoading
                    ? () {
                        filters.setPage(page.page + 1);
                        _loadActivityPage();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('Suivant'),
                iconAlignment: IconAlignment.end,
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (_activityPageError != null)
          _ErrorMessage(
            title: 'Impossible de charger cet historique.',
            message: _activityPageError!,
            onRetry: _loadActivityPage,
          )
        else if (_activityPageLoading && page == null)
          const _LoadingPanel()
        else if (activities.isEmpty && !_activityPageLoading)
          const _EmptyPanel(
            icon: Icons.receipt_long_outlined,
            title: 'Aucun résultat',
            message: 'Modifie la recherche ou le filtre de catégorie.',
          )
        else if (page != null) ...[
          _SectionHeading(
            title: 'Historique',
            subtitle: page.totalElements == 0
                ? 'Aucune activité correspondante.'
                : 'Page ${page.page + 1} sur ${page.totalPages} · '
                      '${page.totalElements} activité(s)',
          ),
          const SizedBox(height: 12),
          if (_activityPageLoading) const LinearProgressIndicator(),
          ...activities.map(
            (activity) => _ActivityCard(
              activity: activity,
              onEdit: () => _showActivityForm(activity: activity),
              onDelete: () => _deleteActivity(activity),
            ),
          ),
        ],
      ],
    );
  }

  Widget _challengesContent() {
    final joinedIds = _challengeProgress
        .map((progress) => progress.challengeId)
        .toSet();
    final available = _challenges
        .where((challenge) => !joinedIds.contains(challenge.id))
        .toList();
    return ListView(
      key: const PageStorageKey('challenges-scroll'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        const _PageHeading(
          eyebrow: 'OBJECTIFS COLLECTIFS',
          title: 'Défis & progression',
          subtitle: 'Fixe-toi un cap et suis ton budget carbone en temps réel.',
        ),
        const SizedBox(height: 22),
        if (_challengeError != null) ...[
          _ErrorMessage(
            title: 'Impossible de charger les défis.',
            message: _challengeError!,
            onRetry: _loadChallenges,
          ),
          const SizedBox(height: 18),
        ],
        const _SectionHeading(
          title: 'Mes défis',
          subtitle: 'Ta consommation comparée au plafond carbone fixé.',
        ),
        const SizedBox(height: 12),
        if (_challengesLoading && _challengeProgress.isEmpty)
          const _LoadingPanel()
        else if (_challengeProgress.isEmpty)
          const _EmptyPanel(
            icon: Icons.flag_outlined,
            title: 'Pas encore de défi rejoint',
            message: 'Choisis un défi ci-dessous pour commencer.',
          )
        else
          ..._challengeProgress.map(
            (progress) => _JoinedChallengeCard(progress: progress),
          ),
        const SizedBox(height: 28),
        const _SectionHeading(
          title: 'À découvrir',
          subtitle: 'Rejoins un défi actif pour suivre ton objectif.',
        ),
        const SizedBox(height: 12),
        if (_challengesLoading && _challenges.isEmpty)
          const _LoadingPanel()
        else if (available.isEmpty)
          const _EmptyPanel(
            icon: Icons.park_outlined,
            title: 'Aucun nouveau défi disponible',
            message: 'Reviens bientôt pour découvrir les prochains objectifs.',
          )
        else
          ...available.map(
            (challenge) => _AvailableChallengeCard(
              challenge: challenge,
              onJoin: () => _joinChallenge(challenge),
            ),
          ),
      ],
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            letterSpacing: 1.4,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _CarbonHeroCard extends StatelessWidget {
  const _CarbonHeroCard({
    required this.isLoading,
    required this.total,
    required this.activityCount,
  });

  final bool isLoading;
  final double total;
  final int activityCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF174E3A), Color(0xFF287A58)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF174E3A).withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -30,
            child: Icon(
              Icons.eco_rounded,
              size: 150,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.eco_outlined, color: colors.tertiaryContainer),
                  const SizedBox(width: 8),
                  const Text(
                    'ÉMISSIONS ESTIMÉES CE MOIS',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 1.05,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              if (isLoading)
                const SizedBox(
                  height: 42,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              else
                TweenAnimationBuilder<double>(
                  key: ValueKey(total),
                  tween: Tween(begin: 0, end: total),
                  duration: const Duration(milliseconds: 750),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Text(
                    '${value.toStringAsFixed(3)} kg CO₂e',
                    key: const Key('carbon-total'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              const SizedBox(height: 7),
              Text(
                '$activityCount activité${activityCount == 1 ? '' : 's'} enregistrée${activityCount == 1 ? '' : 's'}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyEmissionCard extends StatelessWidget {
  const _WeeklyEmissionCard({required this.activities});

  final List<CarbonActivity> activities;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - 6 + index),
    );
    final totals = days.map((day) {
      return activities
          .where((activity) {
            final date = activity.createdAt.toLocal();
            return date.year == day.year &&
                date.month == day.month &&
                date.day == day.day;
          })
          .fold<double>(0, (total, activity) => total + activity.carbonKg);
    }).toList();

    return _ChartCard(
      title: 'Cette semaine',
      subtitle: 'Émissions par jour · kg CO₂e',
      child: _WeeklyBars(days: days, totals: totals),
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.days, required this.totals});

  final List<DateTime> days;
  final List<double> totals;

  @override
  Widget build(BuildContext context) {
    final maxValue = totals.fold<double>(
      0,
      (max, value) => value > max ? value : max,
    );
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(days.length, (index) {
          final value = totals[index];
          final targetHeight = maxValue == 0
              ? 4.0
              : (value / maxValue * 104).clamp(4.0, 104.0).toDouble();
          final isToday = index == days.length - 1;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (value > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        value.toStringAsFixed(value < 10 ? 1 : 0),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 108,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('${days[index]}-$value'),
                        tween: Tween(begin: 0, end: targetHeight),
                        duration: Duration(milliseconds: 400 + index * 65),
                        curve: Curves.easeOutCubic,
                        builder: (context, height, _) => Container(
                          width: 22,
                          height: height,
                          decoration: BoxDecoration(
                            color: isToday
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.23),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _weekdayLabel(days[index].weekday),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isToday
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.categories,
    required this.isLoading,
  });

  final List<CategoryCarbonEmission> categories;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return _ChartCard(
      title: 'Par catégorie',
      subtitle: 'Répartition des émissions ce mois-ci',
      child: isLoading
          ? const SizedBox(
              height: 130,
              child: Center(child: CircularProgressIndicator()),
            )
          : categories.isEmpty
          ? const SizedBox(
              height: 130,
              child: _EmptyHint(
                icon: Icons.pie_chart_outline_rounded,
                message:
                    'Les catégories apparaîtront après tes premières activités.',
              ),
            )
          : Column(
              children: categories.map((item) {
                final total = categories.fold<double>(
                  0,
                  (sum, category) => sum + category.carbonKgCo2e,
                );
                final share = total == 0 ? 0.0 : item.carbonKgCo2e / total;
                final color = _categoryColor(item.category);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            _categoryIcon(item.category),
                            size: 17,
                            color: color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _categoryLabel(item.category),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${item.carbonKgCo2e.toStringAsFixed(3)} kg',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: share.clamp(0, 1)),
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.easeOutCubic,
                          builder: (context, progress, _) =>
                              LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                color: color,
                                backgroundColor: color.withValues(alpha: 0.12),
                              ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.onEdit,
    required this.onDelete,
  });

  final CarbonActivity activity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(activity.category);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_categoryIcon(activity.category), color: color),
          ),
          title: Text(
            _categoryLabel(activity.category),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${activity.amount.toStringAsFixed(2)} ${activity.currency} · ${_formatDate(activity.createdAt)}',
              ),
              if (activity.syncStatus != CarbonSyncStatus.synced)
                Text(
                  switch (activity.syncStatus) {
                    CarbonSyncStatus.pendingCreate =>
                      'En attente de synchronisation · calcul carbone après connexion',
                    CarbonSyncStatus.pendingUpdate =>
                      'Modification en attente de synchronisation',
                    CarbonSyncStatus.pendingDelete =>
                      'Suppression en attente de synchronisation',
                    CarbonSyncStatus.synced => '',
                  },
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.tertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          trailing: SizedBox(
            width: 130,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    activity.syncStatus == CarbonSyncStatus.pendingCreate
                        ? 'Après synchro'
                        : '${activity.carbonKg.toStringAsFixed(3)} kg',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Options de l’activité',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Modifier'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline),
                        title: Text('Supprimer'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JoinedChallengeCard extends StatelessWidget {
  const _JoinedChallengeCard({required this.progress});

  final CarbonChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    final ratio = progress.targetKgCo2e <= 0
        ? 0.0
        : (progress.currentKgCo2e / progress.targetKgCo2e).clamp(0.0, 1.0);
    final statusColor = progress.withinTarget
        ? const Color(0xFF277A58)
        : Theme.of(context).colorScheme.error;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    progress.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    progress.withinTarget
                        ? 'Sous le plafond'
                        : 'Plafond dépassé',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${progress.currentKgCo2e.toStringAsFixed(2)} kg',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'sur ${progress.targetKgCo2e.toStringAsFixed(2)} kg CO₂e',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: ratio),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 9,
                  color: statusColor,
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${(ratio * 100).round()} % du budget carbone consommé',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailableChallengeCard extends StatelessWidget {
  const _AvailableChallengeCard({
    required this.challenge,
    required this.onJoin,
  });

  final CarbonChallenge challenge;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB87933).withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.emoji_events_outlined,
                    color: Color(0xFFB87933),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        challenge.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (challenge.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          challenge.description,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _ChallengeDetail(
                  icon: Icons.track_changes_outlined,
                  text:
                      'Plafond ${challenge.targetKgCo2e.toStringAsFixed(1)} kg CO₂e',
                ),
                _ChallengeDetail(
                  icon: Icons.event_outlined,
                  text: 'Jusqu’au ${_formatDate(challenge.endsOn)}',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onJoin,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Rejoindre'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeDetail extends StatelessWidget {
  const _ChallengeDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 5),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(message),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _EmptyHint(icon: icon, title: title, message: message),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.message, this.title});

  final IconData icon;
  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 36,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
          ),
          if (title != null) ...[
            const SizedBox(height: 10),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );
  }
}

String _categoryLabel(String category) {
  return switch (category.toUpperCase()) {
    'TRANSPORT' => 'Transport',
    'GROCERIES' => 'Courses',
    'ELECTRONICS' => 'Électronique',
    'CLOTHING' => 'Vêtements',
    'RESTAURANT' => 'Restaurant',
    _ => category,
  };
}

IconData _categoryIcon(String category) {
  return switch (category.toUpperCase()) {
    'TRANSPORT' => Icons.directions_car_outlined,
    'GROCERIES' => Icons.local_grocery_store_outlined,
    'ELECTRONICS' => Icons.devices_outlined,
    'CLOTHING' => Icons.checkroom_outlined,
    'RESTAURANT' => Icons.restaurant_outlined,
    _ => Icons.eco_outlined,
  };
}

Color _categoryColor(String category) {
  return switch (category.toUpperCase()) {
    'TRANSPORT' => const Color(0xFF377B63),
    'GROCERIES' => const Color(0xFFBC8040),
    'ELECTRONICS' => const Color(0xFF5578A8),
    'CLOTHING' => const Color(0xFF8A6CB1),
    'RESTAURANT' => const Color(0xFFCB6D5E),
    _ => const Color(0xFF66806F),
  };
}

String _weekdayLabel(int weekday) {
  return switch (weekday) {
    DateTime.monday => 'Lun',
    DateTime.tuesday => 'Mar',
    DateTime.wednesday => 'Mer',
    DateTime.thursday => 'Jeu',
    DateTime.friday => 'Ven',
    DateTime.saturday => 'Sam',
    _ => 'Dim',
  };
}

String _formatDate(DateTime date) {
  final localDate = date.toLocal();
  return '${localDate.day.toString().padLeft(2, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/'
      '${localDate.year}';
}

class _EcoInsightCard extends StatelessWidget {
  const _EcoInsightCard({
    required this.summary,
    required this.isLoading,
    required this.categoryLabel,
  });

  final CarbonDashboardSummary? summary;
  final bool isLoading;
  final String Function(String category) categoryLabel;

  @override
  Widget build(BuildContext context) {
    if (isLoading && summary == null) {
      return const SizedBox.shrink();
    }
    final categories = summary?.byCategory ?? const <CategoryCarbonEmission>[];
    final top = categories.isEmpty
        ? null
        : categories.reduce(
            (a, b) => a.carbonKgCo2e >= b.carbonKgCo2e ? a : b,
          );
    final advice = switch (top?.category.toUpperCase()) {
      'TRANSPORT' =>
        'Poste principal : ${categoryLabel(top!.category)}. Privilégie le covoiturage ou les transports en commun sur tes trajets réguliers.',
      'GROCERIES' =>
        'Poste principal : ${categoryLabel(top!.category)}. Favorise les produits locaux et de saison pour réduire l’empreinte alimentaire.',
      'ELECTRONICS' =>
        'Poste principal : ${categoryLabel(top!.category)}. Allonge la durée de vie de tes appareils ou privilégie le reconditionné.',
      'CLOTHING' =>
        'Poste principal : ${categoryLabel(top!.category)}. Privilégie les matières durables et la seconde main.',
      'RESTAURANT' =>
        'Poste principal : ${categoryLabel(top!.category)}. Alterne avec des options végétariennes pour alléger ton bilan.',
      null =>
        'Ajoute ta première activité pour obtenir un conseil personnalisé selon ton poste principal.',
      _ =>
        'Poste principal : ${categoryLabel(top!.category)}. Suis son évolution hebdomadaire pour réduire ton impact.',
    };
    return Card(
      color: const Color(0xFFEAF4EE),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.lightbulb_outline_rounded,
              color: Color(0xFF176B4D),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Conseil personnalisé',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF124D37),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    advice,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF28473B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
