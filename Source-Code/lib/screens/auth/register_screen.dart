import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/meal_matrx_logo.dart';
import '../../widgets/password_strength_meter.dart';
import '../../widgets/status_banner.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.controller,
    required this.onRegistered,
    required this.onGoToLogin,
  });

  final AuthController controller;
  final void Function(AuthStatus status) onRegistered;
  final VoidCallback onGoToLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _familyController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _familyController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_acceptedTerms);
    if (!formValid || !_acceptedTerms) return;

    final ok = await widget.controller.register(
      displayName: _nameController.text,
      familyName: _familyController.text,
      email: _emailController.text,
      password: _passwordController.text,
      rememberMe: true,
    );
    if (!mounted) return;
    if (ok) {
      widget.onRegistered(widget.controller.status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final isDuplicate = ctrl.errorMessage
                ?.toLowerCase()
                .contains('already exists') ??
            false;

        return AuthScaffold(
          showBackButton: true,
          onBack: () {
            ctrl.clearMessages();
            widget.onGoToLogin();
          },
          header: const MealMatrxLogo(size: 48, showWordmark: false),
          title: 'Create family account',
          subtitle: 'Start planning balanced, budget-friendly weekly meals.',
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Already have an account?',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              TextButton(
                key: const Key('register_go_login'),
                onPressed: ctrl.isBusy
                    ? null
                    : () {
                        ctrl.clearMessages();
                        widget.onGoToLogin();
                      },
                child: const Text('Sign in'),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ctrl.errorMessage != null) ...[
                  StatusBanner(
                    message: ctrl.errorMessage!,
                    kind: BannerKind.error,
                    actionLabel: isDuplicate ? 'Go to Sign In' : null,
                    onAction: isDuplicate
                        ? () {
                            ctrl.clearMessages();
                            widget.onGoToLogin();
                          }
                        : null,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  key: const Key('register_name'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  enabled: !ctrl.isBusy,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'Priya Nair',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: Validators.fullName,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('register_family'),
                  controller: _familyController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  enabled: !ctrl.isBusy,
                  decoration: const InputDecoration(
                    labelText: 'Household / family name (optional)',
                    hintText: 'The Nair Family',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  validator: Validators.familyName,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('register_email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  enabled: !ctrl.isBusy,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    hintText: 'family@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('register_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  enabled: !ctrl.isBusy,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      tooltip:
                          _obscurePassword ? 'Show password' : 'Hide password',
                    ),
                  ),
                  validator: Validators.strongPassword,
                ),
                PasswordStrengthMeter(password: _passwordController.text),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('register_confirm_password'),
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  enabled: !ctrl.isBusy,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Confirm password',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      tooltip:
                          _obscureConfirm ? 'Show password' : 'Hide password',
                    ),
                  ),
                  validator: (value) => Validators.confirmPassword(
                    value,
                    _passwordController.text,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      key: const Key('register_terms'),
                      value: _acceptedTerms,
                      onChanged: ctrl.isBusy
                          ? null
                          : (value) => setState(() {
                                _acceptedTerms = value ?? false;
                                if (_acceptedTerms) _showTermsError = false;
                              }),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: ctrl.isBusy
                            ? null
                            : () => setState(() {
                                  _acceptedTerms = !_acceptedTerms;
                                  if (_acceptedTerms) _showTermsError = false;
                                }),
                        child: Text(
                          'I agree to the MealMatrx Terms of Service and Privacy Policy.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_showTermsError)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 8),
                    child: Text(
                      'Accept the terms to continue.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.error,
                          ),
                    ),
                  ),
                const SizedBox(height: 10),
                FilledButton(
                  key: const Key('register_submit'),
                  onPressed: ctrl.isBusy ? null : _submit,
                  child: ctrl.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Text('Create Account'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
