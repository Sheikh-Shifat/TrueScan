import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/auth_role_switcher.dart';
import 'main_shell_screen.dart';
import 'sign_in_screen.dart';

/// Role-aware Sign Up screen for Customer, Shop Owner / Retailer, and Admin.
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
  final _adminDeptController = TextEditingController();
  final _adminInviteController = TextEditingController();

  late UserRole _role = widget.initialRole ?? widget.controller.selectedRole;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _shopNameController.dispose();
    _locationController.dispose();
    _adminDeptController.dispose();
    _adminInviteController.dispose();
    super.dispose();
  }

  void _fillDemoRegistration() {
    setState(() {
      switch (_role) {
        case UserRole.customer:
          _nameController.text = 'Amina Rahman';
          _emailController.text = 'amina.rahman@gmail.com';
          _phoneController.text = '+880 1819-654321';
          _passwordController.text = 'truescan123';
        case UserRole.retailer:
          _nameController.text = 'Rahim Hossain';
          _emailController.text = 'rahim.store@gmail.com';
          _phoneController.text = '+880 1712-345678';
          _shopNameController.text = 'Rahim General Store';
          _locationController.text = 'Mirpur 10, Dhaka';
          _passwordController.text = 'truescan123';
        case UserRole.admin:
          _nameController.text = 'Tariq Mahmud';
          _emailController.text = 'tariq.admin@truescan.org';
          _phoneController.text = '+880 1911-009988';
          _adminDeptController.text = 'TS-MOD-204';
          _adminInviteController.text = 'ADMIN-2026';
          _passwordController.text = 'truescan123';
      }
    });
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
      adminDepartmentId: _adminDeptController.text,
      adminInviteCode: _adminInviteController.text,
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
        'Create a shopper account to verify products before buying.',
      UserRole.retailer =>
        'Register your shop for digital stock, expiry alerts & trust score.',
      UserRole.admin =>
        'Create a moderation account using an authorized invite code.',
    };

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final errorMessage = widget.controller.authError;
        final isBusy = widget.controller.isAuthBusy;

        return AuthPageLayout(
          role: _role,
          title: 'Create your account',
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
                if (_role == UserRole.admin) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('sign_up_admin_dept'),
                    controller: _adminDeptController,
                    decoration: const InputDecoration(
                      labelText: 'Department / Moderator ID',
                      hintText: 'e.g. TS-MOD-204',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      if (_role != UserRole.admin) return null;
                      return value == null || value.trim().isEmpty
                          ? 'Enter department or moderator ID'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('sign_up_admin_invite'),
                    controller: _adminInviteController,
                    decoration: const InputDecoration(
                      labelText: 'Admin invite code',
                      hintText: 'e.g. ADMIN-2026',
                      prefixIcon: Icon(Icons.vpn_key_outlined),
                    ),
                    validator: (value) {
                      if (_role != UserRole.admin) return null;
                      return value == null || value.trim().length < 4
                          ? 'Enter admin invite code (min 4 characters)'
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
                    key: const Key('sign_up_autofill_demo'),
                    onPressed: _fillDemoRegistration,
                    icon: const Icon(Icons.bolt_rounded, size: 17),
                    label: Text('Auto-fill ${_role.shortLabel}'),
                  ),
                ),
                const SizedBox(height: 6),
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
                      : Text('Create ${_role.shortLabel} account'),
                ),
                if (widget.controller.supportsGitHubAuth) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('sign_up_github_btn'),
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
                'Already have an account?',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              TextButton(
                key: const Key('sign_up_to_sign_in'),
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => SignInScreen(
                        controller: widget.controller,
                        initialRole: _role,
                      ),
                    ),
                  );
                },
                child: const Text('Sign in'),
              ),
            ],
          ),
        );
      },
    );
  }
}
