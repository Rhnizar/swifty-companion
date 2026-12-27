import 'package:flutter/foundation.dart';

/// Values from the `.env` file, passed with `--dart-define-from-file=.env`.
abstract final class AppConfig {
  static const clientId = String.fromEnvironment('FT_CLIENT_ID');
  static const clientSecret = String.fromEnvironment('FT_CLIENT_SECRET');
  static const _mobileRedirectUri = String.fromEnvironment('FT_REDIRECT_URI');

  /// Where 42 sends the user after signing in. Browsers can't open the app's
  /// own `swiftycompanion://` address, so the web version uses a page.
  static String get redirectUri =>
      kIsWeb ? '${Uri.base.origin}/callback.html' : _mobileRedirectUri;

  /// The 42 API doesn't accept calls from web pages, so on the web they go
  /// through Flutter's development server (see `web_dev_config.yaml`).
  static Uri get apiBase =>
      Uri.parse(kIsWeb ? Uri.base.origin : 'https://api.intra.42.fr');

  /// The profile pictures' server, forwarded on the web for the same reason.
  static Uri get photoBase =>
      Uri.parse(kIsWeb ? Uri.base.origin : 'https://cdn.intra.42.fr');
}
