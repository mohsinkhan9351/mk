import "package:flutter/material.dart";

import "../services/supabase/supabase_service.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "auth_ui.dart";

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _googleLoading = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool get _isBusy => _submitting || _googleLoading;
  String tr(String key) => widget.appState.t(key);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        return Scaffold(
          body: AuthGradientBackground(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 18, 24, 20 + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeroSection(),
                  const SizedBox(height: 18),
                  _buildSignUpCard(),
                  const SizedBox(height: 18),
                  _buildSupportRow(),
                  const SizedBox(height: 18),
                  Text(
                    tr("By continuing, you agree to our Terms & Privacy Policy"),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : AppColors.textLight,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AuthModeSwitcher(
          primaryLabel: tr("Sign in"),
          secondaryLabel: tr("Create account"),
          primaryActive: false,
          onPrimaryTap: _isBusy ? null : () => Navigator.of(context).pop(),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x1E000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tr("NEW ACCOUNT"),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Image(
                image: AssetImage("assets/logo.png"),
                height: 78,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 14),
              Text(
                tr("Create your account"),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                tr("Join PranagAi with secure cloud sync"),
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpCard() {
    final supabaseConfigured = SupabaseService.instance.isConfigured;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFF1ECE0)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.accentDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr("Create account"),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      tr("Set up your farmer profile and start syncing your data."),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!supabaseConfigured) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                tr(
                  "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define-from-file.",
                ),
                style: const TextStyle(color: AppColors.warning, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            enabled: supabaseConfigured && !_isBusy,
            decoration: buildAuthInputDecoration(
              hintText: tr("Full Name"),
              icon: Icons.person_outline,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: supabaseConfigured && !_isBusy,
            decoration: buildAuthInputDecoration(
              hintText: tr("Email"),
              icon: Icons.mail_outline,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: !supabaseConfigured || _isBusy
                  ? null
                  : _onGoogleSignUpPressed,
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.g_mobiledata_rounded, size: 24),
              ),
              label: Text(
                _googleLoading
                    ? tr("Opening Google...")
                    : tr("Sign up with Google"),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                foregroundColor: AppColors.white,
                backgroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              tr("Continue with Google to create your account instantly."),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: <Widget>[
                const Expanded(child: Divider(color: Color(0xFFE7E1CF))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    tr("or create with email"),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: Color(0xFFE7E1CF))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            enabled: supabaseConfigured && !_isBusy,
            decoration: buildAuthInputDecoration(
              hintText: tr("Password"),
              icon: Icons.lock_outline,
              suffixIcon: IconButton(
                onPressed: _isBusy
                    ? null
                    : () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            enabled: supabaseConfigured && !_isBusy,
            decoration: buildAuthInputDecoration(
              hintText: tr("Confirm Password"),
              icon: Icons.verified_user_outlined,
              suffixIcon: IconButton(
                onPressed: _isBusy
                    ? null
                    : () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: !supabaseConfigured || _isBusy
                  ? null
                  : _onCreateAccountPressed,
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              ),
              label: Text(
                _submitting ? tr("Creating account...") : tr("Create account"),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                foregroundColor: AppColors.white,
                backgroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6EE),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              tr("Email verification may be required depending on Supabase settings."),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: <Widget>[
                Text(
                  tr("Already have an account?"),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                  ),
                  child: Text(tr("Sign in")),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportRow() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: <Widget>[
        AuthInfoChip(
          icon: Icons.person_outline_rounded,
          tint: AppColors.primary,
          label: tr("Profile"),
        ),
        AuthInfoChip(
          icon: Icons.cloud_done_outlined,
          tint: AppColors.accent,
          label: tr("Supabase"),
        ),
        AuthInfoChip(
          icon: Icons.lock_outline_rounded,
          tint: Color(0xFF8E6E2E),
          label: tr("Encrypted"),
        ),
      ],
    );
  }

  Future<void> _onCreateAccountPressed() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showSnack(tr("Please fill all fields."));
      return;
    }
    if (password != confirmPassword) {
      _showSnack(tr("Passwords do not match."));
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      final activeSession = await widget.appState.signUpWithEmail(
        name: name,
        email: email,
        password: password,
      );
      if (!mounted) return;

      final message = activeSession
          ? tr("Account created successfully.")
          : tr("Account created. Please verify your email, then sign in.");
      Navigator.of(context).pop(message);
    } catch (e) {
      if (!mounted) return;
      _showSnack("${tr("Sign up failed:")} $e");
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Future<void> _onGoogleSignUpPressed() async {
    setState(() {
      _googleLoading = true;
    });
    try {
      await widget.appState.signInWithSupabaseGoogle();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      _showSnack("${tr("Google login failed:")} $e");
    } finally {
      if (mounted) {
        setState(() {
          _googleLoading = false;
        });
      }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
