import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'integration_exception.dart';

class AppUser {
  const AppUser({required this.id, required this.email, this.displayName});

  final String id;
  final String email;
  final String? displayName;

  String get label {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }

    return email;
  }
}

abstract class AuthService {
  AppUser? get currentUser;

  Stream<AppUser?> get authStateChanges;

  Future<AppUser?> signIn({required String email, required String password});

  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<AppUser?> signInWithGitHub();

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();

  Future<void> deleteAccount();
}

class SupabaseAuthService implements AuthService {
  const SupabaseAuthService(this._client);

  final SupabaseClient _client;

  @override
  AppUser? get currentUser => _appUserFromSupabase(_client.auth.currentUser);

  @override
  Stream<AppUser?> get authStateChanges {
    return _client.auth.onAuthStateChange
        .map(
          (event) => _appUserFromSupabase(event.session?.user),
        )
        .handleError(
          (error, stackTrace) {
            // Handle network errors during token refresh gracefully
            print('⚠️ Auth stream error (non-fatal): $error');
            // Don't re-throw - let the app continue with current user state
            // The user will remain logged in until explicitly signed out
          },
        );
  }

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return _appUserFromSupabase(response.user);
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': name.trim()},
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return _appUserFromSupabase(response.session?.user);
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<AppUser?> signInWithGitHub() async {
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: AppConfig.authRedirectUrl,
      );
      // Note: OAuth flow completes when auth state changes
      return _appUserFromSupabase(_client.auth.currentUser);
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AppConfig.authRedirectUrl,
      );
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.functions.invoke('delete-account');
      await _client.auth.signOut();
    } on FunctionException catch (error) {
      throw IntegrationException(_functionMessage(error));
    } on AuthException catch (error) {
      throw IntegrationException(error.message);
    }
  }
}

class UnavailableAuthService implements AuthService {
  const UnavailableAuthService();

  static const _error = IntegrationException('Supabase is not configured.');

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> get authStateChanges => Stream<AppUser?>.value(null);

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    throw _error;
  }

  @override
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    throw _error;
  }

  @override
  Future<AppUser?> signInWithGitHub() async {
    throw _error;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    throw _error;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    throw _error;
  }

  @override
  Future<void> signOut() async {
    throw _error;
  }

  @override
  Future<void> deleteAccount() async {
    throw _error;
  }
}

class DemoAuthService implements AuthService {
  DemoAuthService() {
    _controller.add(null);
  }

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges {
    return Stream<AppUser?>.multi((controller) {
      controller.add(_currentUser);
      final subscription = _controller.stream.listen(controller.add);
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(id: 'demo-user', email: email.trim());
    _controller.add(_currentUser);
    return _currentUser;
  }

  @override
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      id: 'demo-user',
      email: email.trim(),
      displayName: name.trim(),
    );
    _controller.add(_currentUser);
    return _currentUser;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    await signOut();
  }
}

AppUser? _appUserFromSupabase(User? user) {
  if (user == null) {
    return null;
  }

  final metadata = user.userMetadata ?? const <String, dynamic>{};
  final displayName = metadata['full_name'] is String
      ? metadata['full_name'] as String
      : null;

  return AppUser(
    id: user.id,
    email: user.email ?? '',
    displayName: displayName,
  );
}

String _functionMessage(FunctionException error) {
  final details = error.details;
  if (details is Map && details['error'] is String) {
    return details['error'] as String;
  }

  if (details is String && details.isNotEmpty) {
    return details;
  }

  return 'Account deletion failed (${error.status}).';
}
