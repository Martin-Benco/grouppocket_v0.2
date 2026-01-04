import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grouppocket/models/pocket_transaction.dart';

void main() {
  group('PocketTransaction Model', () {
    test('fromMap creates PocketTransaction from Firestore data', () {
      final now = DateTime.now();
      final map = {
        'pocketId': 'pocket123',
        'memberId': 'member123',
        'type': 'obligation',
        'amount': 50.0,
        'description': 'Test transaction',
        'createdBy': 'user123',
        'createdAt': Timestamp.fromDate(now),
        'status': 'confirmed',
        'payMeLink': 'https://payme.sk/?...',
      };

      final transaction = PocketTransaction.fromMap(map, 'tx123');

      expect(transaction.id, 'tx123');
      expect(transaction.pocketId, 'pocket123');
      expect(transaction.memberId, 'member123');
      expect(transaction.type, TransactionType.obligation);
      expect(transaction.amount, 50.0);
      expect(transaction.status, TransactionStatus.confirmed);
      expect(transaction.payMeLink, 'https://payme.sk/?...');
    });

    test('toMap converts PocketTransaction to Firestore data', () {
      final now = DateTime.now();
      final transaction = PocketTransaction(
        id: 'tx123',
        pocketId: 'pocket123',
        memberId: 'member123',
        type: TransactionType.contribution,
        amount: 100.0,
        description: 'Test',
        createdBy: 'user123',
        createdAt: now,
      );

      final map = transaction.toMap();

      expect(map['pocketId'], 'pocket123');
      expect(map['type'], 'contribution');
      expect(map['amount'], 100.0);
      expect(map['status'], 'confirmed');
    });

    test('parses transaction type correctly', () {
      final now = DateTime.now();
      final map = {
        'pocketId': 'pocket123',
        'memberId': 'member123',
        'type': 'contribution',
        'amount': 50.0,
        'createdBy': 'user123',
        'createdAt': Timestamp.fromDate(now),
      };

      final transaction = PocketTransaction.fromMap(map, 'tx123');
      expect(transaction.type, TransactionType.contribution);
    });
  });
}

