import 'package:cloud_firestore/cloud_firestore.dart';

enum PocketMemberRole {
  member,
  admin,
  schoolAdmin,
}

class PocketMember {
  final String id;
  final String pocketId;
  final String? userId;
  final String name;
  final String? email;
  final PocketMemberRole role;
  final String? iban;
  final String? fullName;
  final double balance;
  final DateTime joinedAt;
  final DateTime updatedAt;

  PocketMember({
    required this.id,
    required this.pocketId,
    this.userId,
    required this.name,
    this.email,
    PocketMemberRole? role,
    this.iban,
    this.fullName,
    this.balance = 0.0,
    required this.joinedAt,
    required this.updatedAt,
  }) : role = role ?? PocketMemberRole.member;

  // Convert from Firestore document
  factory PocketMember.fromMap(Map<String, dynamic> map, String id) {
    return PocketMember(
      id: id,
      pocketId: map['pocketId'] as String,
      userId: map['userId'] as String?,
      name: map['name'] as String,
      email: map['email'] as String?,
      role: _parseRole(map['role'] as String?),
      iban: map['iban'] as String?,
      fullName: map['fullName'] as String?,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      joinedAt: (map['joinedAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'pocketId': pocketId,
      'userId': userId,
      'name': name,
      'email': email,
      'role': role.name,
      'iban': iban,
      'fullName': fullName,
      'balance': balance,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static PocketMemberRole _parseRole(String? role) {
    switch (role) {
      case 'admin':
        return PocketMemberRole.admin;
      case 'school_admin':
        return PocketMemberRole.schoolAdmin;
      case 'member':
      default:
        return PocketMemberRole.member;
    }
  }

  bool get isAdmin => role == PocketMemberRole.admin || role == PocketMemberRole.schoolAdmin;
  bool get isSchoolAdmin => role == PocketMemberRole.schoolAdmin;
  bool get hasDebt => balance < 0;

  PocketMember copyWith({
    String? id,
    String? pocketId,
    String? userId,
    String? name,
    String? email,
    PocketMemberRole? role,
    String? iban,
    String? fullName,
    double? balance,
    DateTime? joinedAt,
    DateTime? updatedAt,
  }) {
    return PocketMember(
      id: id ?? this.id,
      pocketId: pocketId ?? this.pocketId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      iban: iban ?? this.iban,
      fullName: fullName ?? this.fullName,
      balance: balance ?? this.balance,
      joinedAt: joinedAt ?? this.joinedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

