import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/auth_role_switcher.dart';
import 'main_shell_screen.dart';
import 'sign_up_screen.dart';

/// Role-aware Sign In screen for Customer, Shop Owner / Retailer, and Admin.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.controller,
    this.initialRole,
  });

  final AppController controller;
  final UserRole? initialRole;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _adminCodeController = TextEditingController();

  late UserRole _role = widget.initialRole ?? widget.controller.selectedRole;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _adminCodeController.dispose();
    super.dispose();
  }

  void _fillDemoCredentials() {
    setState(() {
      switch (_role) {
        case UserRole.customer:
          _identifierController.text = 'amina.rahman@gmail.com';
          _passwordController.text = 'truescan123';
          _adminCodeController.clear();
        case UserRole.retailer:
          _identifierController.text = 'rahim.store@gmail.com';
          _passwordController.text = 'truescan123';
          _adminCodeController.clear();
        case UserRole.admin:
          _identifierController.text = 'tariq.admin@truescan.org';
          _passwordController.text = 'truescan123';
          _adminCodeController.text = 'ADMIN-2026';
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.controller.signIn(
      role: _role,
      identifier: _identifierController.text,
      password: _passwordController.text,
      adminAccessCode: _adminCodeController.text,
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
    final subtitle = switch (_role) {
      UserRole.customer =>
        'Sign in to scan FMCG packs and view your verification history.',
      UserRole.retailer =>
        'Sign in to manage digital stock, expiry alerts & store trust score.',
      UserRole.admin =>
        'Sign in to review counterfeit anomaly reports & distributor logs.',
    };

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final errorMessage = widget.controller.authError;
        final isBusy = widget.controller.isAuthBusy;

        return AuthPageLayout(
          role: _role,
          title: 'Welcome back',
          subtitle: subtitle,
          roleSelector: AuthRoleSwitcher(
            selectedRole: _role,
            onChanged: (role) => setState(() => _role = role),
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
                  decoration: InputDecoration(
                    labelText: _role == UserRole.retailer
                        ? 'Store email address'
                        : _role == UserRole.admin
                        ? 'Admin work email'
                        : 'Email address',
                    prefixIcon: const Icon(Icons.mail_outline_rounded),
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
                if (_role == UserRole.admin) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('sign_in_admin_code'),
                    controller: _adminCodeController,
                    decoration: const InputDecoration(
                      labelText: 'Admin access code',
                      hintText: 'e.g. ADMIN-2026',
                      prefixIcon: Icon(Icons.vpn_key_outlined),
                    ),
                    validator: (value) {
                      if (_role != UserRole.admin) return null;
                      if (value == null || value.trim().length < 4) {
                        return 'Enter admin access code (min 4 characters)';
                      }
                      return null;
                    },
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.redSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.redTint),
                    ),
                    child: Text(
                      errorMessage,
                      style: const TextStyle(
                        color: AppColors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('sign_in_autofill_demo'),
                    onPressed: _fillDemoCredentials,
                    icon: const Icon(Icons.bolt_rounded, size: 17),
                    label: Text('Fill Demo ${_role.shortLabel}'),
                  ),
                ),
                const SizedBox(height: 6),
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
                      : Text('Sign in as ${_role.shortLabel}'),
                ),
                if (widget.controller.supportsGitHubAuth) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('sign_in_github_btn'),
                    onPressed: isBusy
                        ? null
                        : () => widget.controller.signInWithGitHub(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.code_rounded, size: 19),
                    label: const Text('Continue with GitHub'),
                  ),
                ],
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
                        initialRole: _role,
                      ),
                    ),
                  );
                },
                child: const Text('Sign Up'),
              ),
            ],
          ),
        );
      },
    );
  }
}
