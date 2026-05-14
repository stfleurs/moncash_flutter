/// Base class for all MonCash SDK exceptions.
sealed class MoncashException implements Exception {
  final String message;
  final int? statusCode;

  const MoncashException(this.message, {this.statusCode});

  @override
  String toString() => '$runtimeType($statusCode): $message';
}

/// Thrown when the MonCash API (via the secure backend) returns an error.
class MoncashApiException extends MoncashException {
  final String? path;

  const MoncashApiException(
    super.message, {
    super.statusCode,
    this.path,
  });
}

/// Thrown when the project's monthly API quota is exceeded.
///
/// Upgrade your plan at [upgradeUrl] to continue.
class MoncashQuotaExceededException extends MoncashException {
  /// The current billing plan (e.g. 'free', 'starter').
  final String plan;

  /// The monthly call limit for this plan.
  final int limit;

  /// How many calls have been used this month.
  final int current;

  /// URL to upgrade the plan on the developer portal.
  final String upgradeUrl;

  const MoncashQuotaExceededException({
    required this.plan,
    required this.limit,
    required this.current,
    required this.upgradeUrl,
  }) : super(
          'Monthly quota exceeded for plan "$plan" ($current/$limit calls used). '
          'Upgrade at $upgradeUrl',
          statusCode: 429,
        );
}

/// Thrown when the [projectKey] is invalid, revoked, or not found.
class MoncashAuthException extends MoncashException {
  const MoncashAuthException(super.message) : super(statusCode: 401);
}

/// Thrown on network-level failures (no internet, DNS, timeout).
class MoncashNetworkException extends MoncashException {
  final Object? cause;

  const MoncashNetworkException(super.message, {this.cause});

  @override
  String toString() => 'MoncashNetworkException: $message (cause: $cause)';
}
