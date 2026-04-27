import "package:flutter/material.dart";

import "../models/app_models.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "edit_profile_screen.dart";
import "help_support_screen.dart";
import "privacy_policy_screen.dart";
import "settings_screen.dart";

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.appState});

  final AppState appState;
  String tr(String key) => appState.t(key);
  String localize(String value) => appState.localizeDynamicText(value);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final user = appState.user;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final pageBg = isDark ? AppColors.backgroundDark : AppColors.background;

        return Scaffold(
          backgroundColor: pageBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
              child: Column(
                children: [
                  _buildHeader(context, user, isDark),
                  const SizedBox(height: 20),
                  _buildStats(user, isDark),
                  const SizedBox(height: 24),
                  _buildContactCard(user),
                  const SizedBox(height: 20),
                  _buildMoreOptions(context),
                  const SizedBox(height: 16),
                  _buildBrandCard(isDark),
                  const SizedBox(height: 16),
                  _buildLogoutButton(isDark),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, UserProfile user, bool isDark) {
    final textPrimary = isDark ? Colors.white : AppColors.text;
    final textSecondary = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final badgeBg = isDark ? const Color(0xFF1F3B27) : const Color(0xFFE8F5E9);
    final avatarBg = isDark ? const Color(0xFF223041) : const Color(0xFFE8F5E9);

    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: avatarBg,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 3),
          ),
          child: const Icon(Icons.person, size: 36, color: AppColors.textLight),
        ),
        const SizedBox(height: 12),
        Text(
          user.name,
          style: TextStyle(
            fontSize: 22,
            color: textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          localize(user.role),
          style: TextStyle(fontSize: 13, color: textSecondary),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            localize(user.membership),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _HeaderButton(
              icon: Icons.edit_outlined,
              text: tr("Edit Profile"),
              color: AppColors.primary,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EditProfileScreen(appState: appState),
                  ),
                );
              },
            ),
            const SizedBox(width: 10),
            _HeaderButton(
              icon: Icons.settings_outlined,
              text: tr("Settings"),
              color: AppColors.gold,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(appState: appState),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStats(UserProfile user, bool isDark) {
    final cattleBg = isDark ? const Color(0xFF1F3B27) : const Color(0xFFE8F5E9);
    final scansBg = isDark ? const Color(0xFF1D2A42) : const Color(0xFFE3F2FD);
    final alertsBg = isDark ? const Color(0xFF3A2522) : const Color(0xFFFFF3E0);

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            value: "${user.totalCattle}",
            label: tr("Cattle"),
            bg: cattleBg,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            value: "${user.totalScans}",
            label: tr("Health Scans"),
            bg: scansBg,
            color: const Color(0xFF1976D2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            value: "${user.totalAlerts}",
            label: tr("Alerts"),
            bg: alertsBg,
            color: AppColors.danger,
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard(UserProfile user) {
    return _Section(
      title: tr("Contact Information"),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: user.location.isEmpty ? tr("Not provided") : localize(user.location),
          ),
          const _DividerLine(),
          _InfoRow(icon: Icons.call_outlined, label: user.phone),
          const _DividerLine(),
          _InfoRow(
            icon: Icons.mail_outline,
            label: user.email.isEmpty ? tr("Not provided") : localize(user.email),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreOptions(BuildContext context) {
    return _Section(
      title: tr("More Options"),
      child: Column(
        children: [
          _MenuRow(
            icon: Icons.phone_android_outlined,
            iconColor: AppColors.primary,
            title: tr("Device Info"),
            subtitle: tr("TinyML status & diagnostics"),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(appState: appState),
                ),
              );
            },
          ),
          _DividerLine(),
          _MenuRow(
            icon: Icons.help_outline,
            iconColor: Color(0xFF2196F3),
            title: tr("Help & Support"),
            subtitle: tr("FAQs and contact support"),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HelpSupportScreen(),
                ),
              );
            },
          ),
          _DividerLine(),
          _MenuRow(
            icon: Icons.description_outlined,
            iconColor: AppColors.textSecondary,
            title: tr("Terms & Privacy"),
            subtitle: tr("Legal information"),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyPolicyScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBrandCard(bool isDark) {
    final cardBg = isDark ? const Color(0xFF1F3B27) : const Color(0xFFE8F5E9);
    final textSecondary = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Image(
                  image: AssetImage("assets/logo.png"),
                  height: 34,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                ),
              ),
              SizedBox(width: 8),
              Text(
                "Version 1.0.0",
                style: TextStyle(
                  fontSize: 12,
                  color: textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr("Hardware-less DeepTech livestock health"),
            style: TextStyle(
              fontSize: 12,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(bool isDark) {
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return InkWell(
      onTap: () {
        appState.logout();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.dangerLight),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout, size: 20, color: AppColors.danger),
            const SizedBox(width: 8),
            Text(
              tr("Logout"),
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.text,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.white),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadowColor = isDark ? const Color(0x22000000) : const Color(0x0D000000);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            color: titleColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 6,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: child,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.text;
    final iconColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: textColor),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final subtitleColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final chevronColor = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: titleColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: chevronColor),
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }

    return InkWell(
      onTap: onTap,
      child: content,
    );
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      height: 1,
      color: isDark ? const Color(0xFF2A3446) : AppColors.borderLight,
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.bg,
    required this.color,
  });

  final String value;
  final String label;
  final Color bg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: labelColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
