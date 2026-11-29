import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_text_field.dart';

/// -------------------------------------------------------
/// Login Screen — Figma redesign with segmented Register/Login
/// All existing signIn / signUp logic is preserved.
/// -------------------------------------------------------

class LoginScreen extends StatefulWidget {
  final String? initialRole; // passed from role selection
  const LoginScreen({super.key, this.initialRole});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  // Tabs: 0 = Register, 1 = Login
  int _tab = 1;

  // ── Shared keys / controllers ──
  final _loginKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();

  // Login fields
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  // Register fields
  final _nameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _selectedRole = 'senior';

  @override
  void initState() {
    super.initState();
    if (widget.initialRole != null) {
      _selectedRole = widget.initialRole!;
    }
    // If we came from role-selection, start on Register tab
    if (widget.initialRole != null) _tab = 0;
  }

  @override
  void dispose() {
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _nameCtrl.dispose();
    _regEmailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── LOGIN ──
  Future<void> _handleLogin() async {
    if (!_loginKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signIn(
      email: _loginEmailCtrl.text.trim(),
      password: _loginPasswordCtrl.text,
    );
    if (!mounted) return;
    if (success && auth.user != null) {
      if (auth.user!.role == UserRole.senior) {
        context.go(AppRoutes.seniorDashboard);
      } else {
        context.go(AppRoutes.volunteerDashboard);
      }
    } else if (auth.error != null) {
      _showError(auth.error!);
    }
  }

  // ── REGISTER ──
  Future<void> _handleRegister() async {
    if (!_registerKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signUp(
      email: _regEmailCtrl.text.trim(),
      password: _passwordCtrl.text,
      fullName: _nameCtrl.text.trim(),
      role: _selectedRole,
      phone: _phoneCtrl.text.trim(),
      address: _selectedRole == 'senior' ? _addressCtrl.text.trim() : null,
    );
    if (!mounted) return;
    if (success) {
      _showSuccess('Account created! Please log in.');
      setState(() => _tab = 1);
    } else if (auth.error != null) {
      _showError(auth.error!);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      backgroundColor: AppTheme.coral,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      backgroundColor: AppTheme.teal,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isSenior = _selectedRole == 'senior';

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.welcome);
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: AppTheme.ink, size: 20),
                    ),
                  ),
                  const Spacer(),
                  // Role icon
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSenior ? AppTheme.mint : AppTheme.lavenderSoft,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSenior
                              ? Icons.elderly_rounded
                              : Icons.volunteer_activism_rounded,
                          size: 15,
                          color: isSenior
                              ? AppTheme.teal
                              : AppTheme.lavenderInk,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isSenior ? 'Senior Citizen' : 'Volunteer',
                          style: AppTheme.body(
                            size: 12,
                            weight: FontWeight.w700,
                            color: isSenior
                                ? AppTheme.teal
                                : AppTheme.lavenderInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 28),

                    Text(
                      _tab == 0 ? 'Create account' : 'Welcome back',
                      style: AppTheme.display(
                          size: 26, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tab == 0
                          ? 'Join SmartHelp and connect with your community.'
                          : 'Sign in to continue helping or getting help.',
                      style: AppTheme.body(
                          size: 14, color: AppTheme.muted, height: 1.4),
                    ),

                    const SizedBox(height: 24),

                    // ── Segmented switcher ──
                    Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.segmentedBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          _Segment(
                            label: 'Register',
                            active: _tab == 0,
                            onTap: () => setState(() => _tab = 0),
                          ),
                          _Segment(
                            label: 'Log In',
                            active: _tab == 1,
                            onTap: () => setState(() => _tab = 1),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Tab content ──
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _tab == 0
                          ? _RegisterForm(
                              key: const ValueKey('reg'),
                              formKey: _registerKey,
                              nameCtrl: _nameCtrl,
                              emailCtrl: _regEmailCtrl,
                              phoneCtrl: _phoneCtrl,
                              addressCtrl: _addressCtrl,
                              passwordCtrl: _passwordCtrl,
                              confirmCtrl: _confirmCtrl,
                              selectedRole: _selectedRole,
                              onRoleChanged: (r) =>
                                  setState(() => _selectedRole = r),
                              isLoading: auth.isLoading,
                              onSubmit: _handleRegister,
                            )
                          : _LoginForm(
                              key: const ValueKey('log'),
                              formKey: _loginKey,
                              emailCtrl: _loginEmailCtrl,
                              passwordCtrl: _loginPasswordCtrl,
                              isLoading: auth.isLoading,
                              onSubmit: _handleLogin,
                            ),
                    ),

                    const SizedBox(height: 20),

                    // Terms
                    Center(
                      child: Text(
                        'By continuing you agree to our Terms of Service\nand Privacy Policy.',
                        textAlign: TextAlign.center,
                        style: AppTheme.body(size: 11, color: AppTheme.muted),
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Segmented tab button ──
class _Segment extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Segment(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active ? AppTheme.cardShadow : [],
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.body(
                size: 14,
                weight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppTheme.ink : AppTheme.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── LOGIN form ──
class _LoginForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _LoginForm({
    super.key,
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          CustomTextField(
            controller: emailCtrl,
            label: 'Email Address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined,
                size: 18, color: AppTheme.muted),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter your email';
              if (!v.contains('@')) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 18),
          CustomTextField(
            controller: passwordCtrl,
            label: 'Password',
            hint: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline,
                size: 18, color: AppTheme.muted),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter your password';
              if (v.length < 6) return 'Min 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Forgot password?',
              style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: AppTheme.teal),
            ),
          ),
          const SizedBox(height: 28),
          _PrimaryButton(
            label: 'Log in securely',
            isLoading: isLoading,
            onTap: onSubmit,
          ),
        ],
      ),
    );
  }
}

// ── REGISTER form ──
class _RegisterForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmCtrl;
  final String selectedRole;
  final ValueChanged<String> onRoleChanged;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _RegisterForm({
    super.key,
    required this.formKey,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.phoneCtrl,
    required this.addressCtrl,
    required this.passwordCtrl,
    required this.confirmCtrl,
    required this.selectedRole,
    required this.onRoleChanged,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isSenior = selectedRole == 'senior';
    return Form(
      key: formKey,
      child: Column(
        children: [
          CustomTextField(
            controller: nameCtrl,
            label: 'Full Name',
            hint: 'Jane Smith',
            textCapitalization: TextCapitalization.words,
            prefixIcon: const Icon(Icons.person_outline,
                size: 18, color: AppTheme.muted),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: emailCtrl,
            label: 'Email Address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined,
                size: 18, color: AppTheme.muted),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter your email';
              if (!v.contains('@')) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: phoneCtrl,
            label: 'Phone Number',
            hint: '+1 234 567 8900',
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined,
                size: 18, color: AppTheme.muted),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Enter your phone';
              if (v.trim().length < 7) return 'Enter a valid phone number';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Role chooser
          _InlineRoleChooser(
            selectedRole: selectedRole,
            onChanged: onRoleChanged,
          ),

          if (isSenior) ...[
            const SizedBox(height: 16),
            CustomTextField(
              controller: addressCtrl,
              label: 'Home Address',
              hint: '123 Main Street, City',
              prefixIcon: const Icon(Icons.home_outlined,
                  size: 18, color: AppTheme.muted),
              validator: (v) => (isSenior &&
                      (v == null || v.trim().isEmpty))
                  ? 'Enter your home address'
                  : null,
            ),
          ],
          const SizedBox(height: 16),
          CustomTextField(
            controller: passwordCtrl,
            label: 'Password',
            hint: 'Min 6 characters',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline,
                size: 18, color: AppTheme.muted),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter a password';
              if (v.length < 6) return 'Min 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: confirmCtrl,
            label: 'Confirm Password',
            hint: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline,
                size: 18, color: AppTheme.muted),
            validator: (v) =>
                v != passwordCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 28),
          _PrimaryButton(
            label: 'Create my account',
            isLoading: isLoading,
            onTap: onSubmit,
          ),
        ],
      ),
    );
  }
}

class _InlineRoleChooser extends StatelessWidget {
  final String selectedRole;
  final ValueChanged<String> onChanged;
  const _InlineRoleChooser(
      {required this.selectedRole, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('I am joining as:',
            style: AppTheme.body(
                size: 13,
                weight: FontWeight.w600,
                color: AppTheme.fieldLabel)),
        const SizedBox(height: 8),
        Row(
          children: [
            _RoleChip(
              label: 'Senior Citizen',
              icon: Icons.elderly_rounded,
              active: selectedRole == 'senior',
              activeColor: AppTheme.teal,
              activeBg: AppTheme.mint,
              onTap: () => onChanged('senior'),
            ),
            const SizedBox(width: 10),
            _RoleChip(
              label: 'Volunteer',
              icon: Icons.volunteer_activism_rounded,
              active: selectedRole == 'volunteer',
              activeColor: AppTheme.lavenderInk,
              activeBg: AppTheme.lavenderSoft,
              onTap: () => onChanged('volunteer'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;
  const _RoleChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: active ? activeBg : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? activeColor : AppTheme.line,
              width: active ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: active ? activeColor : AppTheme.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTheme.body(
                  size: 13,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? activeColor : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onTap;
  const _PrimaryButton(
      {required this.label, required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: isLoading ? AppTheme.teal.withValues(alpha: 0.6) : AppTheme.teal,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.tealButtonShadow,
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white)),
                )
              : Text(
                  label,
                  style: AppTheme.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: Colors.white),
                ),
        ),
      ),
    );
  }
}
