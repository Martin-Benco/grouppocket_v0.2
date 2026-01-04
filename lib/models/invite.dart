import 'package:cloud_firestore/cloud_firestore.dart';

class Invite {
  final String id;
  final String pocketId;
  final String code;
  final String createdBy;
  final DateTime? expiresAt;
  final int? maxUses;
  final int usedCount;
  final DateTime createdAt;

  Invite({
    required this.id,
    required this.pocketId,
    required this.code,
    required this.createdBy,
    this.expiresAt,
    this.maxUses,
    this.usedCount = 0,
    required this.createdAt,
  });

  // Convert from Firestore document
  factory Invite.fromMap(Map<String, dynamic> map, String id) {
    return Invite(
      id: id,
      pocketId: map['pocketId'] as String,
      code: map['code'] as String,
      createdBy: map['createdBy'] as String,
      expiresAt: map['expiresAt'] != null
          ? (map['expiresAt'] as Timestamp).toDate()
          : null,
      maxUses: map['maxUses'] as int?,
      usedCount: map['usedCount'] as int? ?? 0,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'pocketId': pocketId,
      'code': code,
      'createdBy': createdBy,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'maxUses': maxUses,
      'usedCount': usedCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  bool get isExpired {
    if (expiresAt == null) return false;
    return expiresAt!.isBefore(DateTime.now());
  }

  bool get isMaxUsesReached {
    if (maxUses == null) return false;
    return usedCount >= maxUses!;
  }

  bool get isValid => !isExpired && !isMaxUsesReached;

  Invite copyWith({
    String? id,
    String? pocketId,
    String? code,
    String? createdBy,
    DateTime? expiresAt,
    int? maxUses,
    int? usedCount,
    DateTime? createdAt,
  }) {
    return Invite(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      code: code ?? this.code,
      createdBy: createdBy ?? this.createdBy,
      expiresAt: expiresAt ?? this.expiresAt,
      maxUses: maxUses ?? this.maxUses,
      usedCount: usedCount ?? this.usedCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

