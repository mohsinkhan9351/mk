import "dart:async";

import "package:flutter/foundation.dart";

import "../localization/app_strings.dart";

import "../models/app_models.dart";
import "../services/data/app_repository.dart";

class AppState extends ChangeNotifier {
  AppState() {
    _instance = this;
    _initialize();
  }
  static AppState? _instance;
  static AppState? get instance => _instance;

  final AppRepository _repo = AppRepository.instance;
  bool _isReady = false;
  bool _isLoggedIn = false;
  bool _isDarkMode = false;
  bool _isPasswordRecovery = false;
  List<Cattle> _cattle = const <Cattle>[];
  List<FarmAlert> _alerts = const <FarmAlert>[];
  UserProfile _user = _defaultUserProfile();
  String _selectedLanguageCode = "english";
  StreamSubscription<bool>? _passwordRecoverySub;

  bool get isReady => _isReady;
  bool get isLoggedIn => _isLoggedIn;
  bool get isDarkMode => _isDarkMode;
  bool get isPasswordRecovery => _isPasswordRecovery;
  List<Cattle> get cattle => List<Cattle>.unmodifiable(_cattle);
  List<FarmAlert> get alerts => List<FarmAlert>.unmodifiable(_alerts);
  UserProfile get user => _user;
  String get selectedLanguageCode => _selectedLanguageCode;
  String get selectedLanguageName =>
      localizedLanguageName(_selectedLanguageCode);
  Map<String, String> get supportedLanguages =>
      Map<String, String>.unmodifiable(
        <String, String>{
          for (final code in kEnglishLanguageNames.keys)
            code: localizedLanguageName(code),
        },
      );
  int get unreadAlerts => _alerts.where((a) => !a.read).length;
  Map<String, String> get cattleNameByMuzzleId => {
        for (final c in _cattle) c.muzzleId: c.name,
      };

  Future<void> _initialize() async {
    try {
      await _repo.initialize();
      _passwordRecoverySub ??= _repo.passwordRecoveryChanges.listen(
        (isActive) {
          _isPasswordRecovery = isActive;
          _isLoggedIn = _repo.isLoggedIn;
          _applyAuthSessionToUser();
          notifyListeners();
        },
      );
      _isLoggedIn = _repo.isLoggedIn;
      _isDarkMode = _repo.isDarkModeEnabled;
      _isPasswordRecovery = _repo.isPasswordRecovery;
      _selectedLanguageCode = _repo.selectedLanguageCode;
      if (!kEnglishLanguageNames.containsKey(_selectedLanguageCode)) {
        _selectedLanguageCode = "english";
        unawaited(_repo.setSelectedLanguage("english"));
      }
      _applyAuthSessionToUser();
      if (_isLoggedIn) {
        unawaited(_repo.saveDeviceToken());
      }
      await _refreshFromLocal(notify: false);
      await _repo.syncNow();
      await _refreshFromLocal(notify: false);
    } catch (_) {
      _cattle = const <Cattle>[];
      _alerts = const <FarmAlert>[];
      _user = _defaultUserProfile();
      _isLoggedIn = false;
    } finally {
      _isReady = true;
      notifyListeners();
    }
  }

  Future<void> _refreshFromLocal({bool notify = true}) async {
    final cattle = await _repo.getLocalCattle();
    final alerts = await _repo.getLocalAlerts();
    final profile = await _repo.getLocalProfile();

    _cattle = cattle;
    _alerts = alerts;
    if (profile != null) {
      _user = profile;
    }
    _applyAuthSessionToUser();
    _recomputeUserStats();
    if (notify) {
      notifyListeners();
    }
  }

  Future<void> _completeLogin({bool persistProfile = false}) async {
    _isLoggedIn = true;
    _isPasswordRecovery = false;
    _applyAuthSessionToUser();
    if (persistProfile) {
      await _repo.upsertProfile(_user);
    }
    await _repo.saveDeviceToken();
    await _refreshFromLocal(notify: false);
    await _repo.syncNow();
    await _refreshFromLocal(notify: false);
    notifyListeners();
  }

  void _applyAuthSessionToUser() {
    final session = _repo.authSession;
    if (session == null) return;
    _user = _user.copyWith(
      name: session.name.isEmpty ? _user.name : session.name,
      email: session.email.isEmpty ? _user.email : session.email,
      phone: session.phone.isEmpty ? _user.phone : session.phone,
      membership: "Supabase User",
    );
  }

  static UserProfile _defaultUserProfile() {
    return UserProfile(
      name: "User",
      role: "Dairy Farmer",
      phone: "",
      location: "Not provided",
      email: "",
      membership: "Free Plan",
      totalCattle: 0,
      totalScans: 0,
      totalAlerts: 0,
    );
  }

  void _recomputeUserStats() {
    _user = _user.copyWith(
      totalCattle: _cattle.length,
      totalAlerts: unreadAlerts,
    );
  }

  String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  String _generateMuzzleId() {
    final now = DateTime.now().millisecondsSinceEpoch % 1000;
    final scorePart = (70 + (_cattle.length * 3 % 30)).toDouble();
    return "MZL-${scorePart.toStringAsFixed(1)}-$now";
  }

  String _normalizeMuzzleId(String muzzleId) {
    return muzzleId.trim().toLowerCase();
  }

  Future<void> demoLogin() async {
    await _repo.setOfflineLogin(true);
    _isLoggedIn = true;
    await _refreshFromLocal(notify: false);
    notifyListeners();
  }

  Future<void> signInWithSupabaseGoogle() async {
    await _repo.signInWithSupabaseGoogle();
    await _completeLogin(persistProfile: true);
  }

  Future<String> requestPhoneOtp(String phone) async {
    final verificationId = await _repo.requestPhoneOtp("+91$phone");
    if (verificationId == "AUTO") {
      await _completeLogin();
    }
    return verificationId;
  }

  Future<void> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    await _repo.verifyPhoneOtp(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    await _completeLogin();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _repo.signInWithEmail(email: email, password: password);
    await _completeLogin(persistProfile: true);
  }

  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final activeSession = await _repo.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    );
    if (!activeSession) {
      return false;
    }
    await _completeLogin(persistProfile: true);
    return true;
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    await _repo.sendPasswordResetEmail(email: email);
  }

  Future<void> updatePasswordFromRecovery({
    required String newPassword,
  }) async {
    await _repo.updatePassword(newPassword: newPassword);
    _isLoggedIn = _repo.isLoggedIn;
    _applyAuthSessionToUser();
    notifyListeners();
  }

  void finishPasswordRecovery() {
    _repo.finishPasswordRecovery();
    _isPasswordRecovery = false;
    _isLoggedIn = _repo.isLoggedIn;
    _applyAuthSessionToUser();
    notifyListeners();
  }

  Future<void> cancelPasswordRecovery() async {
    await _repo.cancelPasswordRecovery();
    _isPasswordRecovery = false;
    _isLoggedIn = false;
    notifyListeners();
  }

  Future<void> logout() async {
    await _repo.signOut();
    _isLoggedIn = false;
    _isPasswordRecovery = false;
    _cattle = const <Cattle>[];
    _alerts = const <FarmAlert>[];
    _user = _defaultUserProfile();
    notifyListeners();
  }

  void dismissAlert(String id) {
    _alerts = _alerts.where((a) => a.id != id).toList();
    _recomputeUserStats();
    unawaited(_repo.deleteAlert(id));
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void markAlertRead(String id) {
    _alerts =
        _alerts.map((a) => a.id == id ? a.copyWith(read: true) : a).toList();
    _recomputeUserStats();
    unawaited(_repo.markAlertRead(id, true));
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void removeCattle(String id) {
    Cattle? removed;
    _cattle = _cattle.where((c) {
      if (c.id == id) {
        removed = c;
        return false;
      }
      return true;
    }).toList();
    _recomputeUserStats();
    unawaited(_repo.deleteCattle(id));
    if (removed != null && removed!.muzzleId.trim().isNotEmpty) {
      unawaited(_repo.deleteCowDataByMuzzleId(removed!.muzzleId));
    }
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void addCattle({
    required String name,
    required String breed,
    required int age,
    required String location,
    required int healthScore,
    required String status,
    required bool digitalTwinActive,
    String? muzzleId,
  }) {
    final cattleItem = Cattle(
      id: _generateId(),
      name: name,
      breed: breed,
      age: age,
      muzzleId: muzzleId ?? _generateMuzzleId(),
      healthScore: healthScore,
      status: status,
      location: location,
      lastScan: "Just now",
      digitalTwinActive: digitalTwinActive,
      alerts: status == "critical" ? 2 : (status == "attention" ? 1 : 0),
    );
    _cattle = [..._cattle, cattleItem];
    _recomputeUserStats();
    unawaited(_repo.upsertCattle(cattleItem));
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  Cattle? findCattleByMuzzleId(String muzzleId) {
    final target = _normalizeMuzzleId(muzzleId);
    for (final cattle in _cattle) {
      if (_normalizeMuzzleId(cattle.muzzleId) == target) {
        return cattle;
      }
    }
    return null;
  }

  Cattle? findCattleByNameAndBreed({
    required String name,
    required String breed,
  }) {
    final normalizedName = name.trim().toLowerCase();
    final normalizedBreed = breed.trim().toLowerCase();
    for (final cattle in _cattle) {
      if (cattle.name.trim().toLowerCase() == normalizedName &&
          cattle.breed.trim().toLowerCase() == normalizedBreed) {
        return cattle;
      }
    }
    return null;
  }

  void incrementScanCount() {
    _user = _user.copyWith(totalScans: _user.totalScans + 1);
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void createAlert({
    required String cattleName,
    required String cattleBreed,
    required String type,
    required String title,
    required String description,
    bool actionRequired = true,
  }) {
    final newAlert = FarmAlert(
      id: _generateId(),
      cattleId: "",
      cattleName: cattleName,
      cattleBreed: cattleBreed,
      type: type,
      title: title,
      description: description,
      time: "Just now",
      read: false,
      actionRequired: actionRequired,
    );
    _alerts = <FarmAlert>[newAlert, ..._alerts];
    _recomputeUserStats();
    unawaited(_repo.upsertAlert(newAlert));
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void updateCattle(Cattle updated) {
    final updatedMuzzle = _normalizeMuzzleId(updated.muzzleId);
    var didUpdate = false;
    Cattle? persistedCattle;
    _cattle = _cattle.map((c) {
      final sameId = c.id == updated.id;
      final sameMuzzle = _normalizeMuzzleId(c.muzzleId) == updatedMuzzle;
      if (sameId || sameMuzzle) {
        didUpdate = true;
        final merged = updated.copyWith(id: c.id);
        persistedCattle ??= merged;
        return merged;
      }
      return c;
    }).toList();
    if (!didUpdate) {
      _cattle = [..._cattle, updated];
      persistedCattle = updated;
    }
    _recomputeUserStats();
    unawaited(_repo.upsertCattle(persistedCattle ?? updated));
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void updateUserProfile({
    String? name,
    String? role,
    String? phone,
    String? location,
    String? email,
    String? membership,
  }) {
    _user = _user.copyWith(
      name: name ?? _user.name,
      role: role ?? _user.role,
      phone: phone ?? _user.phone,
      location: location ?? _user.location,
      email: email ?? _user.email,
      membership: membership ?? _user.membership,
    );
    unawaited(_repo.upsertProfile(_user));
    notifyListeners();
  }

  void setSelectedLanguage(String code) {
    if (!kEnglishLanguageNames.containsKey(code)) return;
    if (_selectedLanguageCode == code) return;
    _selectedLanguageCode = code;
    unawaited(_repo.setSelectedLanguage(code));
    notifyListeners();
  }

  void setDarkMode(bool enabled) {
    if (_isDarkMode == enabled) return;
    _isDarkMode = enabled;
    unawaited(_repo.setDarkModeEnabled(enabled));
    notifyListeners();
  }

  String t(String key) {
    final englishValue = kEnglishUiStrings[key] ?? key;
    if (_selectedLanguageCode != "hindi") {
      return englishValue;
    }
    final localized = kHindiUiStrings[key];
    if (localized != null && localized.isNotEmpty) {
      return localized;
    }
    return englishValue;
  }

  String localizedLanguageName(String code) {
    final names = _selectedLanguageCode == "hindi"
        ? kHindiLanguageNames
        : kEnglishLanguageNames;
    return names[code] ?? kEnglishLanguageNames[code] ?? code;
  }

  String localizeDynamicText(String value) {
    if (value.isEmpty) return value;

    final paragraphs = value.split("\n\n");
    final localizedParagraphs = paragraphs.map((paragraph) {
      final lines = paragraph.split("\n");
      return lines.map(_localizeSingleText).join("\n");
    }).toList(growable: false);
    return localizedParagraphs.join("\n\n");
  }

  String _localizeSingleText(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return value;

    final healthRiskMatch =
        RegExp(r"^Health Risk ([A-Z]+) - (.+)$").firstMatch(trimmed);
    if (healthRiskMatch != null) {
      return "${t("Health Risk")} ${t(healthRiskMatch.group(1) ?? "")} - ${healthRiskMatch.group(2) ?? ""}";
    }

    final offlineRiskMatch =
        RegExp(r"^Offline Skin Analysis ([A-Z]+)$").firstMatch(trimmed);
    if (offlineRiskMatch != null) {
      return "${t("Offline Skin Analysis")} ${t(offlineRiskMatch.group(1) ?? "")}";
    }

    final assistantRiskMatch =
        RegExp(r"^AI Assistant Risk ([A-Z]+)$").firstMatch(trimmed);
    if (assistantRiskMatch != null) {
      return "${t("AI Assistant Risk")} ${t(assistantRiskMatch.group(1) ?? "")}";
    }

    final relative = _localizeRelativeTime(trimmed);
    if (relative != trimmed) {
      return relative;
    }
    return t(trimmed);
  }

  String _localizeRelativeTime(String value) {
    if (_selectedLanguageCode != "hindi") {
      return value;
    }

    final lower = value.toLowerCase();
    if (lower == "just now") {
      return "अभी";
    }

    final minuteMatch = RegExp(r"^(\d+)\s+minutes?\s+ago$").firstMatch(lower);
    if (minuteMatch != null) {
      return "${minuteMatch.group(1)} मिनट पहले";
    }

    final hourMatch = RegExp(r"^(\d+)\s+hours?\s+ago$").firstMatch(lower);
    if (hourMatch != null) {
      return "${hourMatch.group(1)} घंटे पहले";
    }

    final dayMatch = RegExp(r"^(\d+)\s+days?\s+ago$").firstMatch(lower);
    if (dayMatch != null) {
      return "${dayMatch.group(1)} दिन पहले";
    }

    return value;
  }

  @override
  void dispose() {
    _passwordRecoverySub?.cancel();
    if (_instance == this) {
      _instance = null;
    }
    super.dispose();
  }
}
