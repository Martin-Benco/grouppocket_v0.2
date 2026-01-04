import 'package:cloud_firestore/cloud_firestore.dart';

class FeeConfig {
  final bool enabled;
  final double amountPerMember;
  final String currency;
  final String recipientUserId;
  final String recipientIban;
  final String paymentNoteTemplate;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  FeeConfig({
    required this.enabled,
    required this.amountPerMember,
    this.currency = 'EUR',
    required this.recipientUserId,
    required this.recipientIban,
    required this.paymentNoteTemplate,
    this.dueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FeeConfig.fromMap(Map<String, dynamic> map) {
    return FeeConfig(
      enabled: map['enabled'] as bool? ?? false,
      amountPerMember: (map['amountPerMember'] as num).toDouble(),
      currency: map['currency'] as String? ?? 'EUR',
      recipientUserId: map['recipientUserId'] as String,
      recipientIban: map['recipientIban'] as String,
      paymentNoteTemplate: map['paymentNoteTemplate'] as String,
      dueDate: map['dueDate'] != null
          ? (map['dueDate'] as Timestamp).toDate()
          : null,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'amountPerMember': amountPerMember,
      'currency': currency,
      'recipientUserId': recipientUserId,
      'recipientIban': recipientIban,
      'paymentNoteTemplate': paymentNoteTemplate,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  FeeConfig copyWith({
    bool? enabled,
    double? amountPerMember,
    String? currency,
    String? recipientUserId,
    String? recipientIban,
    String? paymentNoteTemplate,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FeeConfig(
      enabled: enabled ?? this.enabled,
      amountPerMember: amountPerMember ?? this.amountPerMember,
      currency: currency ?? this.currency,
      recipientUserId: recipientUserId ?? this.recipientUserId,
      recipientIban: recipientIban ?? this.recipientIban,
      paymentNoteTemplate: paymentNoteTemplate ?? this.paymentNoteTemplate,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String formatNote(String memberName) {
    return paymentNoteTemplate.replaceAll('{memberName}', memberName);
  }
}

enum FeePaymentStatus {
  unpaid,
  partial,
  paid,
}

