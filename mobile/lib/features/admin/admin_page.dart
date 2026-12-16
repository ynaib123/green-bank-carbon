import 'package:flutter/material.dart';

import '../../data/carbon_api.dart';
import '../../models/carbon_admin_data.dart';
import '../../models/carbon_challenge.dart';

ThemeData buildAdminDarkTheme() {
  const bg = Color(0xFF0B1210);
  const surface = Color(0xFF131E1B);
  const surfaceAlt = Color(0xFF1A2924);
  const emerald = Color(0xFF34D399);
  const amber = Color(0xFFF59E0B);
  const border = Color(0xFF243832);
  const ink = Color(0xFFECF5F0);
  const muted = Color(0xFF96ADA3);

  final scheme = ColorScheme.dark(
    primary: emerald,
    onPrimary: const Color(0xFF052E1F),
    primaryContainer: const Color(0xFF124533),
    onPrimaryContainer: const Color(0xFFA7F3D0),
    secondary: amber,
    onSecondary: const Color(0xFF2D1B00),
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerHighest: surfaceAlt,
    outline: border,
    error: const Color(0xFFF87171),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0F1916),
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: emerald, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF124533);
          }
          return surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFFA7F3D0);
          }
          return muted;
        }),
        side: const WidgetStatePropertyAll(BorderSide(color: border)),
      ),
    ),
  );
}

class AdminShellPage extends StatelessWidget {
  const AdminShellPage({
    super.key,
    required this.repository,
    this.onLogout,
  });

  final CarbonAdminRepository repository;
  final Future<void> Function()? onLogout;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildAdminDarkTheme(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            titleSpacing: 20,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Green Bank · Admin',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'CONSOLE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              if (onLogout != null)
                IconButton(
                  tooltip: 'Déconnexion',
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded),
                ),
              const SizedBox(width: 8),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: AdminPage(repository: repository),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              _AdminStatPill(
                icon: Icons.category_outlined,
                label: '${_categories.length} catégories',
              ),
              const SizedBox(width: 8),
              _AdminStatPill(
                icon: Icons.co2_rounded,
                label: '${_factors.length} facteurs',
              ),
              const SizedBox(width: 8),
              _AdminStatPill(
                icon: Icons.emoji_events_outlined,
                label: '${_challenges.length} défis',
              ),
              const SizedBox(width: 8),
              _AdminStatPill(
                icon: Icons.group_outlined,
                label: '${_users.length} comptes',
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

class _AdminStatPill extends StatelessWidget {
  const _AdminStatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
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
