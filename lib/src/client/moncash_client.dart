import '../exceptions/moncash_exception.dart';
import '../models/balance_result.dart';
import '../models/customer_status.dart';
import '../models/moncash_environment.dart';
import '../models/payment_details.dart';
import '../models/payment_result.dart';
import '../models/transfer_result.dart';
import '../services/moncash_http_service.dart';

/// The main entry point for the MonCash Flutter SDK.
///
/// Initialize once, typically in your app startup or payment screen:
///
/// ```dart
/// final moncash = MoncashClient(
///   projectKey: 'pk_live_xxxxxxxxxxxx',
///   environment: MoncashEnvironment.live,
/// );
/// ```
///
/// ## Security
/// The [projectKey] is a **public** key safe to embed in your app.
/// Your MonCash `clientId` and `clientSecret` are stored exclusively on
/// the secure backend — this SDK has no API surface for them.
class MoncashClient {
  /// Your project key from https://moncash.dev/dashboard
  final String projectKey;

  /// The MonCash API environment to target.
  final MoncashEnvironment environment;

  late final MoncashHttpService _http;

  MoncashClient({
    required this.projectKey,
    this.environment = MoncashEnvironment.sandbox,

    /// Override the backend URL for self-hosting or local testing.
    /// Defaults to the hosted MonCash platform backend.
    String? functionsBaseUrl,

    /// Request timeout. Defaults to 30 seconds.
    Duration timeout = const Duration(seconds: 30),
  }) {
    assert(projectKey.isNotEmpty, 'projectKey must not be empty.');
    assert(
      projectKey.startsWith('pk_live_') ||
          projectKey.startsWith('pk_sandbox_'),
      'projectKey must start with "pk_live_" or "pk_sandbox_". '
      'Get your key at https://moncash.dev/dashboard',
    );

    _http = MoncashHttpService(
      projectKey: projectKey,
      environment: environment,
      baseUrl: functionsBaseUrl,
      timeout: timeout,
    );
  }

  // ──────────────────────────────────────────────────────────────
  // PAYMENTS
  // ──────────────────────────────────────────────────────────────

  /// Creates a MonCash payment session.
  ///
  /// Returns a [PaymentResult] with a [PaymentResult.redirectUrl] to open
  /// in the customer's browser via [MoncashRedirectHandler.launch].
  ///
  /// [orderId] must be unique per transaction. Store it to later call
  /// [getPaymentByOrderId] after redirect.
  ///
  /// Throws [MoncashQuotaExceededException] if the plan limit is exceeded.
  /// Throws [MoncashApiException] on MonCash API errors.
  Future<PaymentResult> createPayment({
    required double amount,
    required String orderId,
  }) async {
    assert(amount > 0, 'amount must be greater than zero.');
    assert(orderId.isNotEmpty, 'orderId must not be empty.');

    final json = await _http.post(
      '/moncash-createPayment',
      body: {'amount': amount, 'orderId': orderId},
    );
    return PaymentResult.fromJson(json, environment);
  }

  /// Retrieves completed payment details by [transactionId].
  ///
  /// Call this after the customer is redirected back to your app.
  Future<PaymentDetails> getPaymentByTransactionId(
    String transactionId,
  ) async {
    assert(transactionId.isNotEmpty, 'transactionId must not be empty.');
    final json = await _http.post(
      '/moncash-getPaymentByTransactionId',
      body: {'transactionId': transactionId},
    );
    return PaymentDetails.fromJson(json);
  }

  /// Retrieves completed payment details by [orderId].
  ///
  /// Use this when you have the orderId but not the transactionId.
  Future<PaymentDetails> getPaymentByOrderId(String orderId) async {
    assert(orderId.isNotEmpty, 'orderId must not be empty.');
    final json = await _http.post(
      '/moncash-getPaymentByOrderId',
      body: {'orderId': orderId},
    );
    return PaymentDetails.fromJson(json);
  }

  // ──────────────────────────────────────────────────────────────
  // CUSTOMER
  // ──────────────────────────────────────────────────────────────

  /// Checks the MonCash registration and KYC status of a customer.
  ///
  /// [account] is the customer's MonCash phone number (e.g., '50937007294').
  Future<CustomerStatus> checkCustomerStatus(String account) async {
    assert(account.isNotEmpty, 'account must not be empty.');
    final json = await _http.post(
      '/moncash-checkCustomerStatus',
      body: {'account': account},
    );
    return CustomerStatus.fromJson(json);
  }

  // ──────────────────────────────────────────────────────────────
  // PAYOUTS  (requires prefunded MonCash business account)
  // ──────────────────────────────────────────────────────────────

  /// Sends a payout to a MonCash account.
  ///
  /// - [receiver]: recipient's MonCash phone number.
  /// - [amount]: amount in HTG (must be > 0).
  /// - [description]: human-readable description of the transfer.
  /// - [reference]: **unique** identifier for this transaction.
  ///   Use it later with [getPayoutStatus].
  Future<TransferResult> payout({
    required String receiver,
    required double amount,
    required String description,
    required String reference,
  }) async {
    assert(receiver.isNotEmpty, 'receiver must not be empty.');
    assert(amount > 0, 'amount must be greater than zero.');
    assert(reference.isNotEmpty, 'reference must not be empty.');

    final json = await _http.post(
      '/moncash-payout',
      body: {
        'receiver': receiver,
        'amount': amount,
        'desc': description,
        'reference': reference,
      },
    );
    return TransferResult.fromJson(json);
  }

  /// Checks the status of a previously initiated payout.
  ///
  /// [reference] is the unique reference you provided when calling [payout].
  Future<PayoutStatus> getPayoutStatus(String reference) async {
    assert(reference.isNotEmpty, 'reference must not be empty.');
    final json = await _http.post(
      '/moncash-getPayoutStatus',
      body: {'reference': reference},
    );
    return PayoutStatus.fromJson(json);
  }

  // ──────────────────────────────────────────────────────────────
  // BALANCE
  // ──────────────────────────────────────────────────────────────

  /// Returns the current prefunded account balance in HTG.
  Future<BalanceResult> getBalance() async {
    final json = await _http.get('/moncash-getBalance');
    return BalanceResult.fromJson(json);
  }
}
