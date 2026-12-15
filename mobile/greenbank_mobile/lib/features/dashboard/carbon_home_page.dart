import 'package:flutter/material.dart';

import '../../data/carbon_api.dart';
import '../../models/carbon_activity.dart';
import '../../models/carbon_dashboard_summary.dart';

class CarbonHomePage extends StatefulWidget {
  const CarbonHomePage({super.key, required this.repository, this.onLogout});

  final CarbonActivityRepository repository;
  final Future<void> Function()? onLogout;

  @override
  State<CarbonHomePage> createState() => _CarbonHomePageState();
}

class _CarbonHomePageState extends State<CarbonHomePage> {
  static const _categories = [
    'TRANSPORT',
    'GROCERIES',
    'ELECTRONICS',
    'CLOTHING',
    'RESTAURANT',
  ];

  List<CarbonActivity> _activities = [];
  CarbonDashboardSummary? _summary;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final result = await Future.wait([
        widget.repository.fetchActivities(),
        widget.repository.fetchDashboard(),
      ]);
      final activities = result[0] as List<CarbonActivity>;
      final summary = result[1] as CarbonDashboardSummary;
      if (!mounted) return;
      setState(() {
        _activities = activities;
        _summary = summary;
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

  Future<void> _showAddActivityDialog() async {
    final formKey = GlobalKey<FormState>();
    var category = _categories.first;
    var amountText = '';

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogBuildContext, setDialogState) => AlertDialog(
          title: const Text('Ajouter une activité'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    items: _categories
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(_categoryLabel(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => category = value);
                      }
                    },
                  ),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Montant dépensé (MAD)',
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
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogBuildContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final amount = double.parse(amountText.replaceAll(',', '.'));
                Navigator.pop(dialogBuildContext);
                try {
                  await widget.repository.createActivity(
                    category: category,
                    amount: amount,
                  );
                  await _loadActivities();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Activité enregistrée.')),
                    );
                  }
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Échec de l’enregistrement : $error'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Green Bank Carbon',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Déconnexion',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout),
            ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _isLoading ? null : _loadActivities,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadActivities,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Text(
              'Ton empreinte carbone',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Suis l’impact de tes dépenses au quotidien.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 20),
            _SummaryCard(
              isLoading: _isLoading,
              totalCarbonKg: _summary?.totalCarbonKgCo2e ?? 0,
              activityCount: _summary?.activityCount ?? 0,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Activités récentes',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text('${_activities.length}'),
              ],
            ),
            if (_loadError != null) ...[
              const SizedBox(height: 16),
              _ErrorMessage(message: _loadError!, onRetry: _loadActivities),
            ] else if (_isLoading) ...[
              const SizedBox(height: 32),
              const Center(child: CircularProgressIndicator()),
            ] else if (_activities.isEmpty) ...[
              const SizedBox(height: 28),
              const _EmptyActivities(),
            ] else ...[
              const SizedBox(height: 8),
              ..._activities.map(
                (activity) => _ActivityTile(activity: activity),
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddActivityDialog,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.isLoading,
    required this.totalCarbonKg,
    required this.activityCount,
  });

  final bool isLoading;
  final double totalCarbonKg;
  final int activityCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primary,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.eco_outlined, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Émissions estimées',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (isLoading)
              const SizedBox(
                height: 38,
                width: 38,
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Text(
                '${totalCarbonKg.toStringAsFixed(3)} kg CO₂e',
                key: const Key('carbon-total'),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              '$activityCount activité${activityCount == 1 ? '' : 's'} enregistrée${activityCount == 1 ? '' : 's'}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity});

  final CarbonActivity activity;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(_categoryIcon(activity.category)),
        ),
        title: Text(_categoryLabel(activity.category)),
        subtitle: Text(
          '${activity.amount.toStringAsFixed(2)} ${activity.currency} · ${_formatDate(activity.createdAt)}',
        ),
        trailing: Text(
          '${activity.carbonKg.toStringAsFixed(3)} kg',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message, required this.onRetry});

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
            const Text(
              'Impossible de charger les activités.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(message),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onRetry,
                child: const Text('Réessayer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyActivities extends StatelessWidget {
  const _EmptyActivities();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          Icons.eco_outlined,
          size: 44,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 8),
        const Text('Aucune activité pour le moment.'),
        const Text('Ajoute ta première dépense pour estimer son impact.'),
      ],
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

String _formatDate(DateTime date) {
  final localDate = date.toLocal();
  return '${localDate.day.toString().padLeft(2, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/'
      '${localDate.year}';
}
