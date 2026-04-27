import "package:flutter/material.dart";

import "../state/app_state.dart";
import "../theme/app_colors.dart";

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  int? _openFaqIndex;
  String tr(String key) => AppState.instance?.t(key) ?? key;

  final List<_FaqItem> _faqs = const [
    _FaqItem(
      question: "How does hardware-less detection work?",
      questionHint: "Hindi: Hardware-rahit detection kaise kaam karta hai?",
      answer:
          "PRANA-G AI uses your smartphone camera and microphone to capture biometric data, "
          "analyze gait patterns, and process vocalizations. TinyML models run on-device, "
          "eliminating the need for collars or ear tags.",
    ),
    _FaqItem(
      question: "Is internet required for diagnostics?",
      questionHint: "Hindi: Nidan ke liye internet avashyak hai?",
      answer:
          "No. Enable Offline Mode in Settings to use TinyML Edge processing. "
          "All AI diagnostics run locally and data syncs when you reconnect.",
    ),
    _FaqItem(
      question: "How accurate is the Muzzle-ID recognition?",
      questionHint: "Hindi: Muzzle-ID pehchan kitni sahi hai?",
      answer:
          "Muzzle-ID accuracy is comparable to human fingerprints. Each cow's nose pattern "
          "is unique and remains stable throughout its lifetime.",
    ),
    _FaqItem(
      question: "What diseases can be detected 48 hours early?",
      questionHint: "Hindi: Kaun si bimariyan 48 ghante pehle detect hoti hain?",
      answer:
          "Mastitis, Ketosis, Lameness, Respiratory infections, and Heat stress. "
          "Acoustic AI detects subtle changes before visible symptoms.",
    ),
    _FaqItem(
      question: "Does PRANA-G support my language?",
      questionHint: "Hindi: Kya PRANA-G meri bhasha support karta hai?",
      answer:
          "Yes. Via Bhashini integration, we support 22+ Indian languages. "
          "All diagnostics can be heard via voice output.",
    ),
  ];

  final List<_SupportChannel> _supportChannels = const [
    _SupportChannel(
      label: "Call Us",
      value: "1800-123-PRANA",
      icon: Icons.call,
      color: Color(0xFFDCFCE7),
      iconColor: Color(0xFF16A34A),
    ),
    _SupportChannel(
      label: "WhatsApp",
      value: "+91 98765 00000",
      icon: Icons.chat_bubble_outline,
      color: Color(0xFFDBEAFE),
      iconColor: Color(0xFF2563EB),
    ),
    _SupportChannel(
      label: "Email",
      value: "support@prana-g.ai",
      icon: Icons.mail_outline,
      color: Color(0xFFF3E8FF),
      iconColor: Color(0xFF7C3AED),
    ),
  ];

  final List<_ResourceItem> _resources = const [
    _ResourceItem(
      title: "User Guide",
      description: "Complete step-by-step manual",
      icon: Icons.menu_book,
    ),
    _ResourceItem(
      title: "Video Tutorials",
      description: "Learn with visual demonstrations",
      icon: Icons.play_circle_outline,
    ),
    _ResourceItem(
      title: "Audio Instructions",
      description: "Voice-guided help for all features",
      icon: Icons.volume_up,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : AppColors.background;
    final appBarBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final appBarTitle = isDark ? Colors.white : AppColors.primary;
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
              tr("Help & Support"),
              style: TextStyle(
                color: appBarTitle,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            SizedBox(height: 2),
            Text(
              tr("We're here to help you"),
              style: TextStyle(
                color: appBarSubtitle,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.help_outline, color: appBarTitle),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildQuickContact(),
            const SizedBox(height: 16),
            _buildContactCard(),
            const SizedBox(height: 16),
            _buildFaqs(),
            const SizedBox(height: 16),
            _buildResources(),
            const SizedBox(height: 16),
            _buildFeedbackCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickContact() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Need Immediate Help?"),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr("Our support team is available 24/7"),
            style: TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
          ),
          const SizedBox(height: 16),
          Row(
            children: _supportChannels
                .map(
                  (channel) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Icon(channel.icon, color: AppColors.white, size: 22),
                              const SizedBox(height: 6),
                              Text(
                                tr(channel.label),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final titleColor = isDark ? Colors.white : AppColors.text;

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
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                tr("Contact Information"),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ),
          ),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF2A3446) : AppColors.borderLight,
          ),
          ..._supportChannels.map(
            (channel) => _ContactRow(channel: channel),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqs() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final answerBg = isDark ? const Color(0xFF233244) : const Color(0xFFF9FAFB);
    final questionColor = isDark ? Colors.white : AppColors.text;
    final hintColor = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;
    final answerColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr("Frequently Asked Questions"),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 10),
        ..._faqs.asMap().entries.map((entry) {
          final index = entry.key;
          final faq = entry.value;
          final isOpen = _openFaqIndex == index;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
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
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _openFaqIndex = isOpen ? null : index;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(faq.question),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: questionColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr(faq.questionHint),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: hintColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          duration: const Duration(milliseconds: 200),
                          turns: isOpen ? 0.5 : 0.0,
                          child: Icon(Icons.expand_more, color: hintColor),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isOpen)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    decoration: BoxDecoration(
                      color: answerBg,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                    ),
                    child: Text(
                      tr(faq.answer),
                      style: TextStyle(fontSize: 12, color: answerColor),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildResources() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final itemTitle = isDark ? Colors.white : AppColors.text;
    final itemDesc = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final chevronColor = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr("Learning Resources"),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 10),
        ..._resources.map(
          (resource) => Container(
            margin: const EdgeInsets.only(bottom: 10),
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
            child: InkWell(
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(resource.icon, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(resource.title),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: itemTitle,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr(resource.description),
                            style: TextStyle(
                              fontSize: 12,
                              color: itemDesc,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: chevronColor),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3C4), Color(0xFFFFE8A3)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Send Feedback"),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB45309),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr("Help us improve PRANA-G AI by sharing your experience and suggestions."),
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {},
            child: Text(
              tr("Submit Feedback"),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB45309),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem {
  const _FaqItem({
    required this.question,
    required this.questionHint,
    required this.answer,
  });

  final String question;
  final String questionHint;
  final String answer;
}

class _SupportChannel {
  const _SupportChannel({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color iconColor;
}

class _ResourceItem {
  const _ResourceItem({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.channel});

  final _SupportChannel channel;
  String tr(String key) => AppState.instance?.t(key) ?? key;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final valueColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final divider = isDark ? const Color(0xFF2A3446) : AppColors.borderLight;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: channel.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(channel.icon, color: channel.iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(channel.label),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      channel.value,
                      style: TextStyle(
                        fontSize: 12,
                        color: valueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: divider),
      ],
    );
  }
}
