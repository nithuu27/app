import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/meal_matrx_logo.dart';
import '../../widgets/status_banner.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.controller,
    required this.onLoginSuccess,
    required this.onGoToRegister,
    required this.onGoToForgotPassword,
  });

  final AuthController controller;
  final void Function(AuthStatus status) onLoginSuccess;
  final VoidCallback onGoToRegister;
  final VoidCallback onGoToForgotPassword;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.controller.login(
      email: _emailController.text,
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );
    if (!mounted) return;
    if (ok) {
      widget.onLoginSuccess(widget.controller.status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return AuthScaffold(
          header: const MealMatrxLogo(size: 58),
          title: 'Welcome back',
          subtitle: 'Sign in to access your family menu and shopping list.',
          footer: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'New to MealMatrx?',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  TextButton(
                    key: const Key('login_go_register'),
                    onPressed: ctrl.isBusy
                        ? null
                        : () {
                            ctrl.clearMessages();
                            widget.onGoToRegister();
                          },
                    child: const Text('Create account'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Chip(
                avatar: Icon(
                  ctrl.isCloudBackend
                      ? Icons.cloud_done_outlined
                      : Icons.security_rounded,
                  size: 16,
                  color: colors.primary,
                ),
                label: Text(
                  ctrl.isCloudBackend
                      ? 'Backend: ${ctrl.backendName}'
                      : 'Auth: ${ctrl.backendName}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                side: BorderSide.none,
                backgroundColor: colors.surfaceContainerHighest,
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
                  ),
                  const SizedBox(height: 16),
                ] else if (ctrl.infoMessage != null) ...[
                  StatusBanner(
                    message: ctrl.infoMessage!,
                    kind: BannerKind.success,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  key: const Key('login_email'),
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
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('login_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  enabled: !ctrl.isBusy,
                  onFieldSubmitted: (_) => _submit(),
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
                  validator: Validators.loginPassword,
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          key: const Key('login_remember_me'),
                          value: _rememberMe,
                          onChanged: ctrl.isBusy
                              ? null
                              : (value) =>
                                  setState(() => _rememberMe = value ?? true),
                        ),
                        const Text('Keep me signed in'),
                      ],
                    ),
                    TextButton(
                      key: const Key('login_forgot_password'),
                      onPressed: ctrl.isBusy
                          ? null
                          : () {
                              ctrl.clearMessages();
                              widget.onGoToForgotPassword();
                            },
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('login_submit'),
                  onPressed: ctrl.isBusy ? null : _submit,
                  child: ctrl.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Text('Sign In'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
