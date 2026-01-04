import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pocket_data.dart';
import '../models/pocket_member.dart';
import '../models/pocket_transaction.dart';
import '../models/invite.dart';
import '../models/fee_config.dart';
import '../utils/pocket_validators.dart';
import 'dart:math';

/// Repository for Pocket operations
class PocketRepository {
  final FirebaseFirestore _db;

  PocketRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  // ========== Pocket Operations ==========

  /// Create a new pocket
  Future<String?> createPocket({
    required String schoolId,
    required String title,
    required String createdBy,
    String? description,
    double? targetAmount,
    PocketSettings? settings,
  }) async {
    try {
      // Validate
      final validationErrors = PocketValidators.validatePocket(
        schoolId: schoolId,
        title: title,
        createdBy: createdBy,
        targetAmount: targetAmount,
      );
      if (validationErrors != null) {
        throw ArgumentError('Validation failed: ${validationErrors.values.join(', ')}');
      }

      final now = DateTime.now();
      final pocket = PocketData(
        id: '', // Will be set by Firestore
        schoolId: schoolId,
        title: title.trim(),
        description: description?.trim(),
        targetAmount: targetAmount,
        currency: 'EUR',
        status: PocketStatus.active,
        createdBy: createdBy,
        createdAt: now,
        updatedAt: now,
        settings: settings,
      );

      final docRef = await _db.collection('pockets').add(pocket.toMap());
      final pocketId = docRef.id;

      // Automatically add creator as admin member (required for security rules)
      try {
        final now = DateTime.now();
        // Try to get user's display name from profile
        String memberName = 'Admin'; // Default fallback
        try {
          final userDoc = await _db.collection('users').doc(createdBy).get();
          if (userDoc.exists) {
            final userData = userDoc.data() as Map<String, dynamic>?;
            memberName = userData?['displayName'] as String? ?? 
                        userData?['name'] as String? ?? 
                        userData?['fullName'] as String? ??
                        userData?['email'] as String? ?? 
                        'Admin';
          }
        } catch (e) {
          print('Could not fetch user name for member: $e');
        }
        
        final creatorMember = PocketMember(
          id: createdBy, // Use userId as member ID
          pocketId: pocketId,
          userId: createdBy,
          name: memberName,
          role: PocketMemberRole.admin,
          balance: 0.0,
          joinedAt: now,
          updatedAt: now,
        );
        await _db
            .collection('pockets')
            .doc(pocketId)
            .collection('members')
            .doc(createdBy)
            .set(creatorMember.toMap());
      } catch (e) {
        print('Warning: Failed to add creator as member: $e');
        // Continue anyway - pocket is created, member can be added later
      }

      return pocketId;
    } catch (e) {
      print('Error creating pocket: $e');
      rethrow;
    }
  }

  /// Get pocket by ID
  Future<PocketData?> getPocket(String pocketId) async {
    try {
      final doc = await _db.collection('pockets').doc(pocketId).get();
      if (!doc.exists) return null;
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return null;
      return PocketData.fromMap(data, doc.id);
    } catch (e) {
      print('Error getting pocket: $e');
      return null;
    }
  }

  /// Get pockets created by user
  Stream<List<PocketData>> listMyPockets(String userId) {
    return _db
        .collection('pockets')
        .where('createdBy', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return PocketData.fromMap(data, doc.id);
            })
            .toList());
  }

  /// Get pockets for a school
  Stream<List<PocketData>> listSchoolPockets(String schoolId) {
    return _db
        .collection('pockets')
        .where('schoolId', isEqualTo: schoolId)
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return PocketData.fromMap(data, doc.id);
            })
            .toList());
  }

  /// Update pocket
  Future<void> updatePocket(PocketData pocket) async {
    try {
      await _db.collection('pockets').doc(pocket.id).set(
        pocket.copyWith(updatedAt: DateTime.now()).toMap(),
        SetOptions(merge: true),
      );
    } catch (e) {
      print('Error updating pocket: $e');
      rethrow;
    }
  }

  /// Archive pocket
  Future<void> archivePocket(String pocketId) async {
    try {
      final pocket = await getPocket(pocketId);
      if (pocket == null) throw ArgumentError('Pocket not found');
      
      await updatePocket(pocket.copyWith(status: PocketStatus.archived));
    } catch (e) {
      print('Error archiving pocket: $e');
      rethrow;
    }
  }

  // ========== Member Operations ==========

  /// Add member to pocket (with duplicate check)
  Future<String?> addPocketMember({
    required String pocketId,
    required String name,
    String? userId,
    String? email,
    PocketMemberRole role = PocketMemberRole.member,
  }) async {
    try {
      // Validate
      final validationErrors = PocketValidators.validatePocketMember(
        pocketId: pocketId,
        name: name,
        email: email,
      );
      if (validationErrors != null) {
        throw ArgumentError('Validation failed: ${validationErrors.values.join(', ')}');
      }

      // Check for duplicates (best-effort client-side)
      final membersRef = _db
          .collection('pockets')
          .doc(pocketId)
          .collection('members');

      if (userId != null) {
        final existingByUserId = await membersRef
            .where('userId', isEqualTo: userId)
            .limit(1)
            .get();
        if (existingByUserId.docs.isNotEmpty) {
          // Return existing member ID
          return existingByUserId.docs.first.id;
        }
      }

      if (email != null && email.isNotEmpty) {
        final existingByEmail = await membersRef
            .where('email', isEqualTo: email.trim().toLowerCase())
            .limit(1)
            .get();
        if (existingByEmail.docs.isNotEmpty) {
          // Return existing member ID
          return existingByEmail.docs.first.id;
        }
      }

      // Create new member
      final now = DateTime.now();
      final member = PocketMember(
        id: '', // Will be set by Firestore
        pocketId: pocketId,
        userId: userId,
        name: name.trim(),
        email: email?.trim().toLowerCase(),
        role: role,
        balance: 0.0,
        joinedAt: now,
        updatedAt: now,
      );

      final docRef = await membersRef.add(member.toMap());
      return docRef.id;
    } catch (e) {
      print('Error adding pocket member: $e');
      rethrow;
    }
  }

  /// Get members of a pocket
  Stream<List<PocketMember>> listPocketMembers(String pocketId) {
    return _db
        .collection('pockets')
        .doc(pocketId)
        .collection('members')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return PocketMember.fromMap(data, doc.id);
            })
            .toList());
  }

  /// Get member by ID
  Future<PocketMember?> getPocketMember(String pocketId, String memberId) async {
    try {
      final doc = await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('members')
          .doc(memberId)
          .get();
      if (!doc.exists) return null;
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return null;
      return PocketMember.fromMap(data, doc.id);
    } catch (e) {
      print('Error getting pocket member: $e');
      return null;
    }
  }

  /// Update member
  Future<void> updatePocketMember(String pocketId, PocketMember member) async {
    try {
      // Defense-in-depth: Check if removing last admin
      if (member.role != PocketMemberRole.admin && 
          member.role != PocketMemberRole.schoolAdmin) {
        final currentMember = await getPocketMember(pocketId, member.id);
        if (currentMember?.isAdmin == true) {
          // Check if this is the last admin
          final allMembers = await listPocketMembers(pocketId).first;
          final adminCount = allMembers.where((m) => m.isAdmin).length;
          if (adminCount <= 1) {
            throw ArgumentError('Nemôžeš odstrániť posledného admina');
          }
        }
      }

      await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('members')
          .doc(member.id)
          .set(
            member.copyWith(updatedAt: DateTime.now()).toMap(),
            SetOptions(merge: true),
          );
    } catch (e) {
      print('Error updating pocket member: $e');
      rethrow;
    }
  }

  /// Remove member (with admin check)
  Future<void> removePocketMember(String pocketId, String memberId) async {
    try {
      // Defense-in-depth: Check if removing last admin
      final member = await getPocketMember(pocketId, memberId);
      if (member?.isAdmin == true) {
        final allMembers = await listPocketMembers(pocketId).first;
        final adminCount = allMembers.where((m) => m.isAdmin).length;
        if (adminCount <= 1) {
          throw ArgumentError('Nemôžeš odstrániť posledného admina');
        }
      }

      await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('members')
          .doc(memberId)
          .delete();
    } catch (e) {
      print('Error removing pocket member: $e');
      rethrow;
    }
  }

  // ========== Transaction Operations ==========

  /// Add transaction (with balance update)
  Future<String?> addTransaction({
    required String pocketId,
    required String memberId,
    required TransactionType type,
    required double amount,
    required String createdBy,
    String? description,
    String? payMeLink,
    bool feePayment = false,
    String? payerUserId,
    TransactionStatus? status,
  }) async {
    try {
      // Validate
      final validationErrors = PocketValidators.validateTransaction(
        pocketId: pocketId,
        memberId: memberId,
        amount: amount,
        createdBy: createdBy,
      );
      if (validationErrors != null) {
        throw ArgumentError('Validation failed: ${validationErrors.values.join(', ')}');
      }

      // Use Firestore transaction for atomic balance update
      return await _db.runTransaction<String?>((tx) async {
        // Get member
        final memberRef = _db
            .collection('pockets')
            .doc(pocketId)
            .collection('members')
            .doc(memberId);
        final memberSnap = await tx.get(memberRef);
        
        if (!memberSnap.exists) {
          throw ArgumentError('Member not found');
        }

        final member = PocketMember.fromMap(memberSnap.data()!, memberSnap.id);
        final newBalance = type == TransactionType.contribution
            ? member.balance + amount
            : member.balance - amount;

        // Create transaction
        final now = DateTime.now();
        final transaction = PocketTransaction(
          id: '', // Will be set by Firestore
          pocketId: pocketId,
          memberId: memberId,
          type: type,
          amount: amount,
          description: description,
          createdBy: createdBy,
          createdAt: now,
          status: status ?? TransactionStatus.confirmed,
          payMeLink: payMeLink,
          feePayment: feePayment,
          payerUserId: payerUserId,
        );

        final transactionRef = _db
            .collection('pockets')
            .doc(pocketId)
            .collection('transactions')
            .doc();

        // Update member balance
        tx.update(memberRef, {
          'balance': newBalance,
          'updatedAt': Timestamp.fromDate(now),
        });

        // Create transaction
        tx.set(transactionRef, transaction.toMap());

        return transactionRef.id;
      });
    } catch (e) {
      print('Error adding transaction: $e');
      rethrow;
    }
  }

  /// Stream transactions for a pocket
  Stream<List<PocketTransaction>> streamTransactions(
    String pocketId, {
    String? memberId,
    TransactionType? type,
  }) {
    Query query = _db
        .collection('pockets')
        .doc(pocketId)
        .collection('transactions');

    if (memberId != null) {
      query = query.where('memberId', isEqualTo: memberId);
    }
    if (type != null) {
      query = query.where('type', isEqualTo: type.name);
    }

    return query
        .orderBy('createdAt', descending: true)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return PocketTransaction.fromMap(data, doc.id);
                })
                .toList());
  }

  /// Update transaction status (admin only)
  Future<void> updateTransactionStatus({
    required String pocketId,
    required String transactionId,
    required TransactionStatus status,
  }) async {
    try {
      await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('transactions')
          .doc(transactionId)
          .update({
        'status': status.name,
      });
    } catch (e) {
      print('Error updating transaction status: $e');
      rethrow;
    }
  }

  // ========== Invite Operations ==========

  /// Generate unique invite code
  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Create invite
  Future<String?> createInvite({
    required String pocketId,
    required String createdBy,
    DateTime? expiresAt,
    int? maxUses,
  }) async {
    try {
      // Generate unique code (best-effort)
      String code;
      int attempts = 0;
      do {
        code = _generateInviteCode();
        final existing = await _db
            .collection('pockets')
            .doc(pocketId)
            .collection('invites')
            .where('code', isEqualTo: code)
            .limit(1)
            .get();
        if (existing.docs.isEmpty) break;
        attempts++;
        if (attempts > 10) {
          throw StateError('Failed to generate unique invite code');
        }
      } while (true);

      final now = DateTime.now();
      final invite = Invite(
        id: '', // Will be set by Firestore
        pocketId: pocketId,
        code: code,
        createdBy: createdBy,
        expiresAt: expiresAt,
        maxUses: maxUses,
        usedCount: 0,
        createdAt: now,
      );

      final docRef = await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('invites')
          .add(invite.toMap());
      return code; // Return code instead of ID for easier display
    } catch (e) {
      print('Error creating invite: $e');
      rethrow;
    }
  }

  /// Join pocket by invite code
  Future<String?> joinPocketByInvite({
    required String pocketId,
    required String code,
    required String name,
    String? userId,
    String? email,
  }) async {
    try {
      // Check if user is already a member
      if (userId != null) {
        final existingMember = await _db
            .collection('pockets')
            .doc(pocketId)
            .collection('members')
            .where('userId', isEqualTo: userId)
            .limit(1)
            .get();
        
        if (existingMember.docs.isNotEmpty) {
          throw StateError('Už si členom tohto pocketu');
        }
      }

      // Check by email if no userId
      if (userId == null && email != null && email.isNotEmpty) {
        final existingMember = await _db
            .collection('pockets')
            .doc(pocketId)
            .collection('members')
            .where('email', isEqualTo: email.trim().toLowerCase())
            .limit(1)
            .get();
        
        if (existingMember.docs.isNotEmpty) {
          throw StateError('Už si členom tohto pocketu');
        }
      }

      // Find invite
      final inviteQuery = await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('invites')
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (inviteQuery.docs.isEmpty) {
        throw ArgumentError('Neplatný alebo expirovaný kód');
      }

      final inviteDoc = inviteQuery.docs.first;
      final inviteData = inviteDoc.data() as Map<String, dynamic>;
      final invite = Invite.fromMap(inviteData, inviteDoc.id);

      // Validate invite
      if (!invite.isValid) {
        if (invite.isExpired) {
          throw ArgumentError('Pozvánka expirovala');
        }
        if (invite.isMaxUsesReached) {
          throw ArgumentError('Pozvánka dosiahla maximálny počet použití');
        }
      }

      // Add member (with duplicate check)
      final memberId = await addPocketMember(
        pocketId: pocketId,
        name: name,
        userId: userId,
        email: email,
      );

      // Increment used count
      await inviteDoc.reference.update({
        'usedCount': FieldValue.increment(1),
      });

      return memberId;
    } catch (e) {
      print('Error joining pocket by invite: $e');
      rethrow;
    }
  }

  // ========== Fee Config Operations ==========

  /// Enable or update fee config
  Future<void> updateFeeConfig({
    required String pocketId,
    required FeeConfig feeConfig,
  }) async {
    try {
      final pocket = await getPocket(pocketId);
      if (pocket == null) throw ArgumentError('Pocket not found');

      await _db.collection('pockets').doc(pocketId).set(
        pocket.copyWith(
          feeConfig: feeConfig,
          updatedAt: DateTime.now(),
        ).toMap(),
        SetOptions(merge: true),
      );
    } catch (e) {
      print('Error updating fee config: $e');
      rethrow;
    }
  }

  /// Calculate fee payment status for a member
  Future<Map<String, dynamic>> calculateMemberFeeStatus({
    required String pocketId,
    required String memberId,
    required double amountPerMember,
  }) async {
    try {
      // Get all fee payment transactions for this member
      final transactions = await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('transactions')
          .where('feePayment', isEqualTo: true)
          .where('payerUserId', isEqualTo: memberId)
          .where('status', whereIn: ['confirmed', 'pending'])
          .get();

      double paid = 0.0;
      for (final doc in transactions.docs) {
        final data = doc.data() as Map<String, dynamic>;
        paid += (data['amount'] as num).toDouble();
      }

      final outstanding = (amountPerMember - paid).clamp(0.0, double.infinity);
      
      String status;
      if (paid >= amountPerMember) {
        status = 'paid';
      } else if (paid > 0) {
        status = 'partial';
      } else {
        status = 'unpaid';
      }

      return {
        'paid': paid,
        'outstanding': outstanding,
        'status': status,
      };
    } catch (e) {
      print('Error calculating member fee status: $e');
      rethrow;
    }
  }

  /// Calculate fee totals for pocket
  Future<Map<String, dynamic>> calculateFeeTotals({
    required String pocketId,
    required double amountPerMember,
    required int memberCount,
  }) async {
    try {
      // Get all confirmed fee payment transactions
      final transactions = await _db
          .collection('pockets')
          .doc(pocketId)
          .collection('transactions')
          .where('feePayment', isEqualTo: true)
          .where('status', isEqualTo: 'confirmed')
          .get();

      double totalCollected = 0.0;
      for (final doc in transactions.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalCollected += (data['amount'] as num).toDouble();
      }

      final totalTarget = amountPerMember * memberCount;
      final remaining = (totalTarget - totalCollected).clamp(0.0, double.infinity);
      final percent = totalTarget > 0 ? (totalCollected / totalTarget).clamp(0.0, 1.0) : 0.0;

      return {
        'totalTarget': totalTarget,
        'totalCollected': totalCollected,
        'remaining': remaining,
        'percent': percent,
      };
    } catch (e) {
      print('Error calculating fee totals: $e');
      rethrow;
    }
  }
}

