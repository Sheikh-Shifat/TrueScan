import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/auth_role_switcher.dart';
import 'main_shell_screen.dart';
import 'sign_in_screen.dart';

/// Supabase-backed Sign Up screen for Customer and Shop Owner / Retailer.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.controller,
    this.initialRole,
  });

  final AppController controller;
  final UserRole? initialRole;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _locationController = TextEditingController();

  late UserRole _role;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final requested = widget.initialRole ?? widget.controller.selectedRole;
    _role = requested == UserRole.admin ? UserRole.customer : requested;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.clearAuthFeedback();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _shopNameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.controller.signUp(
      role: _role,
      fullName: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
      shopName: _shopNameController.text,
      location: _locationController.text,
    );

    if (!mounted || !ok) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShellScreen(controller: widget.controller),
      ),
      (route) => false,
    );
  }

  void _openSignIn({String? prefillEmail}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SignInScreen(
          controller: widget.controller,
          initialRole: _role,
          initialEmail: prefillEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = roleAccentColor(_role);
    final subtitle = switch (_role) {
      UserRole.customer =>
        'Create a Customer account for QR Code Scan & Text Code verification.',
      UserRole.retailer =>
        'Register your shop for live Supabase stock, expiry alerts & trust score.',
      UserRole.admin =>
        'Admin accounts are assigned directly in Supabase Postgres.',
    };

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final errorMessage = widget.controller.authError;
        final noticeMessage = widget.controller.authNotice;
        final isBusy = widget.controller.isAuthBusy;

        return AuthPageLayout(
          role: _role,
          title: 'Create your account',
          subtitle: subtitle,
          roleSelector: AuthRoleSwitcher(
            selectedRole: _role,
            roles: const [UserRole.customer, UserRole.retailer],
            onChanged: (role) => setState(() => _role = role),
          ),
          form: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('sign_up_name'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('sign_up_email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: validateAuthEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('sign_up_phone'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '+880 17XX-XXXXXX',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (value) =>
                      value == null || value.trim().length < 6
                      ? 'Enter your phone number'
                      : null,
                ),
                if (_role == UserRole.retailer) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('sign_up_shop_name'),
                    controller: _shopNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Shop / Store name',
                      hintText: 'e.g. Rahim General Store',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: (value) {
                      if (_role != UserRole.retailer) return null;
                      return value == null || value.trim().isEmpty
                          ? 'Enter your shop name'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('sign_up_location'),
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Shop area / address',
                      hintText: 'e.g. Mirpur 10, Dhaka',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (value) {
                      if (_role != UserRole.retailer) return null;
                      return value == null || value.trim().isEmpty
                          ? 'Enter your shop location'
                          : null;
                    },
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('sign_up_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    helperText: 'Use at least 8 characters',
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
                if (noticeMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    key: const Key('sign_up_notice_banner'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.teal.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.mark_email_read_outlined,
                              color: AppColors.mintText,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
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
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              key: const Key('sign_up_go_sign_in_btn'),
                              onPressed: () => _openSignIn(
                                prefillEmail: _emailController.text.trim(),
                              ),
                              icon: const Icon(Icons.login_rounded, size: 17),
                              label: const Text('Go to Sign In'),
                            ),
                            TextButton.icon(
                              key: const Key('sign_up_resend_btn'),
                              onPressed: isBusy
                                  ? null
                                  : () => widget.controller
                                        .resendConfirmationEmail(
                                          _emailController.text.trim(),
                                        ),
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('Resend confirmation email'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('sign_up_error_banner'),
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
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('sign_up_submit'),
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
                      : Text('Create ${_role.shortLabel} Account'),
                ),
              ],
            ),
          ),
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Already have an account?',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              TextButton(
                key: const Key('sign_up_to_sign_in'),
                onPressed: () => _openSignIn(),
                child: const Text('Sign in'),
              ),
            ],
          ),
        );
      },
    );
  }
}
