import "dart:io";

import "package:device_info_plus/device_info_plus.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "help_support_screen.dart";
import "privacy_policy_screen.dart";

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _prefOfflineMode = "settings_offline_mode";
  static const String _prefVoiceOutput = "settings_voice_output";
  static const String _prefNotifications = "settings_notifications";

  final List<_LanguageOption> _languages = const [
    _LanguageOption(code: "english", name: "English", dialect: "Latin"),
    _LanguageOption(code: "hindi", name: "Hindi", dialect: "Devanagari"),
  ];

  SharedPreferences? _prefs;
  bool _darkMode = false;
  bool _offlineMode = false;
  bool _voiceOutput = true;
  bool _notifications = true;
  String _selectedLanguage = "english";
  String _deviceModel = "Detecting...";
  String _osVersion = "Detecting...";
  String _processorInfo = "Detecting...";
  bool _loading = true;
  String tr(String key) => widget.appState.t(key);

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _loadDeviceInfo();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _darkMode = widget.appState.isDarkMode;
      _offlineMode = prefs.getBool(_prefOfflineMode) ?? false;
      _voiceOutput = prefs.getBool(_prefVoiceOutput) ?? true;
      _notifications = prefs.getBool(_prefNotifications) ?? true;
      _selectedLanguage = widget.appState.selectedLanguageCode;
      _loading = false;
    });
  }

  Future<void> _loadDeviceInfo() async {
    String model = "Unknown";
    String os = Platform.operatingSystem;
    String processor = "${Platform.numberOfProcessors} cores";

    try {
      final plugin = DeviceInfoPlugin();
      if (kIsWeb) {
        final webInfo = await plugin.webBrowserInfo;
        model = webInfo.browserName.name;
        os = webInfo.userAgent ?? "Web";
      } else if (Platform.isAndroid) {
        final androidInfo = await plugin.androidInfo;
        model = "${androidInfo.brand} ${androidInfo.model}";
        os = "Android ${androidInfo.version.release}";
        if (androidInfo.supportedAbis.isNotEmpty) {
          processor = "${androidInfo.supportedAbis.first} | ${Platform.numberOfProcessors} cores";
        }
      } else if (Platform.isIOS) {
        final iosInfo = await plugin.iosInfo;
        model = iosInfo.utsname.machine;
        os = "${iosInfo.systemName} ${iosInfo.systemVersion}";
      } else if (Platform.isWindows) {
        final windowsInfo = await plugin.windowsInfo;
        model = windowsInfo.computerName;
        os = "Windows ${windowsInfo.displayVersion}";
      } else if (Platform.isLinux) {
        final linuxInfo = await plugin.linuxInfo;
        model = linuxInfo.prettyName;
        os = "Linux ${linuxInfo.version}";
      } else if (Platform.isMacOS) {
        final macInfo = await plugin.macOsInfo;
        model = macInfo.model;
        os = "macOS ${macInfo.osRelease}";
      }
    } catch (_) {
      // Keep fallback values if plugin cannot resolve device details.
    }

    if (!mounted) return;
    setState(() {
      _deviceModel = model;
      _osVersion = os;
      _processorInfo = processor;
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _setLanguage(String code) {
    setState(() {
      _selectedLanguage = code;
    });
    widget.appState.setSelectedLanguage(code);
    _showSnack(
      "${tr("Language changed to")} ${widget.appState.localizedLanguageName(code)}",
    );
  }

  void _toggleDarkMode(bool value) {
    setState(() => _darkMode = value);
    widget.appState.setDarkMode(value);
    _showSnack(value ? tr("Dark mode enabled") : tr("Light mode enabled"));
  }

  void _toggleOfflineMode(bool value) {
    setState(() => _offlineMode = value);
    _prefs?.setBool(_prefOfflineMode, value);
    _showSnack(value ? tr("Offline mode enabled") : tr("Online mode enabled"));
  }

  void _toggleVoiceOutput(bool value) {
    setState(() => _voiceOutput = value);
    _prefs?.setBool(_prefVoiceOutput, value);
  }

  void _toggleNotifications(bool value) {
    setState(() => _notifications = value);
    _prefs?.setBool(_prefNotifications, value);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final pixelRatio = MediaQuery.of(context).devicePixelRatio;
    final widthPixels = (screenSize.width * pixelRatio).round();
    final heightPixels = (screenSize.height * pixelRatio).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : AppColors.background;
    final appBarBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final appBarText = isDark ? Colors.white : AppColors.primary;
    final appBarSubtitle = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final appBarIcon = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: appBarBg,
        elevation: 1,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: appBarIcon),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr("Settings"),
              style: TextStyle(
                color: appBarText,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tr("Customize your experience"),
              style: TextStyle(
                color: appBarSubtitle,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SectionCard(
                    title: tr("Language Selection"),
                    subtitle: tr("Powered by Bhashini - 22+ dialects"),
                    icon: Icons.language,
                    iconColor: Colors.blue,
                    child: Column(
                      children: _languages
                          .map(
                            (lang) => _LanguageButton(
                              language: lang,
                              selected: _selectedLanguage == lang.code,
                              languageLabel:
                                  widget.appState.localizedLanguageName(lang.code),
                              dialectLabel: tr(lang.dialect),
                              onTap: () => _setLanguage(lang.code),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: tr("Edge-Offline Sync"),
                    subtitle: tr("TinyML on-device processing"),
                    icon: _offlineMode ? Icons.wifi_off : Icons.wifi,
                    iconColor: Colors.purple,
                    trailing: Switch(
                      value: _offlineMode,
                      onChanged: _toggleOfflineMode,
                      activeThumbColor: AppColors.primary,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2E2941) : const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _offlineMode
                            ? tr("All diagnostics run on your device. Data syncs when online.")
                            : tr("Using cloud-enhanced AI processing. Internet required."),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: tr("Voice Output"),
                    subtitle: tr("Read diagnostics aloud"),
                    icon: Icons.volume_up,
                    iconColor: Colors.green,
                    trailing: Switch(
                      value: _voiceOutput,
                      onChanged: _toggleVoiceOutput,
                      activeThumbColor: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: tr("Early Warning Alerts"),
                    subtitle: tr("48-hour disease detection"),
                    icon: Icons.notifications,
                    iconColor: Colors.orange,
                    trailing: Switch(
                      value: _notifications,
                      onChanged: _toggleNotifications,
                      activeThumbColor: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: tr("Dark Mode"),
                    subtitle:
                        _darkMode ? tr("Dark theme enabled") : tr("Light theme enabled"),
                    icon: Icons.dark_mode,
                    iconColor: Colors.grey,
                    trailing: Switch(
                      value: _darkMode,
                      onChanged: _toggleDarkMode,
                      activeThumbColor: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _GradientCard(
                    title: tr("Your Smartphone as a Lab"),
                    rows: [
                      _InfoRowData(tr("Device Model"), _deviceModel),
                      _InfoRowData(tr("OS Version"), _osVersion),
                      _InfoRowData(tr("Processor"), _processorInfo),
                      _InfoRowData(
                        tr("Screen Resolution"),
                        "${widthPixels}x$heightPixels px",
                      ),
                    ],
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8F5E9), Color(0xFFD9F0DE)],
                    ),
                    borderColor: const Color(0xFFC8E6C9),
                    icon: Icons.phone_android,
                    iconColor: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                  _GradientCard(
                    title: tr("Designed for Everyone"),
                    description:
                        tr(
                          "PRANA-G AI is built for zero-literacy users. Every diagnostic can be heard in your preferred language via Bhashini integration.",
                        ),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE3F2FD), Color(0xFFD6E9FB)],
                    ),
                    borderColor: const Color(0xFFBBDEFB),
                    titleColor: Colors.blue,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? const Color(0x22000000) : const Color(0x12000000),
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _SettingsLink(
                          title: tr("Privacy Policy"),
                          subtitle: tr("Data protection & security"),
                          icon: Icons.shield_outlined,
                          iconColor: Colors.blue,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PrivacyPolicyScreen(),
                              ),
                            );
                          },
                        ),
                        Divider(
                          height: 1,
                          color: isDark ? const Color(0xFF2A3446) : AppColors.border,
                        ),
                        _SettingsLink(
                          title: tr("Help & Support"),
                          subtitle: tr("FAQs & customer care"),
                          icon: Icons.help_outline,
                          iconColor: Colors.green,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const HelpSupportScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _LanguageOption {
  const _LanguageOption({
    required this.code,
    required this.name,
    required this.dialect,
  });

  final String code;
  final String name;
  final String dialect;
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.language,
    required this.selected,
    required this.languageLabel,
    required this.dialectLabel,
    required this.onTap,
  });

  final _LanguageOption language;
  final bool selected;
  final String languageLabel;
  final String dialectLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idleBg = isDark ? const Color(0xFF233244) : const Color(0xFFF3F4F6);
    final idleText = isDark ? const Color(0xFFD8E1EE) : AppColors.text;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : idleBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "$languageLabel ($dialectLabel)",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.white : idleText,
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.white, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    this.trailing,
    this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final subtitleColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x22000000) : const Color(0x12000000),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                if (trailing != null) trailing!,
              ],
            ),
          ),
          if (child != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: child!,
            ),
        ],
      ),
    );
  }
}

class _GradientCard extends StatelessWidget {
  const _GradientCard({
    required this.title,
    this.description,
    required this.gradient,
    required this.borderColor,
    this.rows,
    this.icon,
    this.iconColor,
    this.titleColor,
  });

  final String title;
  final String? description;
  final LinearGradient gradient;
  final Color borderColor;
  final List<_InfoRowData>? rows;
  final IconData? icon;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? const Color(0xFF2F3A4F) : borderColor;
    final headingColor = titleColor ?? (isDark ? Colors.white : AppColors.primary);
    final bodyColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final valueColor = isDark ? Colors.white : AppColors.text;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null)
                Icon(icon, color: iconColor ?? AppColors.primary, size: 22),
              if (icon != null) const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: headingColor,
                ),
              ),
            ],
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              style: TextStyle(fontSize: 12, color: bodyColor),
            ),
          ],
          if (rows != null) ...[
            const SizedBox(height: 12),
            ...rows!.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      row.label,
                      style: TextStyle(fontSize: 12, color: bodyColor),
                    ),
                    Text(
                      row.value,
                      style: TextStyle(
                        fontSize: 12,
                        color: valueColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRowData {
  const _InfoRowData(this.label, this.value);

  final String label;
  final String value;
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final subtitleColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final chevronColor = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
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
            Icon(Icons.chevron_right, color: chevronColor),
          ],
        ),
      ),
    );
  }
}
