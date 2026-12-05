import '../../models/user_profile.dart';
import '../network/api_client.dart';

/// Contract for user authentication and active role session management.
///
/// TODO(supabase): Replace mock implementation with `Supabase.instance.client.auth`.
abstract class AuthService {
  Future<Result<UserProfile>> signInWithRole({
    required String identifier,
    required String password,
    required UserRole role,
    String? adminAccessCode,
  });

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
  });

  Future<Result<UserProfile>> switchActiveRole(UserRole role);

  Future<Result<void>> signOut();
}
