import 'dart:convert';

import 'package:http/http.dart' as http;

import '../exceptions/moncash_exception.dart';
import '../models/moncash_environment.dart';

/// Internal HTTP service that calls the secure MonCash backend.
///
/// This class intentionally has NO fields for MonCash credentials.
/// It only sends the [projectKey] in the `X-Project-Key` header.
/// All credential management is handled on the secure Firebase backend.
class MoncashHttpService {
  final String projectKey;
  final MoncashEnvironment environment;
  final String baseUrl;
  final Duration timeout;

  /// The production URL of the hosted MonCash backend.
  /// Override via [MoncashClient.functionsBaseUrl] for self-hosting.
  static const String _defaultBaseUrl =
      'https://us-central1-moncash-platform.cloudfunctions.net';

  MoncashHttpService({
    required this.projectKey,
    required this.environment,
    String? baseUrl,
    this.timeout = const Duration(seconds: 30),
  }) : baseUrl = baseUrl ?? _defaultBaseUrl;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-Project-Key': projectKey,
        'X-Environment': environment.label,
      };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await http
          .post(
            _uri(path),
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);
      return _parse(res);
    } on MoncashException {
      rethrow;
    } catch (e) {
      throw MoncashNetworkException(
        'Network request failed. Check your connection.',
        cause: e,
      );
    }
  }

  Future<Map<String, dynamic>> get(String path) async {
    try {
      final res =
          await http.get(_uri(path), headers: _headers).timeout(timeout);
      return _parse(res);
    } on MoncashException {
      rethrow;
    } catch (e) {
      throw MoncashNetworkException(
        'Network request failed. Check your connection.',
        cause: e,
      );
    }
  }

  Map<String, dynamic> _parse(http.Response res) {
    late Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw MoncashApiException(
        'Invalid response from server. Please try again.',
        statusCode: res.statusCode,
      );
    }

    switch (res.statusCode) {
      case 200:
      case 201:
      case 202:
        return json;
      case 401:
        throw MoncashAuthException(
          (json['message'] as String?) ??
              'Invalid or revoked project key. '
                  'Check your key at https://moncash.dev/dashboard',
        );
      case 429:
        throw MoncashQuotaExceededException(
          plan: (json['plan'] as String?) ?? 'free',
          limit: (json['limit'] as num?)?.toInt() ?? 50,
          current: (json['current'] as num?)?.toInt() ?? 50,
          upgradeUrl:
              (json['upgradeUrl'] as String?) ?? 'https://moncash.dev/billing',
        );
      default:
        throw MoncashApiException(
          (json['message'] as String?) ??
              (json['error'] as String?) ??
              'Unexpected error (${res.statusCode}).',
          statusCode: res.statusCode,
          path: json['path'] as String?,
        );
    }
  }
}
