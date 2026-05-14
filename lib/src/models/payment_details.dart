/// Details of a completed MonCash payment transaction.
class PaymentDetails {
  /// MonCash internal reference number.
  final String reference;

  /// The MonCash transaction ID.
  final String transactionId;

  /// The amount paid in HTG.
  final double cost;

  /// Human-readable status message (e.g., 'successful').
  final String message;

  /// The MonCash phone number of the payer.
  final String payer;

  final int status;
  final String path;

  const PaymentDetails({
    required this.reference,
    required this.transactionId,
    required this.cost,
    required this.message,
    required this.payer,
    required this.status,
    required this.path,
  });

  factory PaymentDetails.fromJson(Map<String, dynamic> json) {
    final p = json['payment'] as Map<String, dynamic>? ?? {};
    return PaymentDetails(
      reference: (p['reference'] as String?) ?? '',
      transactionId: (p['transaction_id'] as String?) ?? '',
      cost: (p['cost'] as num?)?.toDouble() ?? 0.0,
      message: (p['message'] as String?) ?? '',
      payer: (p['payer'] as String?) ?? '',
      status: (json['status'] as num?)?.toInt() ?? 200,
      path: (json['path'] as String?) ?? '',
    );
  }

  bool get isSuccessful => message.toLowerCase() == 'successful';

  @override
  String toString() =>
      'PaymentDetails(txId: $transactionId, cost: $cost HTG, payer: $payer, success: $isSuccessful)';
}
