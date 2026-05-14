/// The MonCash registration and KYC status of a customer account.
class CustomerStatus {
  /// KYC verification tier (e.g., 'fullkyc', 'simplkyc').
  final String type;

  /// Status flags returned by MonCash (e.g., ['registered', 'active']).
  final List<String> statuses;

  final String mode;
  final int httpStatus;

  const CustomerStatus({
    required this.type,
    required this.statuses,
    required this.mode,
    required this.httpStatus,
  });

  factory CustomerStatus.fromJson(Map<String, dynamic> json) {
    final cs = json['customerStatus'] as Map<String, dynamic>? ?? {};
    final raw = cs['status'];
    final parsed = switch (raw) {
      List list => list.map((e) => e.toString()).toList(),
      String s => [s],
      _ => <String>[],
    };

    return CustomerStatus(
      type: (cs['type'] as String?) ?? '',
      statuses: parsed,
      mode: (json['mode'] as String?) ?? '',
      httpStatus: (json['status'] as num?)?.toInt() ?? 200,
    );
  }

  bool get isActive => statuses.contains('active');
  bool get isRegistered => statuses.contains('registered');
  bool get isFullKyc => type.toLowerCase() == 'fullkyc';

  @override
  String toString() =>
      'CustomerStatus(type: $type, statuses: $statuses, active: $isActive)';
}
