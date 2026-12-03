/// Compile-time configuration, set with `--dart-define`.
///
/// - `API_BASE_URL`: base URL of the API, e.g. `http://192.168.1.20:8000/api`.
///   Defaults to [defaultApiBaseUrl], where the local backend runs.
/// - `USE_FAKE_API`: `true` serves `assets/fixtures/employees.json` instead of
///   calling the backend.
class AppConfig {
  const AppConfig._();

  static const defaultApiBaseUrl = 'http://localhost:8000/api';

  static const _apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');
  static const useFakeApi = bool.fromEnvironment('USE_FAKE_API');

  static String get apiBaseUrl => _apiBaseUrlOverride.isNotEmpty
      ? _stripTrailingSlash(_apiBaseUrlOverride)
      : defaultApiBaseUrl;

  static String _stripTrailingSlash(String url) => url.endsWith('/')
      ? _stripTrailingSlash(url.substring(0, url.length - 1))
      : url;
}
