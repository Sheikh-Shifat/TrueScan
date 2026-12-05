import '../../models/user_profile.dart';
import '../contracts/auth_service.dart';
import '../network/api_client.dart';
import 'mock_profile_service.dart';

/// Mock authentication service supporting Customer, Shop Owner / Retailer,
/// and Admin sign-in and sign-up flows.
///
/// TODO(supabase): Wire real Supabase Auth sign-in, sign-up, and session restore.
class MockAuthService implements AuthService {
  MockAuthService({required this._profileRepository});

  final MockProfileRepository _profileRepository;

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
          message: 'Enter a valid Admin access code (min 4 characters).',
        ),
      );
    }
    return _profileRepository.applySignIn(role: role, identifier: identifier);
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
    if (role == UserRole.admin &&
        (adminInviteCode == null || adminInviteCode.trim().length < 4)) {
      return const ApiFailure<UserProfile>(
        ApiException(
          message: 'Admin sign-up requires an invite code (e.g. ADMIN-2026).',
        ),
      );
    }
    return _profileRepository.applySignUp(
      role: role,
      fullName: fullName,
      email: email,
      phone: phone,
      shopName: shopName,
      location: location,
      adminDepartmentId: adminDepartmentId,
    );
  }

  @override
  Future<Result<UserProfile>> switchActiveRole(UserRole role) {
    return _profileRepository.updateRole(role);
  }

  @override
  Future<Result<void>> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return const ApiSuccess<void>(null);
  }
}
