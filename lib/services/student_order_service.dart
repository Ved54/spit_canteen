import 'dart:convert';
import 'api_service.dart';
import 'api_constants.dart';

class StudentOrderService {
  // Place a new order
  static Future<Map<String, dynamic>> placeOrder({
    required int menuItemId,
    required int quantity,
    required String deliveryDate,
    String timeSlot = '12:00-13:00', // Default time slot
  }) async {
    try {
      final response = await ApiService.post(
        ApiConstants.orders,
        {
          'menuItemId': menuItemId,
          'quantity': quantity,
          'deliveryDate': deliveryDate,
          'timeSlot': timeSlot,
        },
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {'message': 'Failed to place order: $e'},
      };
    }
  }

  // Place multiple orders (cart system)
  static Future<List<Map<String, dynamic>>> placeMultipleOrders({
    required List<Map<String, dynamic>> cartItems,
    required String deliveryDate,
    String timeSlot = '12:00-13:00',
  }) async {
    List<Map<String, dynamic>> results = [];

    for (var item in cartItems) {
      final result = await placeOrder(
        menuItemId: item['menuItemId'],
        quantity: item['quantity'],
        deliveryDate: deliveryDate,
        timeSlot: timeSlot,
      );
      results.add(result);
    }

    return results;
  }

  // Get student's orders with filters
  static Future<Map<String, dynamic>> getMyOrders({
    String? status,
    int page = 1,
    int limit = 100,
  }) async {
    try {
      String endpoint = ApiConstants.myOrders;

      // Build query parameters
      List<String> queryParams = [];
      if (status != null && status.isNotEmpty) {
        queryParams.add('status=$status');
      }
      queryParams.add('page=$page');
      queryParams.add('limit=$limit');

      if (queryParams.isNotEmpty) {
        endpoint += '?${queryParams.join('&')}';
      }

      print('📡 Fetching orders from: $endpoint');
      final response = await ApiService.get(
        endpoint,
        requiresAuth: true,
      );

      print('📦 Orders API Response: $response');

      if (response['success'] == true && response['data'] != null) {
        print('✅ Orders data received: ${response['data']['orders']?.length ?? 0} orders');
        if (response['data']['orders'] != null && (response['data']['orders'] as List).isNotEmpty) {
          print('📝 Sample order structure: ${response['data']['orders'][0]}');
        }
      }

      return response;
    } catch (e) {
      print('❌ Error fetching orders: $e');
      return {
        'success': false,
        'error': {'message': 'Failed to fetch orders: $e'},
      };
    }
  }

  // Get single order details
  static Future<Map<String, dynamic>> getSingleOrder(int orderId) async {
    try {
      final response = await ApiService.get(
        ApiConstants.singleOrder(orderId),
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {'message': 'Failed to fetch order details: $e'},
      };
    }
  }

  // Get upcoming orders (delivery date >= today AND status != delivered/completed)
  static Future<List<Map<String, dynamic>>> getUpcomingOrders() async {
    try {
      final response = await getMyOrders();

      if (response['success'] == true && response['data'] != null) {
        List<dynamic> orders = response['data']['orders'] ?? [];

        // Filter for upcoming orders
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);

        List<Map<String, dynamic>> upcomingOrders = orders
            .cast<Map<String, dynamic>>()
            .where((order) {
          try {
            // Parse delivery date
            String deliveryDateStr = order['delivery_date'] ?? order['deliveryDate'] ?? '';
            DateTime deliveryDate = DateTime.parse(deliveryDateStr);
            DateTime orderDate = DateTime(deliveryDate.year, deliveryDate.month, deliveryDate.day);

            // Get status
            String status = (order['status'] ?? '').toString().toLowerCase();

            // Include if:
            // 1. Delivery date is in the future, OR
            // 2. Delivery date is today AND status is NOT delivered/completed
            if (orderDate.isAfter(todayDate)) {
              return true;
            } else if (orderDate.isAtSameMomentAs(todayDate)) {
              return status != 'delivered' && status != 'completed';
            }
            return false;
          } catch (e) {
            print('Error filtering order: $e');
            return false;
          }
        }).toList();

        // Sort by delivery date (latest first)
        upcomingOrders.sort((a, b) {
          try {
            DateTime dateA = DateTime.parse(a['delivery_date'] ?? a['deliveryDate'] ?? '');
            DateTime dateB = DateTime.parse(b['delivery_date'] ?? b['deliveryDate'] ?? '');
            return dateB.compareTo(dateA); // Descending order
          } catch (e) {
            return 0;
          }
        });

        return upcomingOrders;
      }

      return [];
    } catch (e) {
      print('Error getting upcoming orders: $e');
      return [];
    }
  }

  // Get past orders (delivery date < today OR status is delivered/completed)
  static Future<List<Map<String, dynamic>>> getPastOrders() async {
    try {
      final response = await getMyOrders();

      if (response['success'] == true && response['data'] != null) {
        List<dynamic> orders = response['data']['orders'] ?? [];

        // Filter for past orders
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);

        List<Map<String, dynamic>> pastOrders = orders
            .cast<Map<String, dynamic>>()
            .where((order) {
          try {
            // Get status
            String status = (order['status'] ?? '').toString().toLowerCase();

            // If order is delivered or completed, always include it
            if (status == 'delivered' || status == 'completed') {
              return true;
            }

            // Otherwise, only include if delivery date is in the past
            String deliveryDateStr = order['delivery_date'] ?? order['deliveryDate'] ?? '';
            if (deliveryDateStr.isNotEmpty) {
              DateTime deliveryDate = DateTime.parse(deliveryDateStr);
              DateTime orderDate = DateTime(deliveryDate.year, deliveryDate.month, deliveryDate.day);
              return orderDate.isBefore(todayDate);
            }

            return false;
          } catch (e) {
            print('Error filtering order: $e');
            return false;
          }
        }).toList();

        // Sort by delivery date (latest first)
        pastOrders.sort((a, b) {
          try {
            DateTime dateA = DateTime.parse(a['delivery_date'] ?? a['deliveryDate'] ?? '');
            DateTime dateB = DateTime.parse(b['delivery_date'] ?? b['deliveryDate'] ?? '');
            return dateB.compareTo(dateA); // Descending order
          } catch (e) {
            return 0;
          }
        });

        print('📊 Past orders count: ${pastOrders.length}');
        return pastOrders;
      }

      return [];
    } catch (e) {
      print('Error getting past orders: $e');
      return [];
    }
  }

  // Get total completed orders count (delivered + completed status)
  static Future<int> getCompletedOrdersCount() async {
    try {
      final response = await getMyOrders();

      if (response['success'] == true && response['data'] != null) {
        List<dynamic> orders = response['data']['orders'] ?? [];

        // Count orders with delivered or completed status
        int count = orders.where((order) {
          String status = (order['status'] ?? '').toString().toLowerCase();
          return status == 'delivered' || status == 'completed';
        }).length;

        print('📊 Total completed orders count: $count');
        return count;
      }

      return 0;
    } catch (e) {
      print('Error getting completed orders count: $e');
      return 0;
    }
  }
}