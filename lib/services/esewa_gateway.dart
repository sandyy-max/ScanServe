import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_service.dart';

class EsewaGatewayConfig {
  static const gatewayHost = 'rc.esewa.com.np';
  static const gatewayPath = '/epay/main';
  // TODO: replace with production merchant code when going live.
  static const merchantCode = 'EPAYTEST';
  static const successUrl = 'https://scanserve.app/esewa-success';
  static const failureUrl = 'https://scanserve.app/esewa-failure';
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

    final launched = await launchUrl(esewaUri, mode: LaunchMode.externalApplication);
    if (!launched) {
      throw Exception('Unable to open eSewa at the moment.');
    }

    await _apiService.createPayment(
      orderId: orderId,
      amount: amount,
      paymentMethod: 'eSewa',
      status: 'pending',
      transactionId: null,
    );
  }
}

