import 'package:employee_management/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults to the local backend', () {
    expect(AppConfig.apiBaseUrl, 'http://localhost:8000/api');
  });

  test('uses the real API unless USE_FAKE_API is defined', () {
    expect(AppConfig.useFakeApi, isFalse);
  });
}
