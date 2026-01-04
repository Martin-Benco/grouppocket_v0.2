import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../repositories/pocket_repository.dart';
import '../repositories/school_repository.dart';
import '../models/pocket_data.dart';
import '../models/pocket_member.dart';
import '../models/pocket_transaction.dart';
import '../models/invite.dart';
import '../models/fee_config.dart';
import '../services/auth_service.dart';

class PocketState extends ChangeNotifier {
  final PocketRepository _pocketRepository;
  final SchoolRepository _schoolRepository;
  final AuthService _authService;

  // Current user ID
  String? get userId => _authService.currentUser?.uid;

  // Loading states
  bool _isLoadingPockets = false;
  bool _isLoadingPocket = false;
  bool _isLoadingMembers = false;
  bool _isLoadingTransactions = false;
  bool _isCreating = false;
  bool _isJoining = false;
  bool _isAddingTransaction = false;

  bool get isLoadingPockets => _isLoadingPockets;
  bool get isLoadingPocket => _isLoadingPocket;
  bool get isLoadingMembers => _isLoadingMembers;
  bool get isLoadingTransactions => _isLoadingTransactions;
  bool get isCreating => _isCreating;
  bool get isJoining => _isJoining;
  bool get isAddingTransaction => _isAddingTransaction;

  // Error states
  String? _error;
  String? _errorDetails; // For debug mode
  String? get error => _error;
  String? get errorDetails => _errorDetails;

  // Current pocket data
  PocketData? _currentPocket;
  PocketData? get currentPocket => _currentPocket;

  // My pockets list
  List<PocketData> _myPockets = [];
  List<PocketData> get myPockets => _myPockets;

  // Current pocket members
  List<PocketMember> _currentMembers = [];
  List<PocketMember> get currentMembers => _currentMembers;

  // Current pocket transactions
  List<PocketTransaction> _currentTransactions = [];
  List<PocketTransaction> get currentTransactions => _currentTransactions;

  // Stream subscriptions
  StreamSubscription<List<PocketData>>? _pocketsSubscription;
  StreamSubscription<List<PocketMember>>? _membersSubscription;
  StreamSubscription<List<PocketTransaction>>? _transactionsSubscription;

  PocketState({
    required PocketRepository pocketRepository,
    required SchoolRepository schoolRepository,
    required AuthService authService,
  })  : _pocketRepository = pocketRepository,
        _schoolRepository = schoolRepository,
        _authService = authService;

  // Clear error
  void clearError() {
    _error = null;
    _errorDetails = null;
    notifyListeners();
  }

  // Load my pockets (stream)
  void loadMyPockets() {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return;
    }

    _isLoadingPockets = true;
    _error = null;
    notifyListeners();

    _pocketsSubscription?.cancel();
    _pocketsSubscription = _pocketRepository.listMyPockets(uid).listen(
      (pockets) {
        _myPockets = pockets;
        _isLoadingPockets = false;
        _error = null;
        _errorDetails = null;
        notifyListeners();
      },
      onError: (e) {
        _isLoadingPockets = false;
        
        // DEBUG: Print real error details
        print('=== ERROR loadMyPockets ===');
        print('Type: ${e.runtimeType}');
        if (e is FirebaseException) {
          print('Code: ${e.code}');
          print('Message: ${e.message}');
        } else {
          print('Error: $e');
        }
        print('Stack trace (first 5 lines):');
        final stackLines = (StackTrace.current.toString().split('\n'));
        for (int i = 0; i < stackLines.length && i < 5; i++) {
          print('  ${stackLines[i]}');
        }
        print('===========================');
        
        // Capture detailed error for debugging
        String errorCode = '';
        String errorMessage = e.toString();
        
        if (e is FirebaseException) {
          errorCode = e.code;
          errorMessage = e.message ?? e.toString();
          
          // Extract Firebase Console link from error message if available
          if (e.message?.contains('create_composite') == true) {
            final linkMatch = RegExp(r'https://console\.firebase\.google\.com[^\s]+').firstMatch(e.message ?? '');
            if (linkMatch != null) {
              _errorDetails = 'Code: $errorCode\nMessage: $errorMessage\n\nLink: ${linkMatch.group(0)}';
            } else {
              _errorDetails = 'Code: $errorCode\nMessage: $errorMessage';
            }
          } else {
            _errorDetails = 'Code: $errorCode\nMessage: $errorMessage';
          }
        } else {
          _errorDetails = 'Error: $errorMessage';
        }
        
        // User-friendly Slovak messages based on error type
        if (e is FirebaseException) {
          switch (e.code) {
            case 'permission-denied':
              _error = 'Nemáš prístup k pocketom. Skontroluj, či si pripojený ku škole.';
              break;
            case 'failed-precondition':
              if (e.message?.contains('index') == true) {
                _error = 'Chýba databázový index. Kontaktuj podporu.';
              } else {
                _error = 'Chyba pri načítaní pocketov';
              }
              break;
            case 'unavailable':
            case 'deadline-exceeded':
              _error = 'Skontroluj pripojenie k internetu';
              break;
            case 'unauthenticated':
              _error = 'Nie ste prihlásený';
              break;
            default:
              _error = 'Chyba pri načítaní pocketov';
          }
        } else {
          // Fallback for non-Firebase exceptions
          final errorStr = e.toString().toLowerCase();
          if (errorStr.contains('permission') || errorStr.contains('prístup')) {
            _error = 'Nemáš prístup k pocketom';
          } else if (errorStr.contains('network') || errorStr.contains('offline')) {
            _error = 'Skontroluj pripojenie k internetu';
          } else {
            _error = 'Chyba pri načítaní pocketov';
          }
        }
        
        notifyListeners();
      },
    );
  }

  // Load pocket by ID
  Future<void> loadPocket(String pocketId) async {
    _isLoadingPocket = true;
    _error = null;
    notifyListeners();

    try {
      _currentPocket = await _pocketRepository.getPocket(pocketId);
      if (_currentPocket == null) {
        _error = 'Pocket nebol nájdený';
      }
      _isLoadingPocket = false;
      notifyListeners();
    } catch (e) {
      _isLoadingPocket = false;
      _error = 'Chyba pri načítaní pocketu: $e';
      notifyListeners();
    }
  }

  // Stream members for current pocket
  void streamMembers(String pocketId) {
    _isLoadingMembers = true;
    _error = null;
    notifyListeners();

    _membersSubscription?.cancel();
    _membersSubscription = _pocketRepository.listPocketMembers(pocketId).listen(
      (members) {
        _currentMembers = members;
        _isLoadingMembers = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _isLoadingMembers = false;
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('permission') || errorStr.contains('prístup')) {
          _error = 'Nemáš prístup k zoznamu členov';
        } else if (errorStr.contains('network') || errorStr.contains('offline')) {
          _error = 'Skontroluj pripojenie k internetu';
        } else {
          _error = 'Chyba pri načítaní členov';
        }
        notifyListeners();
      },
    );
  }

  // Stream transactions for current pocket
  void streamTransactions(String pocketId, {String? memberId, TransactionType? type}) {
    _isLoadingTransactions = true;
    _error = null;
    notifyListeners();

    _transactionsSubscription?.cancel();
    _transactionsSubscription = _pocketRepository
        .streamTransactions(pocketId, memberId: memberId, type: type)
        .listen(
      (transactions) {
        _currentTransactions = transactions;
        _isLoadingTransactions = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _isLoadingTransactions = false;
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('permission') || errorStr.contains('prístup')) {
          _error = 'Nemáš prístup k transakciám';
        } else if (errorStr.contains('network') || errorStr.contains('offline')) {
          _error = 'Skontroluj pripojenie k internetu';
        } else {
          _error = 'Chyba pri načítaní transakcií';
        }
        notifyListeners();
      },
    );
  }

  // Create pocket
  Future<String?> createPocket({
    required String schoolId,
    required String title,
    String? description,
    double? targetAmount,
  }) async {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return null;
    }

    if (_isCreating) {
      // Prevent double-submit
      return null;
    }

    _isCreating = true;
    _error = null;
    notifyListeners();

    try {
      final pocketId = await _pocketRepository.createPocket(
        schoolId: schoolId,
        title: title,
        createdBy: uid,
        description: description,
        targetAmount: targetAmount,
      );

      _isCreating = false;
      if (pocketId == null) {
        _error = 'Nepodarilo sa vytvoriť pocket';
        notifyListeners();
        return null;
      }

      // Reload pockets list
      loadMyPockets();
      notifyListeners();
      return pocketId;
    } catch (e) {
      _isCreating = false;
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('permission') || errorStr.contains('prístup')) {
        _error = 'Nemáš oprávnenie vytvoriť pocket';
      } else if (errorStr.contains('network') || errorStr.contains('offline')) {
        _error = 'Skontroluj pripojenie k internetu';
      } else {
        _error = 'Chyba pri vytváraní pocketu';
      }
      notifyListeners();
      return null;
    }
  }

  // Join pocket by invite code
  Future<String?> joinPocketByInvite({
    required String pocketId,
    required String inviteCode,
    required String name,
    String? email,
  }) async {
    final uid = userId;

    _isJoining = true;
    _error = null;
    notifyListeners();

    try {
      final memberId = await _pocketRepository.joinPocketByInvite(
        pocketId: pocketId,
        code: inviteCode.toUpperCase(),
        name: name,
        userId: uid,
        email: email,
      );

      _isJoining = false;
      if (memberId == null) {
        _error = 'Neplatný alebo expirovaný pozvánkový kód';
        notifyListeners();
        return null;
      }

      // Reload members
      streamMembers(pocketId);
      notifyListeners();
      return memberId;
    } catch (e) {
      _isJoining = false;
      // Better error messages
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('already') || errorStr.contains('už')) {
        _error = 'Už si členom tohto pocketu';
      } else if (errorStr.contains('permission') || errorStr.contains('prístup')) {
        _error = 'Nemáš prístup k tomuto pocketu';
      } else if (errorStr.contains('network') || errorStr.contains('offline')) {
        _error = 'Skontroluj pripojenie k internetu';
      } else if (errorStr.contains('expired') || errorStr.contains('expirovaný')) {
        _error = 'Neplatný alebo expirovaný kód';
      } else {
        _error = 'Chyba pri pripojení';
      }
      notifyListeners();
      return null;
    }
  }

  // Add transaction
  Future<bool> addTransaction({
    required String pocketId,
    required String memberId,
    required TransactionType type,
    required double amount,
    String? description,
  }) async {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return false;
    }

    if (_isAddingTransaction) {
      // Prevent double-submit
      return false;
    }

    _isAddingTransaction = true;
    _error = null;
    notifyListeners();

    try {
      await _pocketRepository.addTransaction(
        pocketId: pocketId,
        memberId: memberId,
        type: type,
        amount: amount,
        createdBy: uid,
        description: description,
        feePayment: false,
      );

      _isAddingTransaction = false;
      // Reload transactions and members (balance changed)
      streamTransactions(pocketId);
      streamMembers(pocketId);
      notifyListeners();
      return true;
    } catch (e) {
      _isAddingTransaction = false;
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('permission') || errorStr.contains('prístup')) {
        _error = 'Nemáš oprávnenie pridať transakciu';
      } else if (errorStr.contains('network') || errorStr.contains('offline')) {
        _error = 'Skontroluj pripojenie k internetu';
      } else {
        _error = 'Chyba pri pridávaní transakcie';
      }
      notifyListeners();
      return false;
    }
  }

  // Create invite
  // Returns invite code (String) on success, null on error
  Future<String?> createInvite({
    required String pocketId,
    DateTime? expiresAt,
    int? maxUses,
  }) async {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return null;
    }

    try {
      final inviteCode = await _pocketRepository.createInvite(
        pocketId: pocketId,
        createdBy: uid,
        expiresAt: expiresAt,
        maxUses: maxUses,
      );
      return inviteCode;
    } catch (e) {
      _error = 'Chyba pri vytváraní pozvánky: $e';
      notifyListeners();
      return null;
    }
  }

  // Get current user's member in pocket
  PocketMember? getCurrentUserMember(String pocketId) {
    final uid = userId;
    if (uid == null) return null;
    try {
      return _currentMembers.firstWhere((m) => m.userId == uid);
    } catch (e) {
      return null;
    }
  }

  // Check if current user is admin
  bool isCurrentUserAdmin(String pocketId) {
    final member = getCurrentUserMember(pocketId);
    if (member == null) return false;
    return member.role == PocketMemberRole.admin || member.role == PocketMemberRole.schoolAdmin;
  }

  // Fee config operations
  Future<bool> updateFeeConfig({
    required String pocketId,
    required FeeConfig feeConfig,
  }) async {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return false;
    }

    try {
      await _pocketRepository.updateFeeConfig(
        pocketId: pocketId,
        feeConfig: feeConfig,
      );
      // Reload pocket to get updated feeConfig
      await loadPocket(pocketId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Chyba pri aktualizácii fee config: $e';
      notifyListeners();
      return false;
    }
  }

  // Calculate member fee status
  Future<Map<String, dynamic>> calculateMemberFeeStatus({
    required String pocketId,
    required String memberId,
    required double amountPerMember,
  }) async {
    try {
      return await _pocketRepository.calculateMemberFeeStatus(
        pocketId: pocketId,
        memberId: memberId,
        amountPerMember: amountPerMember,
      );
    } catch (e) {
      print('Error calculating member fee status: $e');
      return {
        'paid': 0.0,
        'outstanding': amountPerMember,
        'status': 'unpaid',
      };
    }
  }

  // Calculate fee totals for pocket
  Future<Map<String, dynamic>> calculateFeeTotals({
    required String pocketId,
    required double amountPerMember,
    required int memberCount,
  }) async {
    try {
      return await _pocketRepository.calculateFeeTotals(
        pocketId: pocketId,
        amountPerMember: amountPerMember,
        memberCount: memberCount,
      );
    } catch (e) {
      print('Error calculating fee totals: $e');
      return {
        'totalTarget': amountPerMember * memberCount,
        'totalCollected': 0.0,
        'remaining': amountPerMember * memberCount,
        'percent': 0.0,
      };
    }
  }

  // Add fee payment transaction
  Future<bool> addFeePaymentTransaction({
    required String pocketId,
    required String memberId,
    required double amount,
    required String payerUserId,
    String? description,
    TransactionStatus status = TransactionStatus.pending,
  }) async {
    final uid = userId;
    if (uid == null) {
      _error = 'Nie ste prihlásený';
      notifyListeners();
      return false;
    }

    if (_isAddingTransaction) {
      return false;
    }

    _isAddingTransaction = true;
    _error = null;
    notifyListeners();

    try {
      await _pocketRepository.addTransaction(
        pocketId: pocketId,
        memberId: memberId,
        type: TransactionType.contribution,
        amount: amount,
        createdBy: uid,
        description: description,
        feePayment: true,
        payerUserId: payerUserId,
        status: status,
      );

      _isAddingTransaction = false;
      // Reload transactions and members
      streamTransactions(pocketId);
      streamMembers(pocketId);
      notifyListeners();
      return true;
    } catch (e) {
      _isAddingTransaction = false;
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('permission') || errorStr.contains('prístup')) {
        _error = 'Nemáš oprávnenie pridať platbu';
      } else if (errorStr.contains('network') || errorStr.contains('offline')) {
        _error = 'Skontroluj pripojenie k internetu';
      } else {
        _error = 'Chyba pri pridávaní platby';
      }
      notifyListeners();
      return false;
    }
  }

  // Clear current pocket data
  void clearCurrentPocket() {
    _currentPocket = null;
    _currentMembers = [];
    _currentTransactions = [];
    _membersSubscription?.cancel();
    _transactionsSubscription?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _pocketsSubscription?.cancel();
    _membersSubscription?.cancel();
    _transactionsSubscription?.cancel();
    super.dispose();
  }
}

