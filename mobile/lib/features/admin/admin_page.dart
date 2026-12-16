import 'package:flutter/material.dart';

import '../../data/carbon_api.dart';
import '../../models/carbon_admin_data.dart';
import '../../models/carbon_challenge.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key, required this.repository});

  final CarbonAdminRepository repository;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  static const _sections = ['Catégories', 'Facteurs', 'Défis', 'Comptes'];

  int _section = 0;
  bool _isLoading = true;
  String? _error;
  List<ActivityCategoryAdmin> _categories = [];
  List<CarbonFactorAdmin> _factors = [];
  List<CarbonChallenge> _challenges = [];
  List<AdminUserSummary> _users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final categories = await widget.repository.fetchAdminCategories();
      final factors = await widget.repository.fetchAdminFactors();
      final challenges = await widget.repository.fetchAdminChallenges();
      final users = await widget.repository.fetchAdminUsers();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _factors = factors;
        _challenges = challenges;
        _users = users;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _editCategory({ActivityCategoryAdmin? category}) async {
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: category?.code ?? '');
    final name = TextEditingController(text: category?.displayName ?? '');
    var active = category?.active ?? true;
    var saving = false;
    String? error;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              category == null ? 'Nouvelle catégorie' : 'Modifier la catégorie',
            ),
            content: Form(
              key: formKey,
              child: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: code,
                      enabled: !saving && category == null,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Code (ex. TRANSPORT)',
                      ),
                      validator: (value) => (value ?? '').trim().length < 2
                          ? 'Saisis un code valide.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: name,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'Nom affiché',
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Le nom est obligatoire.'
                          : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Catégorie active'),
                      value: active,
                      onChanged: saving
                          ? null
                          : (value) => setDialogState(() => active = value),
                    ),
                    if (error != null) _DialogError(error!),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          error = null;
                        });
                        final value = ActivityCategoryAdmin(
                          code: code.text.trim().toUpperCase(),
                          displayName: name.text.trim(),
                          active: active,
                        );
                        try {
                          if (category == null) {
                            await widget.repository.createAdminCategory(value);
                          } else {
                            await widget.repository.updateAdminCategory(value);
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (value) {
                          setDialogState(() {
                            saving = false;
                            error = value.toString();
                          });
                        }
                      },
                child: Text(saving ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ],
          ),
        ),
      );
      if (saved == true) await _load();
    } finally {
      code.dispose();
      name.dispose();
    }
  }

  Future<void> _editFactor({CarbonFactorAdmin? factor}) async {
    final formKey = GlobalKey<FormState>();
    final rate = TextEditingController(
      text: factor?.kgCo2ePerMad.toString() ?? '',
    );
    final region = TextEditingController(text: factor?.region ?? 'MA');
    final effective = TextEditingController(
      text: _dateOnly(factor?.effectiveFrom ?? DateTime.now()),
    );
    var categoryCode =
        factor?.categoryCode ??
        (_categories.isEmpty ? '' : _categories.first.code);
    var active = factor?.active ?? true;
    var saving = false;
    String? error;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              factor == null ? 'Nouveau facteur' : 'Modifier le facteur',
            ),
            content: Form(
              key: formKey,
              child: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: categoryCode.isEmpty
                            ? null
                            : categoryCode,
                        decoration: const InputDecoration(
                          labelText: 'Catégorie',
                        ),
                        items: _categories
                            .where((item) => item.active)
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.code,
                                child: Text(item.displayName),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (value) => setDialogState(() {
                                if (value != null) categoryCode = value;
                              }),
                        validator: (value) =>
                            value == null ? 'Choisis une catégorie.' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: region,
                        enabled: !saving,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Région (MA ou GLOBAL)',
                        ),
                        validator: (value) => (value ?? '').trim().length != 2
                            ? 'Utilise un code de 2 lettres.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: rate,
                        enabled: !saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'kg CO₂e par MAD',
                        ),
                        validator: (value) {
                          final parsed = double.tryParse(
                            (value ?? '').replaceAll(',', '.'),
                          );
                          return parsed == null || parsed <= 0
                              ? 'Saisis un facteur positif.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: effective,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Applicable à partir du (AAAA-MM-JJ)',
                        ),
                        validator: (value) =>
                            DateTime.tryParse(value ?? '') == null
                            ? 'Saisis une date valide.'
                            : null,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Facteur actif'),
                        value: active,
                        onChanged: saving
                            ? null
                            : (value) => setDialogState(() => active = value),
                      ),
                      if (error != null) _DialogError(error!),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          error = null;
                        });
                        final value = CarbonFactorAdmin(
                          id: factor?.id ?? 0,
                          categoryCode: categoryCode,
                          region: region.text.trim().toUpperCase(),
                          kgCo2ePerMad: double.parse(
                            rate.text.replaceAll(',', '.'),
                          ),
                          effectiveFrom: DateTime.parse(effective.text),
                          active: active,
                        );
                        try {
                          if (factor == null) {
                            await widget.repository.createAdminFactor(value);
                          } else {
                            await widget.repository.updateAdminFactor(value);
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (value) {
                          setDialogState(() {
                            saving = false;
                            error = value.toString();
                          });
                        }
                      },
                child: Text(saving ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ],
          ),
        ),
      );
      if (saved == true) await _load();
    } finally {
      rate.dispose();
      region.dispose();
      effective.dispose();
    }
  }

  Future<void> _editChallenge({CarbonChallenge? challenge}) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: challenge?.title ?? '');
    final description = TextEditingController(
      text: challenge?.description ?? '',
    );
    final target = TextEditingController(
      text: challenge?.targetKgCo2e.toString() ?? '',
    );
    final starts = TextEditingController(
      text: _dateOnly(challenge?.startsOn ?? DateTime.now()),
    );
    final ends = TextEditingController(
      text: _dateOnly(
        challenge?.endsOn ?? DateTime.now().add(const Duration(days: 7)),
      ),
    );
    var active = challenge?.active ?? true;
    var saving = false;
    String? error;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              challenge == null ? 'Nouveau défi' : 'Modifier le défi',
            ),
            content: Form(
              key: formKey,
              child: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: title,
                        enabled: !saving,
                        decoration: const InputDecoration(labelText: 'Titre'),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Le titre est obligatoire.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: description,
                        enabled: !saving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: target,
                        enabled: !saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Plafond carbone (kg CO₂e)',
                        ),
                        validator: (value) {
                          final parsed = double.tryParse(
                            (value ?? '').replaceAll(',', '.'),
                          );
                          return parsed == null || parsed <= 0
                              ? 'Saisis un plafond positif.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: starts,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Date de début (AAAA-MM-JJ)',
                        ),
                        validator: (value) =>
                            DateTime.tryParse(value ?? '') == null
                            ? 'Saisis une date valide.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: ends,
                        enabled: !saving,
                        decoration: const InputDecoration(
                          labelText: 'Date de fin (AAAA-MM-JJ)',
                        ),
                        validator: (value) {
                          final end = DateTime.tryParse(value ?? '');
                          final start = DateTime.tryParse(starts.text);
                          if (end == null) return 'Saisis une date valide.';
                          if (start != null && end.isBefore(start)) {
                            return 'La fin doit être après le début.';
                          }
                          return null;
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Défi actif'),
                        value: active,
                        onChanged: saving
                            ? null
                            : (value) => setDialogState(() => active = value),
                      ),
                      if (error != null) _DialogError(error!),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          error = null;
                        });
                        final value = CarbonChallenge(
                          id: challenge?.id ?? 0,
                          title: title.text.trim(),
                          description: description.text.trim(),
                          targetKgCo2e: double.parse(
                            target.text.replaceAll(',', '.'),
                          ),
                          startsOn: DateTime.parse(starts.text),
                          endsOn: DateTime.parse(ends.text),
                          active: active,
                        );
                        try {
                          if (challenge == null) {
                            await widget.repository.createAdminChallenge(value);
                          } else {
                            await widget.repository.updateAdminChallenge(value);
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (value) {
                          setDialogState(() {
                            saving = false;
                            error = value.toString();
                          });
                        }
                      },
                child: Text(saving ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ],
          ),
        ),
      );
      if (saved == true) await _load();
    } finally {
      title.dispose();
      description.dispose();
      target.dispose();
      starts.dispose();
      ends.dispose();
    }
  }

  Future<void> _deactivate(String label, Future<void> Function() action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Désactiver $label ?'),
        content: const Text('L’élément ne sera plus proposé aux utilisateurs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Désactiver'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await action();
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Désactivation impossible : $error')),
      );
    }
  }

  String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final sections = [
      _categoriesView(),
      _factorsView(),
      _challengesView(),
      _usersView(),
    ];
    final canCreate = _section != 3;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Administration',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Text('Référentiels, facteurs carbone et défis.'),
                  ],
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () {
                          if (_section == 0) _editCategory();
                          if (_section == 1) _editFactor();
                          if (_section == 2) _editChallenge();
                        },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ajouter'),
                ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<int>(
            segments: [
              for (var index = 0; index < _sections.length; index++)
                ButtonSegment(value: index, label: Text(_sections[index])),
            ],
            selected: {_section},
            onSelectionChanged: (selection) =>
                setState(() => _section = selection.first),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(_error!),
                TextButton(onPressed: _load, child: const Text('Réessayer')),
              ],
            ),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : sections[_section],
        ),
      ],
    );
  }

  Widget _categoriesView() {
    if (_categories.isEmpty) return const _AdminEmpty('Aucune catégorie.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        for (final category in _categories)
          Card(
            child: ListTile(
              title: Text(category.displayName),
              subtitle: Text(
                '${category.code} · ${category.active ? 'Active' : 'Inactive'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editCategory(category: category);
                  if (value == 'deactivate') {
                    _deactivate(
                      'la catégorie ${category.displayName}',
                      () =>
                          widget.repository.deleteAdminCategory(category.code),
                    );
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  if (category.active)
                    const PopupMenuItem(
                      value: 'deactivate',
                      child: Text('Désactiver'),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _factorsView() {
    if (_factors.isEmpty) return const _AdminEmpty('Aucun facteur carbone.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        for (final factor in _factors)
          Card(
            child: ListTile(
              title: Text(
                '${factor.categoryCode} · ${factor.kgCo2ePerMad} kg/MAD',
              ),
              subtitle: Text(
                '${factor.region} · depuis ${_dateOnly(factor.effectiveFrom)} · ${factor.active ? 'Actif' : 'Inactif'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editFactor(factor: factor);
                  if (value == 'deactivate') {
                    _deactivate(
                      'ce facteur carbone',
                      () => widget.repository.deleteAdminFactor(factor.id),
                    );
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  if (factor.active)
                    const PopupMenuItem(
                      value: 'deactivate',
                      child: Text('Désactiver'),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _challengesView() {
    if (_challenges.isEmpty) return const _AdminEmpty('Aucun défi configuré.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        for (final challenge in _challenges)
          Card(
            child: ListTile(
              title: Text(challenge.title),
              subtitle: Text(
                '${challenge.targetKgCo2e} kg CO₂e · ${_dateOnly(challenge.startsOn)} → ${_dateOnly(challenge.endsOn)} · ${challenge.active ? 'Actif' : 'Inactif'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editChallenge(challenge: challenge);
                  if (value == 'deactivate') {
                    _deactivate(
                      'le défi ${challenge.title}',
                      () =>
                          widget.repository.deleteAdminChallenge(challenge.id),
                    );
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  if (challenge.active)
                    const PopupMenuItem(
                      value: 'deactivate',
                      child: Text('Désactiver'),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _usersView() {
    if (_users.isEmpty) return const _AdminEmpty('Aucun compte utilisateur.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        for (final user in _users)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  user.role == 'ADMIN'
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline_rounded,
                ),
              ),
              title: Text(user.email),
              subtitle: Text(
                '${user.role} · créé le ${_dateOnly(user.createdAt)}',
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminEmpty extends StatelessWidget {
  const _AdminEmpty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Text(message)),
  );
}

class _DialogError extends StatelessWidget {
  const _DialogError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
