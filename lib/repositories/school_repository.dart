import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../models/school.dart';
import '../utils/pocket_validators.dart';

/// Repository for School operations
class SchoolRepository {
  final FirebaseFirestore _db;

  SchoolRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  /// Generate a unique school code
  String _generateSchoolCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Exclude confusing chars (0, O, I, 1)
    final random = Random();
    final code = StringBuffer();
    for (int i = 0; i < 6; i++) {
      code.write(chars[random.nextInt(chars.length)]);
    }
    return code.toString();
  }

  /// Create a new school with auto-generated code
  /// Returns school ID on success, null on error
  Future<String?> createSchool({
    required String name,
    required String createdBy,
    SchoolSettings? settings,
    String? domain,
    String? city,
  }) async {
    // Generate unique code with retry on collision
    String code;
    int attempts = 0;
    do {
      code = _generateSchoolCode();
      final existing = await _db
          .collection('schools')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      
      if (existing.docs.isEmpty) break;
      attempts++;
      if (attempts > 10) {
        throw StateError('Nepodarilo sa vygenerovať unikátny kód školy');
      }
    } while (true);
    try {
      // Validate
      final nameError = PocketValidators.validateRequiredString(name, 'Názov školy');
      if (nameError != null) {
        throw ArgumentError(nameError);
      }
      
      final nameLengthError = PocketValidators.validateStringLength(name, 1, 100, 'Názov školy');
      if (nameLengthError != null) {
        throw ArgumentError(nameLengthError);
      }
      
      final codeError = PocketValidators.validateSchoolCode(code);
      if (codeError != null) {
        throw ArgumentError(codeError);
      }

      final now = DateTime.now();
      final school = School(
        id: '', // Will be set by Firestore
        name: name.trim(),
        code: code,
        createdBy: createdBy,
        createdAt: now,
        updatedAt: now,
        settings: settings,
        status: SchoolStatus.active,
        domain: domain?.trim(),
        city: city?.trim(),
      );

      final docRef = await _db.collection('schools').add(school.toMap());
      return docRef.id;
    } catch (e) {
      print('Error creating school: $e');
      rethrow;
    }
  }

  /// Get school by ID
  Future<School?> getSchool(String schoolId) async {
    try {
      final doc = await _db.collection('schools').doc(schoolId).get();
      if (!doc.exists) return null;
      return School.fromMap(doc.data()!, doc.id);
    } catch (e) {
      print('Error getting school: $e');
      return null;
    }
  }

  /// Get schools created by user
  Stream<List<School>> watchUserSchools(String userId) {
    return _db
        .collection('schools')
        .where('createdBy', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => School.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Verify if user is school admin (created the school)
  Future<bool> isSchoolAdmin(String schoolId, String userId) async {
    try {
      final school = await getSchool(schoolId);
      return school?.createdBy == userId;
    } catch (e) {
      print('Error checking school admin: $e');
      return false;
    }
  }

  /// Find school by code (public lookup)
  /// Returns only public fields: name, code, status, city, domain
  Future<School?> findSchoolByCode(String code) async {
    try {
      final query = await _db
          .collection('schools')
          .where('code', isEqualTo: code.toUpperCase().trim())
          .limit(1)
          .get();
      
      if (query.docs.isEmpty) return null;
      
      final doc = query.docs.first;
      final data = doc.data();
      
      // Only return public fields
      return School(
        id: doc.id,
        name: data['name'] as String,
        code: data['code'] as String,
        createdBy: data['createdBy'] as String, // Needed for validation but not exposed in UI
        createdAt: (data['createdAt'] as Timestamp).toDate(),
        updatedAt: (data['updatedAt'] as Timestamp).toDate(),
        settings: SchoolSettings(), // Default, not exposed
        status: _parseSchoolStatus(data['status'] as String?),
        domain: data['domain'] as String?,
        city: data['city'] as String?,
      );
    } catch (e) {
      print('Error finding school by code: $e');
      return null;
    }
  }

  /// Update school
  Future<void> updateSchool(School school) async {
    try {
      await _db.collection('schools').doc(school.id).set(
        school.copyWith(updatedAt: DateTime.now()).toMap(),
        SetOptions(merge: true),
      );
    } catch (e) {
      print('Error updating school: $e');
      rethrow;
    }
  }

  /// Parse school status from string
  static SchoolStatus _parseSchoolStatus(String? status) {
    if (status == null) return SchoolStatus.active;
    switch (status) {
      case 'active':
        return SchoolStatus.active;
      case 'archived':
        return SchoolStatus.archived;
      default:
        return SchoolStatus.active;
    }
  }
}

