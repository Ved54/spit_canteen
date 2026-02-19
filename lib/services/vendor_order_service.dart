import '../services/api_constants.dart';
import '../services/api_service.dart';

class VendorOrderService {
  // Get Today's Orders with optional status filter
  static Future<Map<String, dynamic>> getTodayOrders({String? status}) async {
    try {
      Map<String, String>? queryParams;

      if (status != null && status.isNotEmpty) {
        queryParams = {'status': status};
      }

      final response = await ApiService.get(
        ApiConstants.vendorOrdersToday,
        queryParams: queryParams,
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to fetch orders: ${e.toString()}',
        }
      };
    }
  }

  // Get Orders by Date
  static Future<Map<String, dynamic>> getOrdersByDate({
    required String date, // Format: YYYY-MM-DD
    String? status,
  }) async {
    try {
      Map<String, String> queryParams = {'date': date};

      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }

      final response = await ApiService.get(
        ApiConstants.vendorOrdersToday,
        queryParams: queryParams,
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to fetch orders: ${e.toString()}',
        }
      };
    }
  }

  // Get Order History
  static Future<Map<String, dynamic>> getOrderHistory({
    String? startDate,
    String? endDate,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      Map<String, String> queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (startDate != null && startDate.isNotEmpty) {
        queryParams['startDate'] = startDate;
      }

      if (endDate != null && endDate.isNotEmpty) {
        queryParams['endDate'] = endDate;
      }

      final response = await ApiService.get(
        ApiConstants.vendorOrdersHistory,
        queryParams: queryParams,
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to fetch order history: ${e.toString()}',
        }
      };
    }
  }

  // Update Order Status
  static Future<Map<String, dynamic>> updateOrderStatus({
    required int orderId,
    required String status, // 'prepared', 'delivered', 'completed'
  }) async {
    try {
      final response = await ApiService.put(
        ApiConstants.updateOrderStatus(orderId),
        {
          'status': status,
        },
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to update order status: ${e.toString()}',
        }
      };
    }
  }
}