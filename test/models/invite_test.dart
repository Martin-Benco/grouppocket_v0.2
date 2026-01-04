import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grouppocket/models/invite.dart';

void main() {
  group('Invite Model', () {
    test('fromMap creates Invite from Firestore data', () {
      final now = DateTime.now();
      final futureDate = now.add(const Duration(days: 7));
      final map = {
        'pocketId': 'pocket123',
        'code': 'ABC123',
        'createdBy': 'user123',
        'expiresAt': Timestamp.fromDate(futureDate),
        'maxUses': 10,
        'usedCount': 3,
        'createdAt': Timestamp.fromDate(now),
      };

      final invite = Invite.fromMap(map, 'invite123');

      expect(invite.id, 'invite123');
      expect(invite.pocketId, 'pocket123');
      expect(invite.code, 'ABC123');
      expect(invite.maxUses, 10);
      expect(invite.usedCount, 3);
      expect(invite.isExpired, false);
      expect(invite.isMaxUsesReached, false);
      expect(invite.isValid, true);
    });

    test('toMap converts Invite to Firestore data', () {
      final now = DateTime.now();
      final invite = Invite(
        id: 'invite123',
        pocketId: 'pocket123',
        code: 'ABC123',
        createdBy: 'user123',
        maxUses: 10,
        usedCount: 3,
        createdAt: now,
      );

      final map = invite.toMap();

      expect(map['pocketId'], 'pocket123');
      expect(map['code'], 'ABC123');
      expect(map['maxUses'], 10);
      expect(map['usedCount'], 3);
    });

    test('isExpired returns true for expired invite', () {
      final now = DateTime.now();
      final pastDate = now.subtract(const Duration(days: 1));
      final invite = Invite(
        id: 'invite123',
        pocketId: 'pocket123',
        code: 'ABC123',
        createdBy: 'user123',
        expiresAt: pastDate,
        createdAt: now,
      );

      expect(invite.isExpired, true);
      expect(invite.isValid, false);
    });

    test('isMaxUsesReached returns true when limit reached', () {
      final now = DateTime.now();
      final invite = Invite(
        id: 'invite123',
        pocketId: 'pocket123',
        code: 'ABC123',
        createdBy: 'user123',
        maxUses: 10,
        usedCount: 10,
        createdAt: now,
      );

      expect(invite.isMaxUsesReached, true);
      expect(invite.isValid, false);
    });
  });
}

