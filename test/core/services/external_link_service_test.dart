import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/external_link_service.dart';

void main() {
  group('ExternalLinkService.normalizeAndValidate', () {
    test('accepts valid https URL', () {
      final uri = ExternalLinkService.normalizeAndValidate(
        'https://github.com/flutter/flutter',
      );
      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'github.com');
    });

    test('prepends https:// when scheme is missing', () {
      final uri = ExternalLinkService.normalizeAndValidate('github.com/t2mna');
      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'github.com');
    });

    test('rejects empty or invalid URLs', () {
      expect(ExternalLinkService.normalizeAndValidate(''), isNull);
      expect(ExternalLinkService.normalizeAndValidate('   '), isNull);
      expect(ExternalLinkService.normalizeAndValidate('not a url'), isNull);
    });

    test('rejects dangerous or unsupported schemes', () {
      expect(
        ExternalLinkService.normalizeAndValidate('javascript:alert(1)'),
        isNull,
      );
      expect(
        ExternalLinkService.normalizeAndValidate('data:text/html,hello'),
        isNull,
      );
      expect(
        ExternalLinkService.normalizeAndValidate('file:///etc/passwd'),
        isNull,
      );
    });
  });
}
