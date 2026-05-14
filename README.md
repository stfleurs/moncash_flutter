# moncash_flutter

The Stripe-like developer experience for MonCash. A secure, production-ready Flutter SDK for Haitian mobile payments.

## Why moncash_flutter?

Most MonCash integrations require you to store your `clientId` and `clientSecret` directly in your Flutter app or APK. This is **insecure** and exposes your business account to theft.

`moncash_flutter` uses a **zero-secret architecture**:
1. You store your credentials securely in our [Developer Portal](https://moncash.dev).
2. You initialize the SDK with a public `projectKey`.
3. All sensitive operations are proxied through a secure backend.

## Features

- ✅ **Secure**: No secrets in the app.
- ✅ **Complete**: Supports all 6 MonCash API operations.
- ✅ **Modern**: Type-safe, null-safe, and fully documented.
- ✅ **Fast**: Built-in token caching and refresh logic.
- ✅ **Cross-Platform**: Android and iOS support.

## Getting Started

### 1. Get your Project Key
Sign up at [moncash.dev](https://moncash.dev), create a project, and add your MonCash Business credentials.

### 2. Install the package
```yaml
dependencies:
  moncash_flutter: ^0.1.0
```

### 3. Initialize
```dart
import 'package:moncash_flutter/moncash_flutter.dart';

final moncash = MoncashClient(
  projectKey: 'pk_live_xxxxxxxxxxxx',
  environment: MoncashEnvironment.live,
);
```

### 4. Create a Payment
```dart
final payment = await moncash.createPayment(
  amount: 500,
  orderId: 'ORDER_123',
);

// Launch the payment gateway
await MoncashRedirectHandler.launch(payment.redirectUrl);
```

## Setup (Deep Links)

To handle the return from MonCash to your app, you must configure deep links.

### Android
Add to `AndroidManifest.xml`:
```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="moncash" android:host="return" />
</intent-filter>
```

### iOS
Add to `Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array><string>moncash</string></array>
  </dict>
</array>
```

## License
MIT
