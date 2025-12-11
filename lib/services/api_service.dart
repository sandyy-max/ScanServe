import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'https://len-broodiest-zain.ngrok-free.dev/api';

  bool get _isUsingNgrok => baseUrl.contains('ngrok');

  Map<String, String> _getHeaders({String? token}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    
    if (_isUsingNgrok) {
      headers['ngrok-skip-browser-warning'] = 'true';
    }
    
    return headers;
  }
  
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<String?> _getUserTypeFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userType');
  }

  Future<void> _saveAuth(String token, String userType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('userType', userType);
  }

  Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userType');
  }

  Future<String?> getUserType() async {
    return await _getUserTypeFromStorage();
  }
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
        headers: _getHeaders(),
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

  Future<Map<String, dynamic>> registerHotel({
    required String restaurantName,
    required String contact,
    required String panNumber,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/hotels/register'),
        headers: _getHeaders(),
        body: jsonEncode({
          'restaurantName': restaurantName,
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

  Future<Map<String, dynamic>> loginCustomer({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/login'),
        headers: _getHeaders(),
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

  Future<Map<String, dynamic>> loginHotel({
    required String contact,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/hotels/login'),
        headers: _getHeaders(),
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
        headers: _getHeaders(token: token),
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
        headers: _getHeaders(token: token),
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
        headers: _getHeaders(token: token),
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
        headers: _getHeaders(token: token),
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

  Future<Map<String, dynamic>> createOrder({
    required String hotelId,
    required List<Map<String, dynamic>> items,
    String? customerName,
    String? customerPhone,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Please log in to place an order',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'hotelId': hotelId,
          'items': items,
          if (customerName != null && customerName.isNotEmpty)
            'customerName': customerName,
          if (customerPhone != null && customerPhone.isNotEmpty)
            'customerPhone': customerPhone,
        }),
      );

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 201 && data['success'] == true,
        'message': data['message'] ?? 'Order response received',
        'data': data['order'],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/orders/$orderId/status'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'status': status}),
      );

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'message': data['message'] ?? 'Status update received',
        'data': data['order'],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> cancelOrder(String orderId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Please log in to cancel orders',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/orders/$orderId'),
        headers: _getHeaders(token: token),
      );

      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'message': data['message'] ?? 'Order cancelled',
        'data': data['order'],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> getRestaurantMenu() async {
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
        Uri.parse('$baseUrl/menu/me'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['data'] ?? [],
          };
        }
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch menu items',
          'data': [],
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch menu items',
            'data': [],
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch menu items with status ${response.statusCode}',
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

  Future<Map<String, dynamic>> addMenuItem({
    required String name,
    required double price,
    String? description,
    bool available = true,
    String? imageUrl,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/menu'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'name': name,
          'price': price,
          'description': description,
          'available': available,
          if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': data['success'] == true,
          'message': data['message'] ?? 'Menu item created',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create menu item',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> updateMenuItem({
    required String itemId,
    String? name,
    String? description,
    double? price,
    bool? available,
    String? imageUrl,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/menu/$itemId'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          if (name != null) 'name': name,
          if (description != null) 'description': description,
          if (price != null) 'price': price,
          if (available != null) 'available': available,
          if (imageUrl != null) 'imageUrl': imageUrl,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': data['success'] == true,
          'message': data['message'] ?? 'Menu item updated',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update menu item',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> toggleMenuItemAvailability({
    required String itemId,
    required bool available,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/menu/$itemId/availability'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'available': available}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': data['success'] == true,
          'message': data['message'] ?? 'Availability updated',
          'data': data['data'],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update availability',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> deleteMenuItem(String itemId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/menu/$itemId'),
        headers: _getHeaders(token: token),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': data['success'] == true,
          'message': data['message'] ?? 'Menu item deleted',
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete menu item',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> getPublicMenu(String hotelId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/menu/$hotelId'),
        headers: _getHeaders(),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': data['success'] == true,
          'restaurant': data['restaurant'],
          'data': data['data'] ?? [],
        };
      }
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to fetch menu',
        'data': [],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }

  Future<Map<String, dynamic>> getRestaurantAnalytics() async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
          'data': {},
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/analytics'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {
            'success': true,
            'data': data['data'] ?? {},
          };
        }
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch analytics',
          'data': {},
        };
      } else {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to fetch analytics',
            'data': {},
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch analytics with status ${response.statusCode}',
            'data': {},
          };
        }
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
        'data': {},
      };
    }
  }

  Future<Map<String, dynamic>> getRestaurantPayments() async {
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
        Uri.parse('$baseUrl/payments/restaurant'),
        headers: _getHeaders(token: token),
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

  Future<Map<String, dynamic>> createPayment({
    required String orderId,
    required double amount,
    String paymentMethod = 'eSewa',
    String status = 'pending',
    String? transactionId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Not authenticated',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/payments'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'orderId': orderId,
          'amount': amount,
          'paymentMethod': paymentMethod,
          'transactionId': transactionId,
          'status': status,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': data['success'] == true,
          'message': data['message'] ?? 'Payment recorded',
          'data': data['payment'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create payment',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> verifyEsewaPayment({
    required String orderId,
    required String amount,
    required String refId,
    required String status,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/payments/verify-esewa').replace(queryParameters: {
          'oid': orderId,
          'amt': amount,
          'refId': refId,
          'status': status,
        }),
        headers: _getHeaders(),
      );

      final data = jsonDecode(response.body);
      return {
        'success': data['success'] == true,
        'message': data['message'] ?? 'Payment verification completed',
        'data': data['payment'],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}

