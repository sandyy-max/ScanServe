import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'api_service.dart';

class EsewaGatewayConfig {
  static const gatewayHost = 'rc.esewa.com.np';
  static const gatewayPath = '/epay/main';
  static const merchantCode = 'EPAYTEST';
  
  // Get base URL from API service for ngrok compatibility
  static String get _baseUrl {
    // Extract base URL from API service (remove /api)
    final apiService = ApiService();
    final fullBaseUrl = apiService.baseUrl;
    // Remove /api from the end if present
    if (fullBaseUrl.endsWith('/api')) {
      return fullBaseUrl.substring(0, fullBaseUrl.length - 4);
    }
    return fullBaseUrl.replaceAll('/api', '');
  }
  
  static String get successUrl => 
    dotenv.env['ESEWA_SUCCESS_URL'] ?? '$_baseUrl/api/payments/verify-esewa?status=success';
  static String get failureUrl => 
    dotenv.env['ESEWA_FAILURE_URL'] ?? '$_baseUrl/api/payments/verify-esewa?status=failure';
}

class EsewaGateway {
  EsewaGateway._();

  static final ApiService _apiService = ApiService();

  static Future<void> launchPayment({
    required BuildContext context,
    required double amount,
    required String orderId,
    String? remarks,
  }) async {
    try {
      final normalizedAmount = amount.toStringAsFixed(2);
      
      // Create payment record first
      final paymentResponse = await _apiService.createPayment(
        orderId: orderId,
        amount: amount,
        paymentMethod: 'eSewa',
        status: 'pending',
        transactionId: null,
      );

      if (!paymentResponse['success']) {
        throw Exception(paymentResponse['message'] ?? 'Failed to initialize payment');
      }

      // Build eSewa payment URL with callback URLs
      final successUrl = EsewaGatewayConfig.successUrl + '&oid=$orderId&amt=$normalizedAmount';
      final failureUrl = EsewaGatewayConfig.failureUrl + '&oid=$orderId&amt=$normalizedAmount';
      
      final Uri esewaUri = Uri.https(
        EsewaGatewayConfig.gatewayHost,
        EsewaGatewayConfig.gatewayPath,
        {
          'amt': normalizedAmount,
          'pdc': '0',
          'psc': '0',
          'txAmt': '0',
          'tAmt': normalizedAmount,
          'pid': orderId,
          'scd': EsewaGatewayConfig.merchantCode,
          'su': successUrl,
          'fu': failureUrl,
          if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
        },
      );

      final launched = await launchUrl(esewaUri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Unable to open eSewa. Please make sure eSewa app is installed.');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      rethrow;
    }
  }

  // Verify payment after callback
  static Future<Map<String, dynamic>> verifyPayment({
    required String orderId,
    required String amount,
    required String refId,
    required String status,
  }) async {
    try {
      final response = await _apiService.verifyEsewaPayment(
        orderId: orderId,
        amount: amount,
        refId: refId,
        status: status,
      );
      return response;
    } catch (e) {
      return {
        'success': false,
        'message': 'Verification error: ${e.toString()}',
      };
    }
  }
}
