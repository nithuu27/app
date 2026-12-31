import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/password_strength_meter.dart';
import '../../widgets/status_banner.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.controller,
    required this.email,
    required this.onResetSuccess,
    required this.onBackToLogin,
  });

  final AuthController controller;
  final String email;
  final VoidCallback onResetSuccess;
  final VoidCallback onBackToLogin;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.controller.confirmPasswordReset(
      email: widget.email,
      code: _codeController.text,
      newPassword: _passwordController.text,
    );
    if (!mounted) return;
    if (ok) {
      widget.onResetSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final devCode = ctrl.devResetCode;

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
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              Icons.password_rounded,
              size: 34,
              color: colors.primary,
            ),
          ),
          title: 'Reset password',
          subtitle: 'Enter the reset code sent to ${widget.email} and choose a new password.',
          footer: TextButton(
            key: const Key('reset_back_login'),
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
                  const SizedBox(height: 14),
                ] else if (ctrl.infoMessage != null) ...[
                  StatusBanner(
                    message: ctrl.infoMessage!,
                    kind: BannerKind.info,
                  ),
                  const SizedBox(height: 14),
                ],
                if (devCode != null) ...[
                  StatusBanner(
                    message:
                        'Local mode reset code (no SMTP configured): $devCode',
                    kind: BannerKind.warning,
                    actionLabel: 'Fill code',
                    onAction: () {
                      _codeController.text = devCode;
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  key: const Key('reset_code'),
                  controller: _codeController,
                  keyboardType: ctrl.usesManualCodeVerification
                      ? TextInputType.number
                      : TextInputType.text,
                  maxLength: ctrl.usesManualCodeVerification ? 6 : null,
                  enabled: !ctrl.isBusy,
                  decoration: InputDecoration(
                    labelText: ctrl.usesManualCodeVerification
                        ? '6-digit reset code'
                        : 'Reset code from email',
                    prefixIcon: const Icon(Icons.pin_outlined),
                    counterText: '',
                  ),
                  validator: (value) => Validators.verificationCode(
                    value,
                    requireNumericSix: ctrl.usesManualCodeVerification,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('reset_new_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  enabled: !ctrl.isBusy,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'New password',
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
                  key: const Key('reset_confirm_password'),
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  enabled: !ctrl.isBusy,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Confirm new password',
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
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('reset_submit'),
                  onPressed: ctrl.isBusy ? null : _submit,
                  child: ctrl.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Text('Update Password'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
