import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'api_service.dart';

class EsewaGatewayConfig {
  static const gatewayHost = 'rc.esewa.com.np';
  static const gatewayPath = '/epay/main';
  static const merchantCode = 'EPAYTEST';
  
  static String get successUrl => 
    dotenv.env['ESEWA_SUCCESS_URL'] ?? 'scanserve://payment/success';
  static String get failureUrl => 
    dotenv.env['ESEWA_FAILURE_URL'] ?? 'scanserve://payment/failure';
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
          'su': EsewaGatewayConfig.successUrl,
          'fu': EsewaGatewayConfig.failureUrl,
          if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
        },
      );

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
}

