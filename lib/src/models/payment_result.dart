import '../models/moncash_environment.dart';

/// The result of a successful [MoncashClient.createPayment] call.
class PaymentResult {
  /// The short-lived MonCash payment token.
  final String paymentToken;

  /// The full redirect URL to open in the browser so the customer can pay.
  ///
  /// Pass this to [MoncashRedirectHandler.launch].
  final String redirectUrl;

  /// HTTP status returned by MonCash (202 on success).
  final int status;

  /// The environment mode ('sandbox' or 'live').
  final String mode;

  /// When the payment token expires.
  final DateTime? expiresAt;

  /// When the payment token was created.
  final DateTime? createdAt;

  const PaymentResult({
    required this.paymentToken,
    required this.redirectUrl,
    required this.status,
    required this.mode,
    this.expiresAt,
    this.createdAt,
  });

  factory PaymentResult.fromJson(
    Map<String, dynamic> json,
    MoncashEnvironment environment,
  ) {
    final token = json['payment_token'] as Map<String, dynamic>? ?? {};
    final tokenStr = (token['token'] as String?) ?? '';
    final redirectUrl =
        '${environment.gatewayBase}/Payment/Redirect?token=$tokenStr';

    return PaymentResult(
      paymentToken: tokenStr,
      redirectUrl: redirectUrl,
      status: (json['status'] as num?)?.toInt() ?? 202,
      mode: (json['mode'] as String?) ?? environment.label,
      expiresAt: _parseDate(token['expired'] as String?),
      createdAt: _parseDate(token['created'] as String?),
    );
  }

  static DateTime? _parseDate(String? raw) {
    if (raw == null) return null;
    // MonCash format: "2019-05-24 12:46:55:107" — strip trailing :ms
    return DateTime.tryParse(raw.replaceFirst(RegExp(r':\d{3}$'), ''));
  }

  @override
  String toString() =>
      'PaymentResult(token: $paymentToken, mode: $mode, expires: $expiresAt)';
}
