/// Validation utilities for Pockets domain entities
class PocketValidators {
  /// Validates required string field
  static String? validateRequiredString(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName je povinné';
    }
    return null;
  }

  /// Validates string length
  static String? validateStringLength(String? value, int min, int max, String fieldName) {
    if (value == null) return null;
    if (value.length < min) {
      return '$fieldName musí mať najmenej $min znakov';
    }
    if (value.length > max) {
      return '$fieldName musí mať najviac $max znakov';
    }
    return null;
  }

  /// Validates school code format (6-10 alphanumeric uppercase)
  static String? validateSchoolCode(String? code) {
    if (code == null || code.isEmpty) {
      return 'Kód školy je povinný';
    }
    if (code.length < 6 || code.length > 10) {
      return 'Kód školy musí mať 6-10 znakov';
    }
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(code)) {
      return 'Kód školy môže obsahovať len veľké písmená a čísla';
    }
    return null;
  }

  /// Validates email format
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) return null; // Email is optional
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Neplatný formát e-mailu';
    }
    return null;
  }

  /// Validates IBAN format (SK format, 24 chars)
  static String? validateIban(String? iban) {
    if (iban == null || iban.isEmpty) return null; // IBAN is optional
    final cleaned = iban.replaceAll(' ', '').toUpperCase();
    if (!cleaned.startsWith('SK')) {
      return 'IBAN musí začínať na SK';
    }
    if (cleaned.length != 24) {
      return 'IBAN musí mať 24 znakov';
    }
    if (!RegExp(r'^SK[0-9]{22}$').hasMatch(cleaned)) {
      return 'Neplatný formát IBAN';
    }
    return null;
  }

  /// Validates amount (must be > 0)
  static String? validateAmount(double? amount) {
    if (amount == null) {
      return 'Suma je povinná';
    }
    if (amount <= 0) {
      return 'Suma musí byť väčšia ako 0';
    }
    return null;
  }

  /// Validates target amount (must be > 0 if set)
  static String? validateTargetAmount(double? amount) {
    if (amount == null) return null; // Target amount is optional
    if (amount <= 0) {
      return 'Cieľová suma musí byť väčšia ako 0';
    }
    return null;
  }

  /// Validates invite code format (6-10 alphanumeric)
  static String? validateInviteCode(String? code) {
    if (code == null || code.isEmpty) {
      return 'Kód pozvánky je povinný';
    }
    if (code.length < 6 || code.length > 10) {
      return 'Kód pozvánky musí mať 6-10 znakov';
    }
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(code.toUpperCase())) {
      return 'Kód pozvánky môže obsahovať len písmená a čísla';
    }
    return null;
  }

  /// Validates all required fields for School
  static Map<String, String>? validateSchool({
    required String? name,
    required String? code,
    required String? createdBy,
  }) {
    final errors = <String, String>{};
    
    final nameError = validateRequiredString(name, 'Názov školy');
    if (nameError != null) errors['name'] = nameError;
    
    final nameLengthError = validateStringLength(name, 1, 100, 'Názov školy');
    if (nameLengthError != null) errors['name'] = nameLengthError;
    
    final codeError = validateSchoolCode(code);
    if (codeError != null) errors['code'] = codeError;
    
    final createdByError = validateRequiredString(createdBy, 'Tvorca');
    if (createdByError != null) errors['createdBy'] = createdByError;
    
    return errors.isEmpty ? null : errors;
  }

  /// Validates all required fields for PocketData
  static Map<String, String>? validatePocket({
    required String? schoolId,
    required String? title,
    required String? createdBy,
    double? targetAmount,
  }) {
    final errors = <String, String>{};
    
    final schoolIdError = validateRequiredString(schoolId, 'Škola');
    if (schoolIdError != null) errors['schoolId'] = schoolIdError;
    
    final titleError = validateRequiredString(title, 'Názov pocketu');
    if (titleError != null) errors['title'] = titleError;
    
    final titleLengthError = validateStringLength(title, 1, 100, 'Názov pocketu');
    if (titleLengthError != null) errors['title'] = titleLengthError;
    
    final createdByError = validateRequiredString(createdBy, 'Tvorca');
    if (createdByError != null) errors['createdBy'] = createdByError;
    
    final targetAmountError = validateTargetAmount(targetAmount);
    if (targetAmountError != null) errors['targetAmount'] = targetAmountError;
    
    return errors.isEmpty ? null : errors;
  }

  /// Validates all required fields for PocketMember
  static Map<String, String>? validatePocketMember({
    required String? pocketId,
    required String? name,
    String? email,
    String? iban,
  }) {
    final errors = <String, String>{};
    
    final pocketIdError = validateRequiredString(pocketId, 'Pocket');
    if (pocketIdError != null) errors['pocketId'] = pocketIdError;
    
    final nameError = validateRequiredString(name, 'Meno');
    if (nameError != null) errors['name'] = nameError;
    
    final nameLengthError = validateStringLength(name, 1, 100, 'Meno');
    if (nameLengthError != null) errors['name'] = nameLengthError;
    
    final emailError = validateEmail(email);
    if (emailError != null) errors['email'] = emailError;
    
    final ibanError = validateIban(iban);
    if (ibanError != null) errors['iban'] = ibanError;
    
    return errors.isEmpty ? null : errors;
  }

  /// Validates all required fields for PocketTransaction
  static Map<String, String>? validateTransaction({
    required String? pocketId,
    required String? memberId,
    required double? amount,
    required String? createdBy,
  }) {
    final errors = <String, String>{};
    
    final pocketIdError = validateRequiredString(pocketId, 'Pocket');
    if (pocketIdError != null) errors['pocketId'] = pocketIdError;
    
    final memberIdError = validateRequiredString(memberId, 'Člen');
    if (memberIdError != null) errors['memberId'] = memberIdError;
    
    final amountError = validateAmount(amount);
    if (amountError != null) errors['amount'] = amountError;
    
    final createdByError = validateRequiredString(createdBy, 'Tvorca');
    if (createdByError != null) errors['createdBy'] = createdByError;
    
    return errors.isEmpty ? null : errors;
  }
}

