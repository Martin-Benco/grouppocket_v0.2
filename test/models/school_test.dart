import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grouppocket/models/school.dart';

void main() {
  group('School Model', () {
    test('fromMap creates School from Firestore data', () {
      final now = DateTime.now();
      final map = {
        'name': 'Test School',
        'code': 'TEST001',
        'createdBy': 'user123',
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
        'settings': {
          'allowPublicJoin': true,
          'requireApproval': false,
        },
      };

      final school = School.fromMap(map, 'school123');

      expect(school.id, 'school123');
      expect(school.name, 'Test School');
      expect(school.code, 'TEST001');
      expect(school.createdBy, 'user123');
      expect(school.settings.allowPublicJoin, true);
      expect(school.settings.requireApproval, false);
    });

    test('toMap converts School to Firestore data', () {
      final now = DateTime.now();
      final school = School(
        id: 'school123',
        name: 'Test School',
        code: 'TEST001',
        createdBy: 'user123',
        createdAt: now,
        updatedAt: now,
      );

      final map = school.toMap();

      expect(map['name'], 'Test School');
      expect(map['code'], 'TEST001');
      expect(map['createdBy'], 'user123');
      expect(map['settings']['allowPublicJoin'], true);
      expect(map['settings']['requireApproval'], false);
    });

    test('copyWith creates modified copy', () {
      final now = DateTime.now();
      final school = School(
        id: 'school123',
        name: 'Test School',
        code: 'TEST001',
        createdBy: 'user123',
        createdAt: now,
        updatedAt: now,
      );

      final updated = school.copyWith(name: 'Updated School');

      expect(updated.id, 'school123');
      expect(updated.name, 'Updated School');
      expect(updated.code, 'TEST001');
      expect(school.name, 'Test School'); // Original unchanged
    });
  });
}

