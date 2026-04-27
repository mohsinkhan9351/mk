import "package:flutter/material.dart";

import "../models/app_models.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";

class CattleScreen extends StatefulWidget {
  const CattleScreen({
    super.key,
    required this.appState,
    required this.onOpenHealthCheck,
    required this.onOpenAlerts,
  });

  final AppState appState;
  final VoidCallback onOpenHealthCheck;
  final VoidCallback onOpenAlerts;

  @override
  State<CattleScreen> createState() => _CattleScreenState();
}

class _CattleScreenState extends State<CattleScreen> {
  String _filter = "all";
  String _searchQuery = "";
  String tr(String key) => widget.appState.t(key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final pageBg = isDark ? AppColors.backgroundDark : AppColors.background;
        final query = _searchQuery.trim().toLowerCase();
        final filtered = widget.appState.cattle.where((c) {
          final matchesFilter = () {
            if (_filter == "all") return true;
            if (_filter == "healthy") return c.status == "healthy";
            if (_filter == "attention") {
              return c.status == "attention" || c.status == "critical";
            }
            return true;
          }();

          final matchesSearch = query.isEmpty ||
              c.name.toLowerCase().contains(query) ||
              c.breed.toLowerCase().contains(query) ||
              c.muzzleId.toLowerCase().contains(query) ||
              c.location.toLowerCase().contains(query);

          return matchesFilter && matchesSearch;
        }).toList();

        return Scaffold(
          backgroundColor: pageBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 14),
                  _buildFilterRow(),
                  const SizedBox(height: 10),
                  _buildSearch(),
                  const SizedBox(height: 20),
                  _buildQuickActions(),
                  const SizedBox(height: 20),
                  Text(
                    tr("Your Cattle"),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    _buildEmptyState()
                  else
                    ...filtered.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _CattleCard(
                          cattle: c,
                          onHealthTap: widget.onOpenHealthCheck,
                          onAlertsTap: widget.onOpenAlerts,
                          onRemove: () => _confirmRemove(c),
                          onEdit: () => _openCattleForm(existing: c),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.text;
    final subtitleColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr("My Cattle"),
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tr("Digital Twin Registry"),
              style: TextStyle(fontSize: 13, color: subtitleColor),
            ),
          ],
        ),
        InkWell(
          onTap: _openCattleForm,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: AppColors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterRow() {
    return Wrap(
      spacing: 8,
      children: [
        _FilterChip(
          label: tr("Total Cattle"),
          active: _filter == "all",
          onTap: () => setState(() => _filter = "all"),
        ),
        _FilterChip(
          label: tr("Healthy"),
          active: _filter == "healthy",
          onTap: () => setState(() => _filter = "healthy"),
        ),
        _FilterChip(
          label: tr("Attention"),
          active: _filter == "attention",
          onTap: () => setState(() => _filter = "attention"),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? Colors.white : AppColors.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr("Quick Actions"),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: headingColor,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: widget.onOpenHealthCheck,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.camera_alt, color: AppColors.white, size: 24),
                      const SizedBox(height: 6),
                      Text(
                        tr("Health Scan"),
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr("Start AI diagnostic camera"),
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: widget.onOpenAlerts,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [AppColors.gold, Color(0xFFA68B2B)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications,
                              color: AppColors.white, size: 24),
                          Positioned(
                            top: -4,
                            right: -8,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: AppColors.danger,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                "${widget.appState.unreadAlerts}",
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr("Early Alerts"),
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr("48-hour warning system"),
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearch() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? AppColors.surfaceDark : AppColors.white;
    final hint = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;
    final border = isDark ? const Color(0xFF2A3446) : AppColors.border;

    return TextField(
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: tr("Search cattle by name, breed, muzzle ID, location"),
        hintStyle: TextStyle(fontSize: 12, color: hint),
        prefixIcon: Icon(Icons.search, size: 18, color: hint),
        filled: true,
        fillColor: fill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? const Color(0xFF93A4BA) : AppColors.textLight;

    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.pets_outlined, size: 48, color: textColor),
          const SizedBox(height: 8),
          Text(
            tr("No cattle found"),
            style: TextStyle(
              fontSize: 14,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCattleForm({Cattle? existing}) async {
    final isEdit = existing != null;
    final nameController = TextEditingController(text: existing?.name ?? "");
    final breedController = TextEditingController(text: existing?.breed ?? "");
    final ageController =
        TextEditingController(text: existing != null ? "${existing.age}" : "");
    final locationController =
        TextEditingController(text: existing?.location ?? "");
    final healthController = TextEditingController(
      text: existing != null ? "${existing.healthScore}" : "80",
    );

    String status = existing?.status ?? "healthy";
    bool digitalTwin = existing?.digitalTwinActive ?? true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.surfaceDark
          : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? tr("Edit Cattle") : tr("Add Cattle"),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FormInput(
                      controller: nameController,
                      label: tr("Name"),
                      hint: "Lakshmi",
                    ),
                    const SizedBox(height: 10),
                    _FormInput(
                      controller: breedController,
                      label: tr("Breed"),
                      hint: "Gir",
                    ),
                    const SizedBox(height: 10),
                    _FormInput(
                      controller: ageController,
                      label: tr("Age (years)"),
                      hint: "4",
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    _FormInput(
                      controller: locationController,
                      label: tr("Location"),
                      hint: "Barn A-12",
                    ),
                    const SizedBox(height: 10),
                    _FormInput(
                      controller: healthController,
                      label: tr("Health Score (0-100)"),
                      hint: "80",
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tr("Status"),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        _StatusChip(
                          label: tr("Healthy"),
                          selected: status == "healthy",
                          onTap: () => setSheetState(() => status = "healthy"),
                        ),
                        _StatusChip(
                          label: tr("Attention"),
                          selected: status == "attention",
                          onTap: () =>
                              setSheetState(() => status = "attention"),
                        ),
                        _StatusChip(
                          label: tr("Critical"),
                          selected: status == "critical",
                          onTap: () => setSheetState(() => status = "critical"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tr("Digital Twin Active"),
                        style: const TextStyle(fontSize: 13, color: AppColors.text),
                      ),
                      value: digitalTwin,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) =>
                          setSheetState(() => digitalTwin = value),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameController.text.trim();
                          final breed = breedController.text.trim();
                          final location = locationController.text.trim();
                          final age = int.tryParse(ageController.text.trim()) ?? 0;
                          final score =
                              int.tryParse(healthController.text.trim()) ?? -1;

                          if (name.isEmpty || breed.isEmpty || location.isEmpty) {
                            _showToast(tr("Please fill all text fields."));
                            return;
                          }
                          if (age <= 0) {
                            _showToast(tr("Age should be a positive number."));
                            return;
                          }
                          if (score < 0 || score > 100) {
                            _showToast(tr("Health score must be between 0 and 100."));
                            return;
                          }

                          if (isEdit) {
                            final current = existing;
                            widget.appState.updateCattle(
                              current.copyWith(
                                name: name,
                                breed: breed,
                                age: age,
                                location: location,
                                healthScore: score,
                                status: status,
                                digitalTwinActive: digitalTwin,
                                alerts: status == "critical"
                                    ? 2
                                    : (status == "attention" ? 1 : 0),
                              ),
                            );
                          } else {
                            widget.appState.addCattle(
                              name: name,
                              breed: breed,
                              age: age,
                              location: location,
                              healthScore: score,
                              status: status,
                              digitalTwinActive: digitalTwin,
                            );
                          }

                          Navigator.of(context).pop();
                          _showToast(isEdit
                              ? tr("Cattle updated successfully.")
                              : tr("Cattle added successfully."));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(isEdit ? tr("Update") : tr("Add")),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    breedController.dispose();
    ageController.dispose();
    locationController.dispose();
    healthController.dispose();
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _confirmRemove(Cattle cattle) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(tr("Remove Cattle")),
          content: Text("${tr("Are you sure you want to remove")} ${cattle.name}?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tr("Cancel")),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                tr("Remove"),
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      widget.appState.removeCattle(cattle.id);
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? const Color(0xFF233244) : AppColors.white;
    final border = isDark ? const Color(0xFF2A3446) : AppColors.border;
    final textColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : chipBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primary : border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: active ? AppColors.white : textColor,
          ),
        ),
      ),
    );
  }
}

class _CattleCard extends StatelessWidget {
  const _CattleCard({
    required this.cattle,
    required this.onHealthTap,
    required this.onAlertsTap,
    required this.onRemove,
    required this.onEdit,
  });

  final Cattle cattle;
  final VoidCallback onHealthTap;
  final VoidCallback onAlertsTap;
  final VoidCallback onRemove;
  final VoidCallback onEdit;
  String tr(String key) => AppState.instance?.t(key) ?? key;
  String localize(String value) => AppState.instance?.localizeDynamicText(value) ?? value;

  Color get statusColor {
    if (cattle.status == "healthy") return AppColors.success;
    if (cattle.status == "attention") return AppColors.warning;
    return AppColors.danger;
  }

  String get statusLabel {
    if (cattle.status == "healthy") return tr("Excellent Health");
    if (cattle.status == "attention") return tr("Needs Attention");
    return tr("Critical");
  }

  Color get scoreColor {
    if (cattle.healthScore >= 80) return AppColors.success;
    if (cattle.healthScore >= 60) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadowColor = isDark ? const Color(0x22000000) : const Color(0x14000000);
    final titleColor = isDark ? Colors.white : AppColors.text;
    final subtitleColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final chipBg = isDark ? const Color(0xFF1F3B27) : const Color(0xFFE8F5E9);
    final divider = isDark ? const Color(0xFF2A3446) : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cattle.muzzleId,
                    style: TextStyle(
                      fontSize: 12,
                      color: subtitleColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  cattle.digitalTwinActive
                      ? tr("Digital Twin Active")
                      : tr("Twin Inactive"),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cattle.name,
                    style: TextStyle(
                      fontSize: 20,
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    "${cattle.breed} - ${cattle.age} ${tr("years")}",
                    style: TextStyle(
                      fontSize: 13,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Text(
                    "${cattle.healthScore}",
                    style: TextStyle(
                      fontSize: 32,
                      color: scoreColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    tr("Health Score"),
                    style: TextStyle(
                      fontSize: 10,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (cattle.alerts > 0)
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 12,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "${cattle.alerts} ${tr("Alerts")}",
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule, size: 14, color: AppColors.textLight),
              const SizedBox(width: 6),
              Text(
                "${tr("Last scan:")} ${localize(cattle.lastScan)}",
                style: TextStyle(
                  fontSize: 12,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 14, color: AppColors.textLight),
              const SizedBox(width: 6),
              Text(
                cattle.location,
                style: TextStyle(
                  fontSize: 12,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionButton(
                label: tr("Scan"),
                icon: Icons.camera_alt,
                bg: AppColors.primary,
                onTap: onHealthTap,
              ),
              const SizedBox(width: 8),
              _ActionButton(
                label: tr("Alerts"),
                icon: Icons.notifications,
                bg: AppColors.gold,
                onTap: onAlertsTap,
              ),
              const SizedBox(width: 8),
              _ActionButton(
                label: tr("Remove"),
                icon: Icons.delete,
                bg: AppColors.danger,
                onTap: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onEdit,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: divider),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      tr("Edit Cattle Details"),
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: subtitleColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormInput extends StatelessWidget {
  const _FormInput({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final border = isDark ? const Color(0xFF2A3446) : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: labelColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? const Color(0xFF233244) : AppColors.white;
    final border = isDark ? const Color(0xFF2A3446) : AppColors.border;
    final textColor = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : chipBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: selected ? AppColors.white : textColor,
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.bg,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: AppColors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
