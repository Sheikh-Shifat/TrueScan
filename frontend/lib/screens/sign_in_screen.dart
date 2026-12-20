import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/auth_role_switcher.dart';
import 'main_shell_screen.dart';
import 'sign_up_screen.dart';

/// Supabase-backed Sign In screen that automatically loads the user's
/// authoritative role (Customer, Retailer, or Admin) from `public.profiles`.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.controller,
    this.initialRole,
    this.initialEmail,
  });

  final AppController controller;
  final UserRole? initialRole;
  final String? initialEmail;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  late final UserRole _role =
      widget.initialRole ?? widget.controller.selectedRole;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _identifierController.text = widget.initialEmail!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.clearAuthFeedback();
      }
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.controller.signIn(
      role: _role,
      identifier: _identifierController.text,
      password: _passwordController.text,
    );

    if (!mounted || !ok) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShellScreen(controller: widget.controller),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = roleAccentColor(_role);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final errorMessage = widget.controller.authError;
        final noticeMessage = widget.controller.authNotice;
        final needsConfirmation = widget.controller.needsEmailConfirmation;
        final isBusy = widget.controller.isAuthBusy;

        return AuthPageLayout(
          role: _role,
          title: 'Welcome back',
          subtitle:
              'Sign in with your Supabase account. Your Customer, Retailer, '
              'or Admin workspace loads automatically.',
          roleSelector: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoftBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Supabase Auth · Role synced from Postgres',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          form: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('sign_in_email'),
                  controller: _identifierController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: validateAuthEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('sign_in_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: validateAuthPassword,
                  onFieldSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('sign_in_forgot_password'),
                    onPressed: isBusy
                        ? null
                        : () => widget.controller.sendPasswordResetEmail(
                            _identifierController.text,
                          ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                if (noticeMessage != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    key: const Key('sign_in_notice_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.teal.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      noticeMessage,
                      style: const TextStyle(
                        color: AppColors.mintText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    key: const Key('sign_in_error_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.redSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.redTint),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          errorMessage,
                          style: const TextStyle(
                            color: AppColors.red,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (needsConfirmation) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            key: const Key('sign_in_resend_btn'),
                            onPressed: isBusy
                                ? null
                                : () => widget.controller
                                      .resendConfirmationEmail(
                                        _identifierController.text,
                                      ),
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: const Text('Resend confirmation email'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('sign_in_submit'),
                  onPressed: isBusy ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Sign In'),
                ),
              ],
            ),
          ),
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'New to TrueScan?',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              TextButton(
                key: const Key('sign_in_to_sign_up'),
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => SignUpScreen(
                        controller: widget.controller,
                        initialRole: _role == UserRole.admin
                            ? UserRole.customer
                            : _role,
                      ),
                    ),
                  );
                },
                child: const Text('Create Account'),
              ),
            ],
          ),
        );
      },
    );
  }
}
