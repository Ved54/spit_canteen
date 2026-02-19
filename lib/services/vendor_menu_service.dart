import '../services/api_constants.dart';
import '../services/api_service.dart';

class VendorMenuService {
  // Get All Menu Items for the logged-in vendor
  static Future<Map<String, dynamic>> getMenuItems() async {
    try {
      // Get vendor ID from saved user data
      final vendorId = await ApiService.getUserId();

      Map<String, String>? queryParams;
      if (vendorId != null) {
        queryParams = {'vendorId': vendorId.toString()};
      }

      final response = await ApiService.get(
        ApiConstants.menu,
        queryParams: queryParams,
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to fetch menu items: ${e.toString()}',
        }
      };
    }
  }

  // Add New Menu Item
  static Future<Map<String, dynamic>> addMenuItem({
    required String name,
    required double price,
    required String description,
    required String emoji,
    required String category, // 'veg' or 'non-veg'
  }) async {
    try {
      final response = await ApiService.post(
        ApiConstants.menu,
        {
          'name': name,
          'price': price,
          'description': description,
          'emoji': emoji,
          'category': category,
        },
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to add menu item: ${e.toString()}',
        }
      };
    }
  }

  // Update Menu Item
  static Future<Map<String, dynamic>> updateMenuItem({
    required int menuId,
    required String name,
    required double price,
    required String description,
    required String emoji,
    required String category,
  }) async {
    try {
      final response = await ApiService.put(
        ApiConstants.menuItem(menuId),
        {
          'name': name,
          'price': price,
          'description': description,
          'emoji': emoji,
          'category': category,
        },
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to update menu item: ${e.toString()}',
        }
      };
    }
  }

  // Delete Menu Item (Soft Delete)
  static Future<Map<String, dynamic>> deleteMenuItem(int menuId) async {
    try {
      final response = await ApiService.delete(
        ApiConstants.menuItem(menuId),
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to delete menu item: ${e.toString()}',
        }
      };
    }
  }
}