/// The result of a successful payout (Transfert) operation.
class TransferResult {
  final String transactionId;
  final double amount;

  /// The recipient's MonCash phone number.
  final String receiver;

  /// Human-readable status message (e.g., 'successful').
  final String message;

  final String description;
  final int status;

  const TransferResult({
    required this.transactionId,
    required this.amount,
    required this.receiver,
    required this.message,
    required this.description,
    required this.status,
  });

  factory TransferResult.fromJson(Map<String, dynamic> json) {
    final t = json['transfer'] as Map<String, dynamic>? ?? {};
    return TransferResult(
      transactionId: (t['transaction_id'] as String?) ?? '',
      amount: (t['amount'] as num?)?.toDouble() ?? 0.0,
      receiver: (t['receiver'] as String?) ?? '',
      message: (t['message'] as String?) ?? '',
      description: (t['desc'] as String?) ?? '',
      status: (json['status'] as num?)?.toInt() ?? 200,
    );
  }

  bool get isSuccessful => message.toLowerCase() == 'successful';

  @override
  String toString() =>
      'TransferResult(txId: $transactionId, amount: $amount HTG → $receiver)';
}

/// The status of a previously initiated payout transaction.
class PayoutStatus {
  /// MonCash status string (e.g., 'successful').
  final String transactionStatus;
  final int status;
  final String path;

  const PayoutStatus({
    required this.transactionStatus,
    required this.status,
    required this.path,
  });

  factory PayoutStatus.fromJson(Map<String, dynamic> json) {
    return PayoutStatus(
      transactionStatus: (json['transStatus'] as String?) ?? '',
      status: (json['status'] as num?)?.toInt() ?? 200,
      path: (json['path'] as String?) ?? '',
    );
  }

  bool get isSuccessful => transactionStatus.toLowerCase() == 'successful';

  @override
  String toString() =>
      'PayoutStatus(status: $transactionStatus, code: $status)';
}
