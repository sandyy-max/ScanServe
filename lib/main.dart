import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/login_screen.dart';
import 'screens/payment_result_screen.dart';
import 'services/esewa_gateway.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScanServe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xFF5C1F2A),
        scaffoldBackgroundColor: const Color(0xFFFFF5F7),
        textTheme: GoogleFonts.poppinsTextTheme(),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF5C1F2A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        ),
      ),
      home: const LoginScreen(),
      onGenerateRoute: (settings) {
        // Handle deep links for payment callbacks
        if (settings.name != null && settings.name!.startsWith('scanserve://payment/')) {
          try {
            final uri = Uri.parse(settings.name!);
            final path = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
            final isSuccess = path == 'success';
            final orderId = uri.queryParameters['oid'] ?? '';
            final amount = uri.queryParameters['amt'] ?? '';
            final refId = uri.queryParameters['refId'] ?? '';
            
            // Verify payment in background (fire and forget)
            if (orderId.isNotEmpty && amount.isNotEmpty) {
              EsewaGateway.verifyPayment(
                orderId: orderId,
                amount: amount,
                refId: refId,
                status: isSuccess ? 'success' : 'failure',
              ).catchError((e) {
                // Silently handle errors
                print('Payment verification error: $e');
              });
            }
            
            return MaterialPageRoute(
              builder: (context) => PaymentResultScreen(
                isSuccess: isSuccess,
                message: isSuccess 
                  ? 'Your payment has been processed successfully!' 
                  : 'Payment could not be processed. Please try again.',
                transactionId: refId.isNotEmpty ? refId : null,
                amount: amount.isNotEmpty ? double.tryParse(amount) : null,
              ),
            );
          } catch (e) {
            // If there's an error parsing the deep link, just go to login
            return MaterialPageRoute(builder: (context) => const LoginScreen());
          }
        }
        // Return null for normal routes - Flutter will use 'home' property
        return null;
      },
    );
  }
}