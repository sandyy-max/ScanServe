import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';
  
  // Get stored token
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Get stored user type
  Future<String?> _getUserTypeFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userType');
  }

  // Save token and user type
  Future<void> _saveAuth(String token, String userType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('userType', userType);
  }

  // Clear auth data
  Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userType');
  }

  // Get user type
  Future<String?> getUserType() async {
    return await _getUserTypeFromStorage();
  }

  // Register Customer
  Future<Map<String, dynamic>> registerCustomer({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
    required String username,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'phoneNumber': phoneNumber,
          'username': username,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true && data['token'] != null) {
          await _saveAuth(data['token'], 'customer');
          return {
            'success': true,
            'message': data['message'] ?? 'Registration successful',
            'data': data['user'],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Registration failed',
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Registration failed',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Registration failed with status ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Register Hotel/Restaurant
  Future<Map<String, dynamic>> registerHotel({
    required String contact,
    required String panNumber,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/hotels/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contact': contact,
          'panNumber': panNumber,
          'password': password,
          'confirmPassword': password,
          'privacyPolicyAccepted': true,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true && data['token'] != null) {
          await _saveAuth(data['token'], 'restaurant');
          return {
            'success': true,
            'message': data['message'] ?? 'Registration successful',
            'data': data['hotel'],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Registration failed',
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Registration failed',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Registration failed with status ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Login Customer
  Future<Map<String, dynamic>> loginCustomer({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true && data['token'] != null) {
          await _saveAuth(data['token'], 'customer');
          return {
            'success': true,
            'message': data['message'] ?? 'Login successful',
            'data': data['user'],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Login failed',
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Login failed',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Login failed with status ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Login Hotel/Restaurant
  Future<Map<String, dynamic>> loginHotel({
    required String contact,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/hotels/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contact': contact,
          'password': password,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true && data['token'] != null) {
          await _saveAuth(data['token'], 'restaurant');
          return {
            'success': true,
            'message': data['message'] ?? 'Login successful',
            'data': data['hotel'],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Login failed',
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Login failed',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Login failed with status ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Get Profile
  Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await _getToken();
      final userType = await _getUserTypeFromStorage();
      
      if (token == null || userType == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final endpoint = userType == 'customer' 
          ? '$baseUrl/users/profile'
          : '$baseUrl/hotels/profile';

      final response = await http.get(
        Uri.parse(endpoint),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['user'] ?? data['hotel'],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch profile',
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch profile',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch profile with status ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // Get Order History
  Future<Map<String, dynamic>> getOrderHistory() async {
    try {
      final token = await _getToken();
      
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
          'data': [],
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/history'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['orders'] ?? data['data'] ?? [],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch orders',
          'data': [],
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch orders',
            'data': [],
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch orders with status ${response.statusCode}',
            'data': [],
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }

  // Get Payment History
  Future<Map<String, dynamic>> getPaymentHistory() async {
    try {
      final token = await _getToken();
      
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
          'data': [],
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/payments/history'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['payments'] ?? data['data'] ?? [],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch payments',
          'data': [],
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch payments',
            'data': [],
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch payments with status ${response.statusCode}',
            'data': [],
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }

  // Get Restaurant Orders
  Future<Map<String, dynamic>> getRestaurantOrders() async {
    try {
      final token = await _getToken();
      
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
          'data': [],
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['orders'] ?? data['data'] ?? [],
          };
        }
        
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch orders',
          'data': [],
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch orders',
            'data': [],
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch orders with status ${response.statusCode}',
            'data': [],
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }
}

