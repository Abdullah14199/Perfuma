import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_secrets.dart';

/// Paymob "Accept" hosted-checkout flow:
///   1. Authenticate with the API key → auth token
///   2. Register the order → Paymob order id
///   3. Request a payment key for that order → payment token
/// The card form itself is Paymob's hosted iframe page — card details never
/// touch this app, which keeps it PCI-compliant.
class PaymobService {
  static const _base = 'https://accept.paymob.com/api';

  static bool get isConfigured =>
      paymobApiKey.isNotEmpty &&
      paymobIntegrationId.isNotEmpty &&
      paymobIframeId.isNotEmpty;

  /// Returns the hosted checkout URL to open in a WebView,
  /// or throws [PaymobException] with a readable message.
  Future<String> getPaymentUrl({
    required double amountEgp,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
  }) async {
    final amountCents = (amountEgp * 100).round();

    // 1 — auth token
    final authToken = await _post('/auth/tokens', {'api_key': paymobApiKey},
        pick: 'token', step: 'authentication');

    // 2 — register order
    final orderId = await _post(
        '/ecommerce/orders',
        {
          'auth_token': authToken,
          'delivery_needed': 'false',
          'amount_cents': '$amountCents',
          'currency': 'EGP',
          'items': [],
        },
        pick: 'id',
        step: 'order registration');

    // 3 — payment key
    final names = customerName.trim().split(RegExp(r'\s+'));
    final paymentToken = await _post(
        '/acceptance/payment_keys',
        {
          'auth_token': authToken,
          'amount_cents': '$amountCents',
          'expiration': 3600,
          'order_id': '$orderId',
          'billing_data': {
            'first_name': names.first,
            'last_name': names.length > 1 ? names.sublist(1).join(' ') : 'NA',
            'email': customerEmail.isNotEmpty
                ? customerEmail
                : 'customer@perfuma.app',
            'phone_number': customerPhone,
            'apartment': 'NA',
            'floor': 'NA',
            'street': 'NA',
            'building': 'NA',
            'shipping_method': 'NA',
            'postal_code': 'NA',
            'city': 'NA',
            'country': 'EG',
            'state': 'NA',
          },
          'currency': 'EGP',
          'integration_id': int.tryParse(paymobIntegrationId) ?? 0,
        },
        pick: 'token',
        step: 'payment key');

    return '$_base/acceptance/iframes/$paymobIframeId?payment_token=$paymentToken';
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body,
      {required String pick, required String step}) async {
    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('$_base$path'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw PaymobException('Connection failed during $step. Check internet.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw PaymobException('Paymob $step failed (${res.statusCode}).');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final value = data[pick];
    if (value == null) {
      throw PaymobException('Paymob $step returned no $pick.');
    }
    return value;
  }
}

class PaymobException implements Exception {
  final String message;
  PaymobException(this.message);
  @override
  String toString() => message;
}
