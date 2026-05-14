/// The official Flutter SDK for MonCash — secure Haitian mobile payments.
///
/// Initialize with your [MoncashClient] using only a [projectKey] from the
/// MonCash developer portal. MonCash credentials (clientId, clientSecret)
/// are stored exclusively on the secure backend — never in your app.
library moncash_flutter;

// Client
export 'src/client/moncash_client.dart';

// Models
export 'src/models/moncash_environment.dart';
export 'src/models/payment_result.dart';
export 'src/models/payment_details.dart';
export 'src/models/transfer_result.dart';
export 'src/models/customer_status.dart';
export 'src/models/balance_result.dart';

// Exceptions
export 'src/exceptions/moncash_exception.dart';

// Redirect helper
export 'src/redirect/moncash_redirect_handler.dart';
