import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../providers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/status_banner.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.controller,
    required this.onVerified,
    required this.onSignedOut,
  });

  final AuthController controller;
  final VoidCallback onVerified;
  final VoidCallback onSignedOut;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = AppConfig.resendCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    final needsCode = widget.controller.usesManualCodeVerification;
    if (needsCode && !_formKey.currentState!.validate()) return;

    final ok = await widget.controller.verifyEmail(
      code: needsCode ? _codeController.text : null,
    );
    if (!mounted) return;
    if (ok) {
      widget.onVerified();
    }
  }

  Future<void> _resend() async {
    final ok = await widget.controller.resendVerificationEmail();
    if (!mounted) return;
    if (ok) {
      _startCooldown();
    }
  }

  Future<void> _logout() async {
    await widget.controller.logout();
    if (!mounted) return;
    widget.onSignedOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final email = ctrl.user?.email ?? 'your email';
        final devCode = ctrl.devVerificationCode;

        return AuthScaffold(
          header: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              Icons.mark_email_read_outlined,
              size: 38,
              color: colors.primary,
            ),
          ),
          title: 'Verify your email',
          subtitle: ctrl.usesManualCodeVerification
              ? 'Enter the 6-digit verification code sent to $email.'
              : 'We sent a verification link to $email. Open the link, then tap the button below.',
          footer: TextButton.icon(
            key: const Key('verify_sign_out'),
            onPressed: ctrl.isBusy ? null : _logout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Use a different account'),
          ),
          child: Form(
            key: _formKey,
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
                        'Local mode verification code (no SMTP configured): $devCode',
                    kind: BannerKind.warning,
                    actionLabel: 'Fill code',
                    onAction: () {
                      _codeController.text = devCode;
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                if (ctrl.usesManualCodeVerification) ...[
                  TextFormField(
                    key: const Key('verify_code_input'),
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    enabled: !ctrl.isBusy,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Verification code',
                      hintText: '000000',
                      counterText: '',
                    ),
                    validator: (value) =>
                        Validators.verificationCode(value, requireNumericSix: true),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  key: const Key('verify_submit'),
                  onPressed: ctrl.isBusy ? null : _verify,
                  child: ctrl.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : Text(
                          ctrl.usesManualCodeVerification
                              ? 'Verify & Continue'
                              : "I've verified my email",
                        ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const Key('verify_resend'),
                  onPressed: (ctrl.isBusy || _cooldownSeconds > 0)
                      ? null
                      : _resend,
                  child: Text(
                    _cooldownSeconds > 0
                        ? 'Resend code in ${_cooldownSeconds}s'
                        : 'Resend verification email',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
