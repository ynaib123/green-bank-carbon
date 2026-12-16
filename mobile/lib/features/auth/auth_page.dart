import 'package:flutter/material.dart';

import '../../data/auth_api.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.repository,
    required this.onAuthenticated,
  });

  final AuthRepository repository;
  final Future<void> Function() onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegistering = false;
  bool _isSubmitting = false;
  bool _passwordVisible = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      if (_isRegistering) {
        await widget.repository.register(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await widget.repository.login(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      await widget.onAuthenticated();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF5F7F3), Color(0xFFEBF2EC)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                return SingleChildScrollView(
                  padding: EdgeInsets.all(wide ? 32 : 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(width: 330, child: _BrandPanel()),
                              const SizedBox(width: 20),
                              Expanded(child: _formCard(context)),
                            ],
                          )
                        : Column(
                            children: [
                              const _BrandPanel(compact: true),
                              const SizedBox(height: 16),
                              _formCard(context),
                            ],
                          ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    final title = _isRegistering ? 'Créer un compte' : 'Bon retour';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  title,
                  key: ValueKey(title),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                _isRegistering
                    ? 'Crée ton espace pour suivre ton impact.'
                    : 'Connecte-toi pour retrouver ton suivi carbone.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 25),
              TextFormField(
                key: const Key('auth-email'),
                controller: _emailController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (value) {
                  final email = (value ?? '').trim();
                  if (!email.contains('@') || !email.contains('.')) {
                    return 'Saisis une adresse e-mail valide.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('auth-password'),
                controller: _passwordController,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _passwordVisible
                        ? 'Masquer le mot de passe'
                        : 'Afficher le mot de passe',
                    onPressed: () =>
                        setState(() => _passwordVisible = !_passwordVisible),
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                obscureText: !_passwordVisible,
                autofillHints: const [AutofillHints.password],
                validator: (value) {
                  final password = value ?? '';
                  if (_isRegistering && password.length < 10) {
                    return 'Le mot de passe doit contenir au moins 10 caractères.';
                  }
                  if (password.isEmpty) return 'Mot de passe requis.';
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('auth-error'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _isRegistering ? 'Créer mon compte' : 'Se connecter',
                      ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() {
                        _isRegistering = !_isRegistering;
                        _error = null;
                      }),
                child: Text(
                  _isRegistering
                      ? 'J’ai déjà un compte : me connecter'
                      : 'Nouveau ici ? Créer un compte',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 20 : 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF174E3A), Color(0xFF287A58)],
        ),
      ),
      child: compact
          ? Row(
              children: [
                _brandIcon(),
                const SizedBox(width: 14),
                const Expanded(child: _BrandCopy(compact: true)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _brandIcon(),
                const SizedBox(height: 30),
                const _BrandCopy(),
                const SizedBox(height: 32),
                const _BrandFeature(
                  icon: Icons.insights_outlined,
                  title: 'Comprends ton impact',
                  subtitle: 'Des repères simples, par dépense et catégorie.',
                ),
                const SizedBox(height: 18),
                const _BrandFeature(
                  icon: Icons.emoji_events_outlined,
                  title: 'Progresse à ton rythme',
                  subtitle: 'Des défis pour transformer tes habitudes.',
                ),
              ],
            ),
    );
  }

  Widget _brandIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.eco_rounded, color: Color(0xFFDCEBCF), size: 28),
    );
  }
}

class _BrandCopy extends StatelessWidget {
  const _BrandCopy({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Green Bank\nCarbon',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: 12),
          const Text(
            'Chaque choix compte. Visualise tes émissions et découvre des gestes plus durables au quotidien.',
            style: TextStyle(color: Colors.white70, height: 1.5),
          ),
        ],
      ],
    );
  }
}

class _BrandFeature extends StatelessWidget {
  const _BrandFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: const Color(0xFFDCEBCF)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
