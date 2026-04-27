import "dart:async";

import "package:flutter/foundation.dart";
import "package:google_sign_in/google_sign_in.dart";
import "package:supabase_flutter/supabase_flutter.dart";

class SupabaseAuthSession {
  const SupabaseAuthSession({
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.pictureUrl,
  });

  final String userId;
  final String name;
  final String email;
  final String phone;
  final String pictureUrl;
}

class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  static const String _url = String.fromEnvironment("SUPABASE_URL");
  static const String _anonKey = String.fromEnvironment("SUPABASE_ANON_KEY");
  static const String _redirectScheme = String.fromEnvironment(
    "SUPABASE_REDIRECT_SCHEME",
    defaultValue: "com.petsgo.pranagai",
  );
  static const String _googleWebClientId = String.fromEnvironment(
    "GOOGLE_WEB_CLIENT_ID",
  );
  static const String _googleIosClientId = String.fromEnvironment(
    "GOOGLE_IOS_CLIENT_ID",
  );

  bool _initialized = false;
  bool _available = false;
  Future<void>? _googleInitialization;

  bool get isConfigured => _url.trim().isNotEmpty && _anonKey.trim().isNotEmpty;
  bool get isAvailable => _available;

  SupabaseClient get client => Supabase.instance.client;
  GoTrueClient get auth => Supabase.instance.client.auth;
  Stream<AuthState> get authStateChanges => auth.onAuthStateChange;
  String get _redirectTo => "${_redirectScheme.trim()}://login-callback/";
  LaunchMode get _oauthLaunchMode =>
      kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication;
  bool get _supportsNativeGoogleSignIn =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  bool get _shouldUseNativeGoogleSignIn {
    if (!_supportsNativeGoogleSignIn) return false;
    final serverClientId = _trimmedOrNull(_googleWebClientId);
    if (defaultTargetPlatform == TargetPlatform.android) {
      return serverClientId != null;
    }
    return serverClientId != null && _trimmedOrNull(_googleIosClientId) != null;
  }

  bool get _didInitializeGoogleSignIn => _googleInitialization != null;

  SupabaseAuthSession? get currentSession {
    if (!_available) return null;
    return _mapSession(auth.currentSession);
  }

  Future<void> initialize() async {
    if (_initialized) return;

    if (!isConfigured) {
      _initialized = true;
      _available = false;
      return;
    }

    await Supabase.initialize(
      url: _url.trim(),
      anonKey: _anonKey.trim(),
    );

    _available = true;
    _initialized = true;
  }

  Future<SupabaseAuthSession?> restoreSession() async {
    if (!_available) return null;
    return _mapSession(auth.currentSession);
  }

  Future<SupabaseAuthSession> signInWithGoogle() async {
    if (!_available) {
      throw StateError(
        "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.",
      );
    }

    final existing = _mapSession(auth.currentSession);
    if (existing != null) return existing;

    if (_shouldUseNativeGoogleSignIn) {
      return _signInWithNativeGoogle();
    }

    return _signInWithOAuthGoogle();
  }

  Future<SupabaseAuthSession> _signInWithNativeGoogle() async {
    try {
      await _ensureGoogleInitialized();

      final googleAccount = await GoogleSignIn.instance.authenticate();
      final googleAuthentication = googleAccount.authentication;
      final idToken = googleAuthentication.idToken?.trim();
      if (idToken == null || idToken.isEmpty) {
        throw StateError(
          "Google sign-in did not return an ID token. Check your Google client IDs.",
        );
      }

      final googleAuthorization = await googleAccount.authorizationClient
          .authorizationForScopes(const <String>[]);

      final response = await auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: googleAuthorization?.accessToken,
      );

      final mapped = _mapSession(response.session);
      if (mapped != null) return mapped;

      final current = _mapSession(auth.currentSession);
      if (current != null) return current;

      throw StateError(
        "Google sign-in succeeded but no active session was returned.",
      );
    } on GoogleSignInException catch (error) {
      throw StateError(_googleSignInErrorMessage(error));
    }
  }

  Future<SupabaseAuthSession> _signInWithOAuthGoogle() async {
    final completer = Completer<SupabaseAuthSession>();
    late final StreamSubscription<AuthState> subscription;
    subscription = auth.onAuthStateChange.listen((state) {
      final mapped = _mapSession(state.session);
      if (mapped != null && !completer.isCompleted) {
        completer.complete(mapped);
      }
    });

    try {
      final launched = await auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _redirectTo,
        authScreenLaunchMode: _oauthLaunchMode,
      );
      if (!launched) {
        throw StateError("Could not start Google sign-in flow.");
      }

      final now = _mapSession(auth.currentSession);
      if (now != null) return now;

      return await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () {
          throw TimeoutException("Google sign-in timed out. Please try again.");
        },
      );
    } finally {
      await subscription.cancel();
    }
  }

  Future<SupabaseAuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_available) {
      throw StateError(
        "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.",
      );
    }

    final normalizedEmail = email.trim();
    final normalizedPassword = password.trim();
    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      throw StateError("Email and password are required.");
    }

    final response = await auth.signInWithPassword(
      email: normalizedEmail,
      password: normalizedPassword,
    );
    final mapped = _mapSession(response.session);
    if (mapped == null) {
      throw StateError(
        "Login succeeded but no active session was returned. Check email confirmation settings.",
      );
    }
    return mapped;
  }

  Future<SupabaseAuthSession?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_available) {
      throw StateError(
        "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.",
      );
    }

    final normalizedName = name.trim();
    final normalizedEmail = email.trim();
    final normalizedPassword = password.trim();
    if (normalizedName.isEmpty ||
        normalizedEmail.isEmpty ||
        normalizedPassword.isEmpty) {
      throw StateError("Name, email, and password are required.");
    }

    final response = await auth.signUp(
      email: normalizedEmail,
      password: normalizedPassword,
      emailRedirectTo: _redirectTo,
      data: <String, dynamic>{
        "name": normalizedName,
      },
    );
    return _mapSession(response.session);
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    if (!_available) {
      throw StateError(
        "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.",
      );
    }

    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw StateError("Email is required.");
    }

    await auth.resetPasswordForEmail(
      normalizedEmail,
      redirectTo: _redirectTo,
    );
  }

  Future<SupabaseAuthSession?> updatePassword({
    required String newPassword,
  }) async {
    if (!_available) {
      throw StateError(
        "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.",
      );
    }

    final normalizedPassword = newPassword.trim();
    if (normalizedPassword.isEmpty) {
      throw StateError("Password is required.");
    }

    await auth.updateUser(
      UserAttributes(password: normalizedPassword),
    );
    return _mapSession(auth.currentSession);
  }

  Future<void> signOut() async {
    if (!_available) return;
    await auth.signOut();
    if (_didInitializeGoogleSignIn) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Ignore SDK sign-out cleanup failures after the Supabase session ends.
      }
    }
  }

  Future<Map<String, dynamic>?> fetchProfile({
    required String userId,
  }) async {
    if (!_available) return null;
    return await client
        .from("profiles")
        .select()
        .eq("id", userId)
        .maybeSingle();
  }

  Future<void> upsertProfile({
    required String userId,
    required Map<String, dynamic> profile,
  }) async {
    if (!_available) return;
    await client.from("profiles").upsert(
      <String, dynamic>{
        ...profile,
        "id": userId,
        "updated_at": DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: "id",
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserCattle({
    required String userId,
    int? updatedAfterMs,
  }) async {
    if (!_available) return const <Map<String, dynamic>>[];
    dynamic query = client.from("user_cattle").select().eq("user_id", userId);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.gt("updated_at", updatedAfterMs);
    }
    final response = await query;
    return _normalizeRows(response);
  }

  Future<void> upsertUserCattle({
    required String userId,
    required String cattleId,
    required Map<String, dynamic> payload,
  }) async {
    if (!_available) return;
    await client.from("user_cattle").upsert(
      <String, dynamic>{
        ...payload,
        "id": cattleId,
        "user_id": userId,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      onConflict: "user_id,id",
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserAlerts({
    required String userId,
    int? updatedAfterMs,
  }) async {
    if (!_available) return const <Map<String, dynamic>>[];
    dynamic query = client.from("user_alerts").select().eq("user_id", userId);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.gt("updated_at", updatedAfterMs);
    }
    final response = await query;
    return _normalizeRows(response);
  }

  Future<void> upsertUserAlert({
    required String userId,
    required String alertId,
    required Map<String, dynamic> payload,
  }) async {
    if (!_available) return;
    await client.from("user_alerts").upsert(
      <String, dynamic>{
        ...payload,
        "id": alertId,
        "user_id": userId,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      onConflict: "user_id,id",
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserCowRecords({
    required String userId,
    int? updatedAfterMs,
  }) async {
    if (!_available) return const <Map<String, dynamic>>[];
    dynamic query =
        client.from("user_cow_records").select().eq("user_id", userId);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.gt("updated_at", updatedAfterMs);
    }
    final response = await query;
    return _normalizeRows(response);
  }

  Future<void> upsertUserCowRecord({
    required String userId,
    required String cowId,
    required Map<String, dynamic> payload,
  }) async {
    if (!_available) return;
    await client.from("user_cow_records").upsert(
      <String, dynamic>{
        ...payload,
        "id": cowId,
        "user_id": userId,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      onConflict: "user_id,id",
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserHealthLogs({
    required String userId,
    int? updatedAfterMs,
  }) async {
    if (!_available) return const <Map<String, dynamic>>[];
    dynamic query =
        client.from("user_health_logs").select().eq("user_id", userId);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.gt("updated_at", updatedAfterMs);
    }
    final response = await query;
    return _normalizeRows(response);
  }

  Future<void> upsertUserHealthLog({
    required String userId,
    required String logId,
    required Map<String, dynamic> payload,
  }) async {
    if (!_available) return;
    await client.from("user_health_logs").upsert(
      <String, dynamic>{
        ...payload,
        "id": logId,
        "user_id": userId,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      onConflict: "user_id,id",
    );
  }

  Future<List<Map<String, dynamic>>> fetchUserAssistantMessages({
    required String userId,
    int? updatedAfterMs,
  }) async {
    if (!_available) return const <Map<String, dynamic>>[];
    dynamic query =
        client.from("user_assistant_messages").select().eq("user_id", userId);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.gt("updated_at", updatedAfterMs);
    }
    final response = await query;
    return _normalizeRows(response);
  }

  Future<void> upsertUserAssistantMessage({
    required String userId,
    required String messageId,
    required Map<String, dynamic> payload,
  }) async {
    if (!_available) return;
    await client.from("user_assistant_messages").upsert(
      <String, dynamic>{
        ...payload,
        "id": messageId,
        "user_id": userId,
        "updated_at": DateTime.now().millisecondsSinceEpoch,
      },
      onConflict: "user_id,id",
    );
  }

  SupabaseAuthSession? _mapSession(Session? session) {
    final user = session?.user;
    if (user == null) return null;

    final metadata = _metadataAsMap(user.userMetadata);
    final name = _readMetadata(
        metadata, <String>["name", "full_name", "preferred_username"]);
    final email =
        user.email?.trim() ?? _readMetadata(metadata, <String>["email"]);
    final phone = user.phone?.trim() ??
        _readMetadata(metadata, <String>["phone", "phone_number"]);
    final pictureUrl =
        _readMetadata(metadata, <String>["avatar_url", "picture"]);

    return SupabaseAuthSession(
      userId: user.id,
      name: name.isEmpty ? "User" : name,
      email: email,
      phone: phone,
      pictureUrl: pictureUrl,
    );
  }

  Map<String, dynamic>? _metadataAsMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }

  String _readMetadata(Map<String, dynamic>? metadata, List<String> keys) {
    if (metadata == null) return "";
    for (final key in keys) {
      final value = metadata[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return "";
  }

  Future<void> _ensureGoogleInitialized() {
    final existing = _googleInitialization;
    if (existing != null) return existing;

    final clientId = defaultTargetPlatform == TargetPlatform.iOS
        ? _trimmedOrNull(_googleIosClientId)
        : null;
    final serverClientId = _trimmedOrNull(_googleWebClientId);

    final initialization = GoogleSignIn.instance.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );
    _googleInitialization = initialization;
    return initialization;
  }

  String _googleSignInErrorMessage(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
        return "Google sign-in was cancelled.";
      case GoogleSignInExceptionCode.interrupted:
        return "Google sign-in was interrupted. Please try again.";
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        final requiredIds = defaultTargetPlatform == TargetPlatform.iOS
            ? "GOOGLE_WEB_CLIENT_ID and GOOGLE_IOS_CLIENT_ID"
            : "GOOGLE_WEB_CLIENT_ID";
        return "Google Sign-In is not configured correctly. Add $requiredIds and verify the package name plus SHA keys in Google Cloud.";
      case GoogleSignInExceptionCode.uiUnavailable:
        return "Google sign-in is unavailable on this device right now.";
      case GoogleSignInExceptionCode.userMismatch:
        return "Google returned a different account than expected. Please try again.";
      case GoogleSignInExceptionCode.unknownError:
        final description = error.description?.trim();
        if (description != null && description.isNotEmpty) {
          return description;
        }
        return "Google sign-in failed. Please try again.";
    }
  }

  String? _trimmedOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  List<Map<String, dynamic>> _normalizeRows(dynamic rows) {
    if (rows is! List) return const <Map<String, dynamic>>[];
    final normalized = <Map<String, dynamic>>[];
    for (final row in rows) {
      if (row is! Map) continue;
      normalized.add(
        row.map((key, value) => MapEntry(key.toString(), value)),
      );
    }
    return normalized;
  }
}
