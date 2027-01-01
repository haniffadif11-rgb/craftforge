import 'package:craftforge_bedrock/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthService validation', () {
    test('accepts valid @gmail.com addresses only', () {
      expect(AuthService.isValidGmail('player@gmail.com'), isTrue);
      expect(AuthService.isValidGmail('Anip.Dev+1@GMAIL.COM'), isTrue);
      expect(AuthService.isValidGmail('user@yahoo.com'), isFalse);
      expect(AuthService.isValidGmail('user@outlook.com'), isFalse);
      expect(AuthService.isValidGmail('not-an-email'), isFalse);
      expect(AuthService.isValidGmail(''), isFalse);
    });

    test('generates unique PKCE S256 verifier, challenge, and state', () {
      final a = PkcePair.generate();
      final b = PkcePair.generate();

      expect(a.verifier.length, greaterThanOrEqualTo(43));
      expect(a.challenge.length, greaterThanOrEqualTo(43));
      expect(a.state.length, greaterThanOrEqualTo(20));
      expect(a.verifier, isNot(equals(a.challenge)));
      expect(a.verifier, isNot(equals(b.verifier)));
      expect(a.state, isNot(equals(b.state)));
    });
  });
}
