import 'api_service.dart';
import 'api_constants.dart';

class StudentMenuService {
  // Get all menu items (single vendor; public)
  static Future<Map<String, dynamic>> getAllMenuItems() async {
    try {
      final response = await ApiService.get(
        ApiConstants.menu,
        requiresAuth: false,
      );
      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {'message': 'Failed to fetch menu items: $e'},
      };
    }
  }

  // Normalize API response to a list of items
  static List<Map<String, dynamic>> _extractItems(Map<String, dynamic> response) {
    if (response['success'] == true && response['data'] != null) {
      final data = response['data'];
      if (data is List) {
        return data.cast<Map<String, dynamic>>();
      }
      if (data is Map<String, dynamic>) {
        // Common patterns: { items: [...] } or { menuItems: [...] }
        if (data['items'] is List) {
          return (data['items'] as List).cast<Map<String, dynamic>>();
        }
        if (data['menuItems'] is List) {
          return (data['menuItems'] as List).cast<Map<String, dynamic>>();
        }
        // If API ever returns a single object
        return [data];
      }
    }
    return [];
  }

  // Get raw items without filtering
  static Future<List<Map<String, dynamic>>> getAllItemsList() async {
    try {
      final resp = await getAllMenuItems();
      return _extractItems(resp);
    } catch (e) {
      print('Error getting items list: $e');
      return [];
    }
  }

  // Filter items by mealType and availability for the given date
  static Future<List<Map<String, dynamic>>> getMenuForDateAndMeal({
    required DateTime date,
    required String mealType, // 'breakfast' | 'lunch'
  }) async {
    try {
      final items = await getAllItemsList();
      if (items.isEmpty) return [];

      final normalizedMeal = mealType.toLowerCase();
      final weekdayOneBased = date.weekday; // 1 (Mon) .. 7 (Sun)

      bool isAvailableOnDay(Map<String, dynamic> item) {
        final isEveryday = (item['isEveryday'] == true) || (item['is_everyday'] == true);
        if (isEveryday) return true;

        final dynamic days = item['availableDays'] ?? item['available_days'];
        if (days is List) {
          final List<int> dayInts = days
              .where((d) => d is int)
              .cast<int>()
              .toList();
          // Database uses 1-based: Monday=1, Tuesday=2, ..., Sunday=7
          // This matches Dart's DateTime.weekday (1=Monday, 7=Sunday)
          return dayInts.contains(weekdayOneBased);
        }
        // If neither everyday nor specific days provided, treat as not available for safety
        return false;
      }

      return items.where((item) {
        final mt = (item['mealType'] ?? item['meal_type'] ?? '').toString().toLowerCase();
        if (mt != normalizedMeal) return false;
        return isAvailableOnDay(item);
      }).toList();
    } catch (e) {
      print('Error filtering menu for date/meal: $e');
      return [];
    }
  }
}