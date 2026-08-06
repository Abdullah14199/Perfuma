import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/config/app_secrets.dart';
import '../../../../core/constants/app_colors.dart';

/// Opens Paymob's hosted card page. Pops with `true` when the transaction
/// callback reports success, `false` on failure, `null` if the user backs out.
class PaymobPaymentPage extends StatefulWidget {
  final String paymentUrl;
  const PaymobPaymentPage({super.key, required this.paymentUrl});

  @override
  State<PaymobPaymentPage> createState() => _PaymobPaymentPageState();
}

class _PaymobPaymentPageState extends State<PaymobPaymentPage> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onPageStarted: _checkForResult,
          onNavigationRequest: (request) {
            _checkForResult(request.url);
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  // After payment Paymob redirects to a callback URL carrying the result in
  // query params: success=true/false, signed with an HMAC-SHA512 over the
  // transaction fields. With the HMAC secret configured, a forged redirect
  // with success=true but a bad signature is rejected.
  void _checkForResult(String url) {
    if (_finished) return;
    final uri = Uri.tryParse(url);
    final params = uri?.queryParameters;
    final success = params?['success'];
    if (success == null || params == null) return;
    _finished = true;
    final verified = success == 'true' && _hmacValid(params);
    Navigator.of(context).pop(verified);
  }

  // Paymob computes HMAC-SHA512 over these fields concatenated in exactly
  // this (lexicographic) order.
  static const _hmacFields = [
    'amount_cents',
    'created_at',
    'currency',
    'error_occured',
    'has_parent_transaction',
    'id',
    'integration_id',
    'is_3d_secure',
    'is_auth',
    'is_capture',
    'is_refunded',
    'is_standalone_payment',
    'is_voided',
    'order',
    'owner',
    'pending',
    'source_data.pan',
    'source_data.sub_type',
    'source_data.type',
    'success',
  ];

  bool _hmacValid(Map<String, String> params) {
    // No secret configured → fall back to trusting the redirect (test mode).
    if (paymobHmacSecret.isEmpty) return true;
    final received = params['hmac'];
    if (received == null || received.isEmpty) return false;
    final message = _hmacFields.map((f) => params[f] ?? '').join();
    final digest = Hmac(sha512, utf8.encode(paymobHmacSecret))
        .convert(utf8.encode(message))
        .toString();
    return digest == received.toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Card Payment'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
        ],
      ),
    );
  }
}
