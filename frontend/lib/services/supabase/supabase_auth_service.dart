import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../models/user_profile.dart';
import '../contracts/auth_service.dart';
import '../network/api_client.dart';
import 'supabase_profile_repository.dart';

/// Supabase-backed authentication service supporting email/password sign-up,
/// sign-in, confirmation email resend, password reset, and authoritative
/// role loading via `public.profiles`.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService({
    required this._client,
    required this._profileRepository,
    required this._apiClient,
  });

  final SupabaseClient _client;
  final SupabaseProfileRepository _profileRepository;
  final ApiClient _apiClient;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  String get _webRedirectUrl => Uri.base.origin.startsWith('http')
      ? '${Uri.base.origin}${Uri.base.path}'
      : SupabaseConfig.webOAuthRedirectUrl;

  /// Triggers GitHub OAuth flow via Supabase Auth (when enabled in Supabase).
  Future<Result<void>> signInWithGitHub() async {
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: kIsWeb
            ? _webRedirectUrl
            : SupabaseConfig.mobileOAuthRedirectUrl,
      );
      return const ApiSuccess<void>(null);
    } on AuthException catch (e) {
      return ApiFailure<void>(ApiException(message: e.message, statusCode: 401));
    } catch (e) {
      return ApiFailure<void>(ApiException(message: e.toString()));
    }
  }

  /// Resends a Supabase email verification link for a newly created account.
  Future<Result<void>> resendConfirmationEmail(String email) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: kIsWeb ? _webRedirectUrl : null,
      );
      return const ApiSuccess<void>(null);
    } on AuthException catch (e) {
      return ApiFailure<void>(
        ApiException(message: _friendlyAuthMessage(e.message), statusCode: 400),
      );
    } catch (e) {
      return ApiFailure<void>(ApiException(message: e.toString()));
    }
  }

  /// Sends a Supabase password reset email.
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? _webRedirectUrl : null,
      );
      return const ApiSuccess<void>(null);
    } on AuthException catch (e) {
      return ApiFailure<void>(
        ApiException(message: _friendlyAuthMessage(e.message), statusCode: 400),
      );
    } catch (e) {
      return ApiFailure<void>(ApiException(message: e.toString()));
    }
  }

  @override
  Future<Result<UserProfile>> signUpWithRole({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? shopName,
    String? location,
    String? adminDepartmentId,
    String? adminInviteCode,
  }) async {
    if (role == UserRole.admin) {
      return const ApiFailure<UserProfile>(
        ApiException(
          message:
              'Admin accounts are assigned by a workspace administrator '
              'in Supabase Postgres.',
          statusCode: 403,
        ),
      );
    }

    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: kIsWeb ? _webRedirectUrl : null,
        data: {
          'full_name': fullName.trim(),
          'phone_number': phone.trim(),
          'role': role.name,
          'shop_name': shopName?.trim(),
          'shop_area': location?.trim(),
        },
      );

      final user = response.user;
      if (user == null) {
        return const ApiFailure<UserProfile>(
          ApiException(
            message: 'Sign up did not complete. Please check your details and try again.',
          ),
        );
      }

      // Supabase `mailer_autoconfirm = false` creates the user and sends a
      // verification link without returning an active session yet.
      if (response.session == null) {
        return ApiFailure<UserProfile>(
          ApiException(
            message:
                'Account created for ${email.trim()}! Check your email inbox '
                '(and spam folder) to confirm your account, then sign in.',
            statusCode: 202,
          ),
        );
      }

      _apiClient.cache.clear();
      final profile = await _profileRepository.fetchOrCreateProfileForUser(user);
      return ApiSuccess<UserProfile>(profile);
    } on AuthException catch (e) {
      return ApiFailure<UserProfile>(
        ApiException(message: _friendlyAuthMessage(e.message), statusCode: 400),
      );
    } catch (e) {
      return ApiFailure<UserProfile>(ApiException(message: e.toString()));
    }
  }

  @override
  Future<Result<UserProfile>> signInWithRole({
    required String identifier,
    required String password,
    required UserRole role,
    String? adminAccessCode,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: identifier.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        return const ApiFailure<UserProfile>(
          ApiException(message: 'Invalid email or password.', statusCode: 401),
        );
      }

      // Load the authoritative profile & role directly from Supabase Postgres.
      final profile = await _profileRepository.fetchOrCreateProfileForUser(user);
      _apiClient.cache.clear();
      return ApiSuccess<UserProfile>(profile);
    } on AuthException catch (e) {
      return ApiFailure<UserProfile>(
        ApiException(message: _friendlyAuthMessage(e.message), statusCode: 401),
      );
    } catch (e) {
      return ApiFailure<UserProfile>(ApiException(message: e.toString()));
    }
  }

  @override
  Future<Result<UserProfile>> switchActiveRole(UserRole role) {
    return _profileRepository.updateRole(role);
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _client.auth.signOut();
      _apiClient.cache.clear();
      return const ApiSuccess<void>(null);
    } catch (e) {
      return ApiFailure<void>(ApiException(message: e.toString()));
    }
  }

  String _friendlyAuthMessage(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('database error saving new user')) {
      return 'Account setup in Supabase is incomplete. Please run database/supabase_schema.sql in Supabase SQL Editor and try again.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Your email is not confirmed yet. Click the link sent to your email or tap "Resend confirmation email" below.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password. Double-check your credentials or create an account first.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
    if (lower.contains('rate limit') || lower.contains('over_email_send_rate_limit')) {
      return 'Too many email requests in a short time. Please wait a minute and try again.';
    }
    return raw;
  }
}
