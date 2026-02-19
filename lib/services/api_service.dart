import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_constants.dart';

class ApiService {
  // Token management
  static const String _tokenKey = 'auth_token';
  static const String _userRoleKey = 'user_role';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _userDataKey = 'user_data';

  // Save auth data
  static Future<void> saveAuthData({
    required String token,
    required String role,
    required int userId,
    required String userName,
    Map<String, dynamic>? userData,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userRoleKey, role);
    await prefs.setInt(_userIdKey, userId);
    await prefs.setString(_userNameKey, userName);

    // Save full user data if provided
    if (userData != null) {
      await prefs.setString(_userDataKey, jsonEncode(userData));
    }
  }

  // Get full user data
  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userDataKey);
    if (userDataString != null) {
      return Map<String, dynamic>.from(jsonDecode(userDataString) as Map);
    }
    return null;
  }

  // Get token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Get user role
  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  // Get user ID
  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  // Get user name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  // Clear auth data (logout)
  static Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userDataKey);
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Get headers with token
  static Future<Map<String, String>> _getHeaders({bool includeToken = true}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };

    if (includeToken) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // POST request
  static Future<Map<String, dynamic>> post(
      String endpoint,
      Map<String, dynamic> body, {
        bool requiresAuth = false,
      }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final headers = await _getHeaders(includeToken: requiresAuth);

      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
      );

      return _handleResponse(response);
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Network error: ${e.toString()}',
        }
      };
    }
  }

  // GET request
  static Future<Map<String, dynamic>> get(
      String endpoint, {
        Map<String, String>? queryParams,
        bool requiresAuth = true,
      }) async {
    try {
      var url = Uri.parse('${ApiConstants.baseUrl}$endpoint');

      if (queryParams != null && queryParams.isNotEmpty) {
        url = url.replace(queryParameters: queryParams);
      }

      final headers = await _getHeaders(includeToken: requiresAuth);

      final response = await http.get(
        url,
        headers: headers,
      );

      return _handleResponse(response);
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Network error: ${e.toString()}',
        }
      };
    }
  }

  // PUT request
  static Future<Map<String, dynamic>> put(
      String endpoint,
      Map<String, dynamic> body, {
        bool requiresAuth = true,
      }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final headers = await _getHeaders(includeToken: requiresAuth);

      final response = await http.put(
        url,
        headers: headers,
        body: jsonEncode(body),
      );

      return _handleResponse(response);
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Network error: ${e.toString()}',
        }
      };
    }
  }

  // DELETE request
  static Future<Map<String, dynamic>> delete(
      String endpoint, {
        bool requiresAuth = true,
      }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final headers = await _getHeaders(includeToken: requiresAuth);

      final response = await http.delete(
        url,
        headers: headers,
      );

      return _handleResponse(response);
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Network error: ${e.toString()}',
        }
      };
    }
  }

  // Handle API response
  static Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      } else {
        return {
          'success': false,
          'error': data['error'] ?? {'message': 'Unknown error occurred'},
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': {
          'message': 'Failed to parse response: ${e.toString()}',
        }
      };
    }
  }
}