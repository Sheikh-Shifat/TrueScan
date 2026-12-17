import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../models/user_profile.dart';
import '../contracts/auth_service.dart';
import '../network/api_client.dart';
import 'supabase_profile_repository.dart';

/// Supabase-backed authentication service supporting email/password,
/// GitHub OAuth, and authoritative role checks via `public.profiles`.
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

  /// Triggers GitHub OAuth flow via Supabase Auth.
  Future<Result<void>> signInWithGitHub() async {
    try {
      final webRedirect = Uri.base.origin.startsWith('http')
          ? '${Uri.base.origin}${Uri.base.path}'
          : SupabaseConfig.webOAuthRedirectUrl;

      await _client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: kIsWeb
            ? webRedirect
            : SupabaseConfig.mobileOAuthRedirectUrl,
      );
      return const ApiSuccess<void>(null);
    } on AuthException catch (e) {
      return ApiFailure<void>(ApiException(message: e.message, statusCode: 401));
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
              'Admin accounts are provisioned by a workspace administrator '
              'in Supabase.',
          statusCode: 403,
        ),
      );
    }

    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: kIsWeb ? SupabaseConfig.webOAuthRedirectUrl : null,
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
            message: 'Sign up failed. Please verify your email and try again.',
          ),
        );
      }

      if (response.session == null) {
        return const ApiFailure<UserProfile>(
          ApiException(
            message:
                'Account created! Please confirm your email link, then sign in.',
          ),
        );
      }

      _apiClient.cache.clear();
      final profile = await _profileRepository.fetchOrCreateProfileForUser(user);
      return ApiSuccess<UserProfile>(profile);
    } on AuthException catch (e) {
      return ApiFailure<UserProfile>(
        ApiException(message: e.message, statusCode: 400),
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
    if (role == UserRole.admin &&
        (adminAccessCode == null || adminAccessCode.trim().length < 4)) {
      return const ApiFailure<UserProfile>(
        ApiException(
          message: 'Enter your Admin access code (min 4 characters).',
        ),
      );
    }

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

      final profile = await _profileRepository.fetchOrCreateProfileForUser(user);

      // Enforce authoritative role check from Supabase `profiles`.
      if (profile.role != role) {
        await _client.auth.signOut();
        return ApiFailure<UserProfile>(
          ApiException(
            message:
                'Account role is ${profile.role.shortLabel}. Switch to '
                '${profile.role.shortLabel} tab to sign in.',
            statusCode: 403,
          ),
        );
      }

      _apiClient.cache.clear();
      return ApiSuccess<UserProfile>(profile);
    } on AuthException catch (e) {
      return ApiFailure<UserProfile>(
        ApiException(message: e.message, statusCode: 401),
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
}
