import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static SupabaseClient get _client => Supabase.instance.client;

  // Current user stream
  static Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // Get current user
  static User? get currentUser => _client.auth.currentUser;

  // Check if user is logged in
  static bool get isLoggedIn => _client.auth.currentUser != null;

  // Initialize Supabase
  static Future<void> initialize({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  // Sign up with email and password
  static Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: displayName != null ? {'display_name': displayName} : null,
      );

      if (response.user != null) {
        return AuthResult(success: true, user: response.user);
      } else {
        return AuthResult(success: false, error: 'Sign up failed');
      }
    } on AuthException catch (e) {
      return AuthResult(success: false, error: e.message);
    } catch (e) {
      return AuthResult(success: false, error: 'An unexpected error occurred');
    }
  }

  // Sign in with email and password
  static Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        return AuthResult(success: true, user: response.user);
      } else {
        return AuthResult(success: false, error: 'Sign in failed');
      }
    } on AuthException catch (e) {
      return AuthResult(success: false, error: e.message);
    } catch (e) {
      return AuthResult(success: false, error: 'An unexpected error occurred');
    }
  }

  // Sign in with Google (OAuth)
  static Future<AuthResult> signInWithGoogle() async {
    try {
      final response = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.supabase.kalaakriti://login-callback/',
      );

      if (response) {
        // OAuth sign in initiated - will redirect
        return AuthResult(success: true);
      } else {
        return AuthResult(success: false, error: 'Google sign in failed');
      }
    } on AuthException catch (e) {
      return AuthResult(success: false, error: e.message);
    } catch (e) {
      debugPrint('Google sign in error: $e');
      return AuthResult(success: false, error: 'Google sign in failed');
    }
  }

  // Reset password
  static Future<AuthResult> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return AuthResult(success: true);
    } on AuthException catch (e) {
      return AuthResult(success: false, error: e.message);
    } catch (e) {
      return AuthResult(success: false, error: 'An unexpected error occurred');
    }
  }

  // Sign out
  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // Get user display name
  static String? get userDisplayName {
    final user = currentUser;
    if (user == null) return null;
    
    // Check user metadata for display name
    final metadata = user.userMetadata;
    if (metadata != null) {
      return metadata['display_name'] as String? ??
             metadata['full_name'] as String? ??
             metadata['name'] as String?;
    }
    return null;
  }

  // Get user email
  static String? get userEmail => currentUser?.email;
}

class AuthResult {
  final bool success;
  final User? user;
  final String? error;

  AuthResult({
    required this.success,
    this.user,
    this.error,
  });
}
