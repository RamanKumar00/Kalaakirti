import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static SupabaseClient get _client => Supabase.instance.client;

  // Current user stream
  static Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // Get current user
  static User? get currentUser => _client.auth.currentUser;

  // Get current session
  static Session? get currentSession => _client.auth.currentSession;

  // Check if user is logged in (has valid session)
  static bool get isLoggedIn => 
      _client.auth.currentUser != null && 
      _client.auth.currentSession != null;

  // Check if session is valid and not expired
  static bool get hasValidSession {
    final session = _client.auth.currentSession;
    if (session == null) return false;
    
    // Check if token is expired
    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final expiryDate = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      return DateTime.now().isBefore(expiryDate);
    }
    return true;
  }

  // Debug method to print current auth state
  static void debugAuthState() {
    debugPrint('=== Auth State Debug ===');
    debugPrint('Current User: ${currentUser?.email ?? "null"}');
    debugPrint('User ID: ${currentUser?.id ?? "null"}');
    debugPrint('Session: ${currentSession != null ? "exists" : "null"}');
    debugPrint('Is Logged In: $isLoggedIn');
    debugPrint('Has Valid Session: $hasValidSession');
    debugPrint('========================');
  }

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
        // Check if email confirmation is required
        // If session is null but user exists, email confirmation is pending
        if (response.session == null) {
          // User created but needs email confirmation
          return AuthResult(
            success: true, 
            user: response.user,
            needsEmailConfirmation: true,
          );
        }
        return AuthResult(success: true, user: response.user);
      } else {
        return AuthResult(success: false, error: 'Sign up failed. Please try again.');
      }
    } on AuthException catch (e) {
      // Provide more user-friendly error messages
      String errorMessage = e.message;
      if (e.message.contains('User already registered')) {
        errorMessage = 'An account with this email already exists. Please sign in instead.';
      } else if (e.message.contains('Password')) {
        errorMessage = 'Password must be at least 6 characters long.';
      } else if (e.message.contains('Email')) {
        errorMessage = 'Please enter a valid email address.';
      }
      return AuthResult(success: false, error: errorMessage);
    } catch (e) {
      debugPrint('SignUp error: $e');
      return AuthResult(success: false, error: 'An unexpected error occurred. Please check your internet connection.');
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

      if (response.user != null && response.session != null) {
        return AuthResult(success: true, user: response.user);
      } else {
        return AuthResult(success: false, error: 'Sign in failed. Please check your credentials.');
      }
    } on AuthException catch (e) {
      // Provide more user-friendly error messages
      String errorMessage = e.message;
      if (e.message.contains('Invalid login credentials')) {
        errorMessage = 'Invalid email or password. Please try again.';
      } else if (e.message.contains('Email not confirmed')) {
        errorMessage = 'Please verify your email address before signing in.';
      } else if (e.message.contains('Too many requests')) {
        errorMessage = 'Too many login attempts. Please wait a moment and try again.';
      } else if (e.message.contains('User not found')) {
        errorMessage = 'No account found with this email. Please sign up first.';
      }
      debugPrint('SignIn AuthException: ${e.message}');
      return AuthResult(success: false, error: errorMessage);
    } catch (e) {
      debugPrint('SignIn error: $e');
      return AuthResult(success: false, error: 'An unexpected error occurred. Please check your internet connection.');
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
  final bool needsEmailConfirmation;

  AuthResult({
    required this.success,
    this.user,
    this.error,
    this.needsEmailConfirmation = false,
  });
}
