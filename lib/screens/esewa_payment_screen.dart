import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';

class EsewaPaymentScreen extends StatefulWidget {
  const EsewaPaymentScreen({super.key});

  @override
  State<EsewaPaymentScreen> createState() => _EsewaPaymentScreenState();
}

class _EsewaPaymentScreenState extends State<EsewaPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _orderIdController = TextEditingController();
  final _remarksController = TextEditingController();
  final _apiService = ApiService();
  bool _isProcessing = false;

  @override
  void dispose() {
    _amountController.dispose();
    _orderIdController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _handlePayment() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = double.parse(_amountController.text.trim());
    final orderId = _orderIdController.text.trim();
    final remarks = _remarksController.text.trim();

    setState(() => _isProcessing = true);

    try {
      final esewaUri = Uri.https(
        EsewaConfig.gatewayHost,
        EsewaConfig.gatewayPath,
        {
          'amt': amount.toStringAsFixed(2),
          'pdc': '0',
          'psc': '0',
          'txAmt': '0',
          'tAmt': amount.toStringAsFixed(2),
          'pid': orderId,
          'scd': EsewaConfig.merchantCode,
          'su': EsewaConfig.successUrl,
          'fu': EsewaConfig.failureUrl,
          if (remarks.isNotEmpty) 'remarks': remarks,
        },
      );

      if (!await launchUrl(esewaUri, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to open eSewa. Please try again later.'),
            ),
          );
        }
      } else {
        await _apiService.createPayment(
          orderId: orderId,
          amount: amount,
          transactionId: null,
          status: 'pending',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay via eSewa'),
        backgroundColor: const Color(0xFF4A0E1A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter payment details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (NPR)',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter amount';
                  }
                  final parsed = double.tryParse(value);
                  if (parsed == null || parsed <= 0) {
                    return 'Enter valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _orderIdController,
                decoration: const InputDecoration(
                  labelText: 'Order ID',
                  prefixIcon: Icon(Icons.receipt_long),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter order ID';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks (optional)',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _handlePayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A0E1A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Proceed to eSewa',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You will be redirected to the official eSewa gateway. After completing the payment, please return to the app.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EsewaConfig {
  static const gatewayHost = 'uat.esewa.com.np';
  static const gatewayPath = '/epay/main';
  // Replace with production merchant code before going live.
  static const merchantCode = 'EPAYTEST';
  static const successUrl = 'https://scanserve.app/esewa-success';
  static const failureUrl = 'https://scanserve.app/esewa-failure';
}

