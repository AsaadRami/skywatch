import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty', () => expect(Validators.email(''), isNotNull));
    test('rejects invalid', () => expect(Validators.email('nope'), isNotNull));
    test('accepts valid', () => expect(Validators.email('a@b.com'), isNull));
  });

  group('Validators.password', () {
    test('rejects empty', () => expect(Validators.password(''), isNotNull));
    test(
      'rejects short',
      () => expect(Validators.password('short'), isNotNull),
    );
    test('accepts >=8', () => expect(Validators.password('password1'), isNull));
  });

  group('Validators.confirmPassword', () {
    test(
      'rejects empty',
      () => expect(Validators.confirmPassword('', 'x'), isNotNull),
    );
    test(
      'rejects mismatch',
      () => expect(Validators.confirmPassword('a', 'b'), isNotNull),
    );
    test(
      'accepts match',
      () => expect(Validators.confirmPassword('x', 'x'), isNull),
    );
  });
}
