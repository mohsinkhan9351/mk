import "package:flutter/material.dart";

import "../services/supabase/supabase_service.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "auth_ui.dart";
import "forgot_password_screen.dart";
import "sign_up_screen.dart";

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _googleLoading = false;
  bool _emailLoading = false;
  bool _obscurePassword = true;

  bool get _isBusy => _googleLoading || _emailLoading;
  String tr(String key) => widget.appState.t(key);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
                  _buildSupabaseCard(),
                  const SizedBox(height: 18),
                  _buildFeatureRow(),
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
          primaryActive: true,
          onSecondaryTap: _isBusy ? null : _openSignUpPressed,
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
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tr("PRANA-G AUTH"),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Image(
                image: AssetImage("assets/logo.png"),
                height: 82,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 14),
              Text(
                tr("Welcome to PranagAi"),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                tr("Secure login with Supabase"),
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

  Widget _buildSupabaseCard() {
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
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr("Secure Login"),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr("Continue with Google or your email credentials."),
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
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  !supabaseConfigured || _isBusy ? null : _onGoogleLoginPressed,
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
                    : tr("Continue with Google"),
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: <Widget>[
                const Expanded(child: Divider(color: Color(0xFFE7E1CF))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    tr("or"),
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
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: supabaseConfigured && !_isBusy,
            decoration: buildAuthInputDecoration(
              hintText: tr("Email"),
              icon: Icons.mail_outline,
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
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isBusy ? null : _openForgotPasswordPressed,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
              ),
              child: Text(tr("Forgot Password?")),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed:
                  !supabaseConfigured || _isBusy ? null : _onEmailLoginPressed,
              icon: const Icon(Icons.login_rounded),
              label: Text(
                _emailLoading ? tr("Signing in...") : tr("Sign in with Email"),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                side: const BorderSide(color: Color(0xFFE1D7BE)),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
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
                  tr("Don't have an account?"),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: _isBusy ? null : _openSignUpPressed,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                  ),
                  child: Text(tr("Create one")),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onGoogleLoginPressed() async {
    setState(() {
      _googleLoading = true;
    });
    try {
      await widget.appState.signInWithSupabaseGoogle();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${tr("Google login failed:")} $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _googleLoading = false;
        });
      }
    }
  }

  Future<void> _onEmailLoginPressed() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr("Email and password are required."))),
      );
      return;
    }

    setState(() {
      _emailLoading = true;
    });
    try {
      await widget.appState.signInWithEmail(
        email: email,
        password: password,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${tr("Email login failed:")} $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _emailLoading = false;
        });
      }
    }
  }

  Future<void> _openSignUpPressed() async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => SignUpScreen(appState: widget.appState),
      ),
    );
    if (!mounted || message == null || message.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openForgotPasswordPressed() async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ForgotPasswordScreen(
          appState: widget.appState,
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
    if (!mounted || message == null || message.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildFeatureRow() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: <Widget>[
        AuthInfoChip(
          icon: Icons.shield_outlined,
          tint: AppColors.primary,
          label: tr("Secure Login"),
        ),
        AuthInfoChip(
          icon: Icons.cloud_done_outlined,
          tint: AppColors.accent,
          label: tr("Supabase"),
        ),
        AuthInfoChip(
          icon: Icons.phone_android,
          tint: const Color(0xFF8E6E2E),
          label: tr("No Hardware"),
        ),
      ],
    );
  }
}
