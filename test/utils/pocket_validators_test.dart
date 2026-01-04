import 'package:flutter_test/flutter_test.dart';
import 'package:grouppocket/utils/pocket_validators.dart';

void main() {
  group('PocketValidators', () {
    test('validateRequiredString returns error for null/empty', () {
      expect(PocketValidators.validateRequiredString(null, 'Field'), isNotNull);
      expect(PocketValidators.validateRequiredString('', 'Field'), isNotNull);
      expect(PocketValidators.validateRequiredString('   ', 'Field'), isNotNull);
      expect(PocketValidators.validateRequiredString('value', 'Field'), isNull);
    });

    test('validateStringLength returns error for invalid length', () {
      expect(PocketValidators.validateStringLength('ab', 3, 10, 'Field'), isNotNull);
      expect(PocketValidators.validateStringLength('a' * 11, 3, 10, 'Field'), isNotNull);
      expect(PocketValidators.validateStringLength('abc', 3, 10, 'Field'), isNull);
    });

    test('validateSchoolCode validates format', () {
      expect(PocketValidators.validateSchoolCode(null), isNotNull);
      expect(PocketValidators.validateSchoolCode('ABC'), isNotNull); // Too short
      expect(PocketValidators.validateSchoolCode('ABC12345'), isNull); // Valid
      expect(PocketValidators.validateSchoolCode('abc123'), isNotNull); // Lowercase
      expect(PocketValidators.validateSchoolCode('ABC-123'), isNotNull); // Invalid chars
    });

    test('validateEmail validates format', () {
      expect(PocketValidators.validateEmail(null), isNull); // Optional
      expect(PocketValidators.validateEmail('invalid'), isNotNull);
      expect(PocketValidators.validateEmail('test@example.com'), isNull);
      expect(PocketValidators.validateEmail('test@example'), isNotNull);
    });

    test('validateIban validates SK format', () {
      expect(PocketValidators.validateIban(null), isNull); // Optional
      expect(PocketValidators.validateIban('SK12'), isNotNull); // Too short
      expect(PocketValidators.validateIban('SK1200000000000000000000'), isNull); // Valid
      expect(PocketValidators.validateIban('CZ6508000000192000145399'), isNotNull); // Wrong country
    });

    test('validateAmount validates > 0', () {
      expect(PocketValidators.validateAmount(null), isNotNull);
      expect(PocketValidators.validateAmount(0), isNotNull);
      expect(PocketValidators.validateAmount(-10), isNotNull);
      expect(PocketValidators.validateAmount(10), isNull);
    });

    test('validateSchool returns errors for invalid data', () {
      final errors = PocketValidators.validateSchool(
        name: '',
        code: 'ABC',
        createdBy: '',
      );
      expect(errors, isNotNull);
      expect(errors!['name'], isNotNull);
      expect(errors['code'], isNotNull);
      expect(errors['createdBy'], isNotNull);
    });

    test('validatePocket returns errors for invalid data', () {
      final errors = PocketValidators.validatePocket(
        schoolId: '',
        title: '',
        createdBy: '',
        targetAmount: -10,
      );
      expect(errors, isNotNull);
      expect(errors!['schoolId'], isNotNull);
      expect(errors['title'], isNotNull);
      expect(errors['targetAmount'], isNotNull);
    });
  });
}

