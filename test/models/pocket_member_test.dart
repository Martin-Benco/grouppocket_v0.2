import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grouppocket/models/pocket_member.dart';

void main() {
  group('PocketMember Model', () {
    test('fromMap creates PocketMember from Firestore data', () {
      final now = DateTime.now();
      final map = {
        'pocketId': 'pocket123',
        'userId': 'user123',
        'name': 'Test Member',
        'email': 'test@example.com',
        'role': 'admin',
        'iban': 'SK1200000000000000000000',
        'fullName': 'Test Full Name',
        'balance': -50.0,
        'joinedAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      };

      final member = PocketMember.fromMap(map, 'member123');

      expect(member.id, 'member123');
      expect(member.pocketId, 'pocket123');
      expect(member.userId, 'user123');
      expect(member.name, 'Test Member');
      expect(member.role, PocketMemberRole.admin);
      expect(member.balance, -50.0);
      expect(member.hasDebt, true);
      expect(member.isAdmin, true);
    });

    test('toMap converts PocketMember to Firestore data', () {
      final now = DateTime.now();
      final member = PocketMember(
        id: 'member123',
        pocketId: 'pocket123',
        userId: 'user123',
        name: 'Test Member',
        email: 'test@example.com',
        role: PocketMemberRole.member,
        balance: 100.0,
        joinedAt: now,
        updatedAt: now,
      );

      final map = member.toMap();

      expect(map['pocketId'], 'pocket123');
      expect(map['name'], 'Test Member');
      expect(map['role'], 'member');
      expect(map['balance'], 100.0);
    });

    test('hasDebt returns true for negative balance', () {
      final now = DateTime.now();
      final member = PocketMember(
        id: 'member123',
        pocketId: 'pocket123',
        name: 'Test',
        balance: -50.0,
        joinedAt: now,
        updatedAt: now,
      );

      expect(member.hasDebt, true);
    });

    test('isAdmin returns true for admin roles', () {
      final now = DateTime.now();
      final admin = PocketMember(
        id: 'member123',
        pocketId: 'pocket123',
        name: 'Admin',
        role: PocketMemberRole.admin,
        joinedAt: now,
        updatedAt: now,
      );

      expect(admin.isAdmin, true);
      expect(admin.isSchoolAdmin, false);
    });
  });
}

