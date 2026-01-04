import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  contribution,
  obligation,
}

enum TransactionStatus {
  pending,
  confirmed,
  cancelled,
}

class PocketTransaction {
  final String id;
  final String pocketId;
  final String memberId;
  final TransactionType type;
  final double amount;
  final String? description;
  final String createdBy;
  final DateTime createdAt;
  final TransactionStatus status;
  final String? payMeLink;
  final bool feePayment;
  final String? payerUserId;

  PocketTransaction({
    required this.id,
    required this.pocketId,
    required this.memberId,
    required this.type,
    required this.amount,
    this.description,
    required this.createdBy,
    required this.createdAt,
    TransactionStatus? status,
    this.payMeLink,
    this.feePayment = false,
    this.payerUserId,
  }) : status = status ?? TransactionStatus.confirmed;

  // Convert from Firestore document
  factory PocketTransaction.fromMap(Map<String, dynamic> map, String id) {
    return PocketTransaction(
      id: id,
      pocketId: map['pocketId'] as String,
      memberId: map['memberId'] as String,
      type: _parseType(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      description: map['description'] as String?,
      createdBy: map['createdBy'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      status: _parseStatus(map['status'] as String?),
      payMeLink: map['payMeLink'] as String?,
      feePayment: map['feePayment'] as bool? ?? false,
      payerUserId: map['payerUserId'] as String?,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'pocketId': pocketId,
      'memberId': memberId,
      'type': type.name,
      'amount': amount,
      'description': description,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status.name,
      'payMeLink': payMeLink,
      'feePayment': feePayment,
      'payerUserId': payerUserId,
    };
  }

  static TransactionType _parseType(String type) {
    switch (type) {
      case 'contribution':
        return TransactionType.contribution;
      case 'obligation':
        return TransactionType.obligation;
      default:
        throw ArgumentError('Invalid transaction type: $type');
    }
  }

  static TransactionStatus _parseStatus(String? status) {
    switch (status) {
      case 'pending':
        return TransactionStatus.pending;
      case 'cancelled':
        return TransactionStatus.cancelled;
      case 'confirmed':
      default:
        return TransactionStatus.confirmed;
    }
  }

  PocketTransaction copyWith({
    String? id,
    String? pocketId,
    String? memberId,
    TransactionType? type,
    double? amount,
    String? description,
    String? createdBy,
    DateTime? createdAt,
    TransactionStatus? status,
    String? payMeLink,
    bool? feePayment,
    String? payerUserId,
  }) {
    return PocketTransaction(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      memberId: memberId ?? this.memberId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      payMeLink: payMeLink ?? this.payMeLink,
      feePayment: feePayment ?? this.feePayment,
      payerUserId: payerUserId ?? this.payerUserId,
    );
  }
}

