/// The prefunded account balance in HTG.
class BalanceResult {
  final double balance;

  /// Human-readable status message (e.g., 'successful').
  final String message;

  final int status;
  final String path;

  const BalanceResult({
    required this.balance,
    required this.message,
    required this.status,
    required this.path,
  });

  factory BalanceResult.fromJson(Map<String, dynamic> json) {
    final b = json['balance'] as Map<String, dynamic>? ?? {};
    return BalanceResult(
      balance: (b['balance'] as num?)?.toDouble() ?? 0.0,
      message: (b['message'] as String?) ?? '',
      status: (json['status'] as num?)?.toInt() ?? 200,
      path: (json['path'] as String?) ?? '',
    );
  }

  bool get isSuccessful => message.toLowerCase() == 'successful';

  /// Balance formatted as a HTG string (e.g., 'HTG 29,814,021.18').
  String get formatted =>
      'HTG ${balance.toStringAsFixed(2).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]},',
          )}';

  @override
  String toString() => 'BalanceResult($formatted, success: $isSuccessful)';
}
