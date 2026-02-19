import 'api_constants.dart';
import 'api_service.dart';

class VendorAuthService {
  // Vendor Login
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await ApiService.post(
        ApiConstants.vendorLogin,
        {
          'email': email,
          'password': password,
        },
        requiresAuth: false,
      );

      if (response['success'] == true) {
        // Save auth data
        final data = response['data'];
        final user = data['user'];
        final token = data['token'];

        await ApiService.saveAuthData(
          token: token,
          role: 'vendor',
          userId: user['id'],
          userName: user['business_name'] ?? 'Vendor',
          userData: user, // Save full user data for profile screen
        );
      }

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Login failed: ${e.toString()}',
        }
      };
    }
  }

  // Vendor Change Password
  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await ApiService.put(
        ApiConstants.vendorChangePassword,
        {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Password change failed: ${e.toString()}',
        }
      };
    }
  }

  // Logout
  static Future<void> logout() async {
    await ApiService.clearAuthData();
  }
}