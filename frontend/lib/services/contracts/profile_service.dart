import '../../models/user_profile.dart';
import '../network/api_client.dart';

/// Contract for loading and updating retailer/user profile and earned badges.
///
/// TODO(supabase): Connect to Supabase `profiles` and `seller_badges` tables.
abstract class ProfileRepository {
  Future<Result<UserProfile>> getProfile({bool forceRefresh = false});

  Future<Result<UserProfile>> updateRole(UserRole role);
}
