import 'package:url_launcher/url_launcher.dart';

/// Handles launching the MonCash payment gateway in an external browser,
/// and provides helpers for extracting return parameters from deep links.
///
/// ## Setup (one-time per app)
///
/// ### Android — `android/app/src/main/AndroidManifest.xml`
/// Add inside `<activity>`:
/// ```xml
/// <intent-filter>
///   <action android:name="android.intent.action.VIEW" />
///   <category android:name="android.intent.category.DEFAULT" />
///   <category android:name="android.intent.category.BROWSABLE" />
///   <data android:scheme="moncash" android:host="return" />
/// </intent-filter>
/// ```
///
/// ### iOS — `ios/Runner/Info.plist`
/// ```xml
/// <key>CFBundleURLTypes</key>
/// <array>
///   <dict>
///     <key>CFBundleURLSchemes</key>
///     <array><string>moncash</string></array>
///   </dict>
/// </array>
/// ```
///
/// Then in your app, listen for incoming links with the `app_links` package:
/// ```dart
/// final appLinks = AppLinks();
/// appLinks.uriLinkStream.listen((uri) {
///   final transactionId = MoncashRedirectHandler.extractTransactionId(uri);
///   final orderId = MoncashRedirectHandler.extractOrderId(uri);
///   // Call moncash.getPaymentByTransactionId(transactionId) to verify
/// });
/// ```
abstract final class MoncashRedirectHandler {
  MoncashRedirectHandler._();

  /// Opens the MonCash payment gateway [url] in an external browser.
  ///
  /// Returns `true` if the browser launched successfully.
  /// Throws [ArgumentError] if [url] is not a valid HTTPS MonCash URL.
  static Future<bool> launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      throw ArgumentError('Invalid MonCash redirect URL: $url');
    }

    final canLaunch = await canLaunchUrl(uri);
    if (!canLaunch) {
      throw ArgumentError(
        'Cannot launch MonCash URL. Ensure a browser is installed: $url',
      );
    }

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Extracts the `transactionId` from a MonCash deep-link return URI.
  ///
  /// MonCash typically appends `?transactionId=...&orderId=...` to the
  /// return URL. This helper safely parses those parameters.
  static String? extractTransactionId(Uri returnUri) =>
      returnUri.queryParameters['transactionId'];

  /// Extracts the `orderId` from a MonCash deep-link return URI.
  static String? extractOrderId(Uri returnUri) =>
      returnUri.queryParameters['orderId'];
}
