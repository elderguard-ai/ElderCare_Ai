import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/services/api_config.dart';

void main() {
  test('supports LAN hosts, explicit TLS ports and IPv6 literals', () {
    expect(ApiConfig.normalizeServerAddress(' 192.168.1.4 '), 'http://192.168.1.4:8000/api/v1');
    expect(ApiConfig.normalizeServerAddress('https://demo.test:443/api/v1/'), 'https://demo.test/api/v1');
    expect(ApiConfig.normalizeServerAddress('[::1]:9000'), 'http://[::1]:9000/api/v1');
    expect(ApiConfig.normalizeServerAddress('https://demo.test:8443'), 'https://demo.test:8443/api/v1');
  });

  test('rejects malformed ports, credentials and unrelated URL parts', () {
    for (final bad in [
      '',
      'ftp://example.org',
      'bad host',
      'host:0',
      'host:65536',
      'host:',
      'user:pwd@host',
      'host/path',
      'host?a',
      'host#x',
    ]) {
      expect(ApiConfig.normalizeServerAddress(bad), isNull, reason: bad);
    }
  });
}
