import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grouppocket/models/pocket_data.dart';

void main() {
  group('PocketData Model', () {
    test('fromMap creates PocketData from Firestore data', () {
      final now = DateTime.now();
      final map = {
        'schoolId': 'school123',
        'title': 'Test Pocket',
        'description': 'Test description',
        'targetAmount': 1000.0,
        'currency': 'EUR',
        'status': 'active',
        'createdBy': 'user123',
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
        'settings': {
          'allowContributions': true,
          'allowObligations': true,
          'autoGeneratePayMe': true,
        },
      };

      final pocket = PocketData.fromMap(map, 'pocket123');

      expect(pocket.id, 'pocket123');
      expect(pocket.schoolId, 'school123');
      expect(pocket.title, 'Test Pocket');
      expect(pocket.description, 'Test description');
      expect(pocket.targetAmount, 1000.0);
      expect(pocket.currency, 'EUR');
      expect(pocket.status, PocketStatus.active);
      expect(pocket.settings.allowContributions, true);
    });

    test('toMap converts PocketData to Firestore data', () {
      final now = DateTime.now();
      final pocket = PocketData(
        id: 'pocket123',
        schoolId: 'school123',
        title: 'Test Pocket',
        description: 'Test description',
        targetAmount: 1000.0,
        currency: 'EUR',
        status: PocketStatus.active,
        createdBy: 'user123',
        createdAt: now,
        updatedAt: now,
      );

      final map = pocket.toMap();

      expect(map['schoolId'], 'school123');
      expect(map['title'], 'Test Pocket');
      expect(map['status'], 'active');
      expect(map['currency'], 'EUR');
    });

    test('parses status correctly', () {
      final now = DateTime.now();
      final map = {
        'schoolId': 'school123',
        'title': 'Test',
        'createdBy': 'user123',
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
        'status': 'archived',
      };

      final pocket = PocketData.fromMap(map, 'pocket123');
      expect(pocket.status, PocketStatus.archived);
    });
  });
}

