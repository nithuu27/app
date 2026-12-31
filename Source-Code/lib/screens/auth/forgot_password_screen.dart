import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/status_banner.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.controller,
    required this.onCodeSent,
    required this.onBackToLogin,
  });

  final AuthController controller;
  final void Function(String email) onCodeSent;
  final VoidCallback onBackToLogin;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final normalized = Validators.normalizeEmail(_emailController.text);
    final ok = await widget.controller.requestPasswordReset(normalized);
    if (!mounted) return;
    if (ok) {
      widget.onCodeSent(normalized);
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
          showBackButton: true,
          onBack: () {
            ctrl.clearMessages();
            widget.onBackToLogin();
          },
          header: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              Icons.lock_reset_rounded,
              size: 34,
              color: colors.onSecondaryContainer,
            ),
          ),
          title: 'Forgot password?',
          subtitle:
              'Enter the email linked to your MealMatrx account and we will send reset instructions.',
          footer: TextButton(
            key: const Key('forgot_back_login'),
            onPressed: ctrl.isBusy
                ? null
                : () {
                    ctrl.clearMessages();
                    widget.onBackToLogin();
                  },
            child: const Text('Back to Sign In'),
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
                ],
                TextFormField(
                  key: const Key('forgot_email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  enabled: !ctrl.isBusy,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    hintText: 'family@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: Validators.email,
                ),
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('forgot_submit'),
                  onPressed: ctrl.isBusy ? null : _submit,
                  child: ctrl.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Text('Send Reset Code'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
