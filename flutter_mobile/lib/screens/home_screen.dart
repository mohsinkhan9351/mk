import "package:flutter/material.dart";

import "../state/app_state.dart";
import "../theme/app_colors.dart";

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    required this.onOpenHealthCheck,
    required this.onOpenAlerts,
    required this.onOpenAssistant,
  });

  final AppState appState;
  final VoidCallback onOpenHealthCheck;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenAssistant;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark ? AppColors.backgroundDark : AppColors.background;
        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 8),
                  _buildHero(),
                  const SizedBox(height: 16),
                  _buildPrimaryActions(context),
                  const SizedBox(height: 24),
                  _buildQuickCards(context),
                  const SizedBox(height: 28),
                  _buildFeatures(context),
                  const SizedBox(height: 24),
                  _buildStatsRow(
                    context: context,
                    unreadAlerts: appState.unreadAlerts,
                    cattleCount: appState.cattle.length,
                    scansCount: appState.user.totalScans,
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.gold,
            onPressed: onOpenAssistant,
            child: const Icon(Icons.smart_toy_outlined, color: AppColors.white),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary;
    final chipBg = isDark ? const Color(0xFF253142) : AppColors.white;
    final selectedCode = appState.selectedLanguageCode;
    final selectedName = appState.selectedLanguageName;
    final languages = appState.supportedLanguages;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Flexible(
          child: Image(
            image: AssetImage("assets/logo.png"),
            height: 42,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
          ),
        ),
        PopupMenuButton<String>(
          onSelected: appState.setSelectedLanguage,
          initialValue: selectedCode,
          itemBuilder: (context) {
            return languages.entries
                .map(
                  (entry) => PopupMenuItem<String>(
                    value: entry.key,
                    child: Row(
                      children: [
                        Expanded(child: Text(entry.value)),
                        if (entry.key == selectedCode)
                          const Icon(Icons.check, size: 16, color: AppColors.primary),
                      ],
                    ),
                  ),
                )
                .toList();
          },
          child: Container(
            decoration: BoxDecoration(
              color: chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Text(
                  "${appState.t("label_language")} | $selectedName",
                  style: TextStyle(
                    fontSize: 12,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 14, color: textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 487 / 463,
        child: Image.asset(
          "assets/home.png",
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildPrimaryActions(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onOpenHealthCheck,
        icon: const Icon(Icons.mic, size: 20),
        label: Text(appState.t("home_check_cow_health")),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCards(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionCard(
            icon: const Icon(Icons.camera_alt, size: 28, color: AppColors.primary),
            label: appState.t("home_scan_cow"),
            bgColor: const Color(0xFFE8F5E9),
            onTap: onOpenHealthCheck,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionCard(
            icon: const Icon(Icons.graphic_eq, size: 28, color: Color(0xFFFF6B35)),
            label: appState.t("home_listen_sound"),
            bgColor: const Color(0xFFFFF3E0),
            onTap: onOpenHealthCheck,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionCard(
            icon: const Icon(
              Icons.chat_bubble_outline,
              size: 28,
              color: AppColors.accent,
            ),
            label: appState.t("home_hear_health_report"),
            bgColor: const Color(0xFFFFF8E1),
            onTap: onOpenAlerts,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatures(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF3F4F6) : AppColors.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          appState.t("home_features_title"),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 14),
        _FeatureRow(
          icon: Icons.analytics,
          iconColor: AppColors.primary,
          title: appState.t("home_feature_ai_title"),
          desc: appState.t("home_feature_ai_desc"),
        ),
        const SizedBox(height: 10),
        _FeatureRow(
          icon: Icons.fingerprint,
          iconColor: Color(0xFF9C27B0),
          title: "Muzzle-ID",
          desc: appState.t("home_feature_muzzle_desc"),
        ),
        const SizedBox(height: 10),
        _FeatureRow(
          icon: Icons.monitor_heart,
          iconColor: AppColors.danger,
          title: appState.t("home_feature_realtime_title"),
          desc: appState.t("home_feature_realtime_desc"),
        ),
        const SizedBox(height: 10),
        _FeatureRow(
          icon: Icons.shield,
          iconColor: Color(0xFF2196F3),
          title: appState.t("home_feature_warning_title"),
          desc: appState.t("home_feature_warning_desc"),
        ),
      ],
    );
  }

  Widget _buildStatsRow({
    required BuildContext context,
    required int unreadAlerts,
    required int cattleCount,
    required int scansCount,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadow = isDark ? const Color(0x33000000) : const Color(0x14000000);
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: shadow,
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(number: "$cattleCount", label: appState.t("label_cattle")),
          ),
          const _StatDivider(),
          Expanded(
            child: _StatItem(number: "$scansCount", label: appState.t("label_scans")),
          ),
          const _StatDivider(),
          Expanded(
            child: _StatItem(
              number: "$unreadAlerts",
              label: appState.t("label_alerts"),
              color: unreadAlerts > 0 ? AppColors.danger : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadow = isDark ? const Color(0x33000000) : const Color(0x14000000);
    final textColor = isDark ? const Color(0xFFF3F4F6) : AppColors.text;
    return SizedBox(
      height: 132,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: shadow,
                blurRadius: 8,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: icon,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.desc,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadow = isDark ? const Color(0x33000000) : const Color(0x12000000);
    final iconBg = isDark ? const Color(0xFF253142) : const Color(0xFFF5F5F0);
    final textColor = isDark ? const Color(0xFFF3F4F6) : AppColors.text;
    final subColor = isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary;
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: shadow,
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12,
                    color: subColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 1,
      height: 38,
      color: isDark ? const Color(0xFF334155) : AppColors.border,
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.number,
    required this.label,
    this.color = AppColors.primary,
  });

  final String number;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary;
    return Column(
      children: [
        Text(
          number,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}
