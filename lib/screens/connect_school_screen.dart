import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../repositories/school_repository.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../models/school.dart';

class ConnectSchoolScreen extends StatefulWidget {
  const ConnectSchoolScreen({super.key});

  @override
  State<ConnectSchoolScreen> createState() => _ConnectSchoolScreenState();
}

class _ConnectSchoolScreenState extends State<ConnectSchoolScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _isConnecting = false;
  School? _foundSchool;
  String? _currentSchoolId;
  DateTime? _currentSchoolVerifiedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentSchool();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentSchool() async {
    if (!mounted) return;
    
    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;
      if (userId == null) return;

      final firebaseService = context.read<FirebaseService>();
      final profile = await firebaseService.getUserProfileFromFirestore(userId);
      
      if (profile != null && mounted) {
        setState(() {
          _currentSchoolId = profile['schoolId'] as String?;
          final verifiedAt = profile['schoolCodeVerifiedAt'];
          if (verifiedAt != null) {
            _currentSchoolVerifiedAt = (verifiedAt as Timestamp).toDate();
          }
        });

        if (_currentSchoolId != null) {
          final schoolRepo = context.read<SchoolRepository>();
          final school = await schoolRepo.getSchool(_currentSchoolId!);
          if (school != null && mounted) {
            setState(() {
              _foundSchool = school;
            });
          }
        }
      }
    } catch (e) {
      print('Error loading current school: $e');
    }
  }

  Future<void> _findSchool() async {
    if (!_formKey.currentState!.validate() || !mounted) return;
    if (_isConnecting) return; // Prevent double-submit

    setState(() => _isConnecting = true);
    _foundSchool = null;

    try {
      final schoolRepo = context.read<SchoolRepository>();
      final school = await schoolRepo.findSchoolByCode(_codeController.text.trim());

      if (school != null && mounted) {
        if (school.status == SchoolStatus.archived) {
          setState(() => _isConnecting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Táto škola je archivovaná a nie je možné sa k nej pripojiť'),
              backgroundColor: Color(0xFFEF4444),
              duration: Duration(seconds: 4),
            ),
          );
          return;
        }

        setState(() {
          _foundSchool = school;
          _isConnecting = false;
        });
      } else if (mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Škola s týmto kódom nebola nájdená'),
            backgroundColor: Color(0xFFEF4444),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chyba: $e'),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _connectToSchool() async {
    if (_foundSchool == null || !mounted) return;
    if (_isConnecting) return; // Prevent double-submit

    // Check if already connected
    if (_currentSchoolId != null && _currentSchoolId == _foundSchool!.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Už si pripojený k tejto škole'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      return;
    }

    // If already connected to different school, ask for confirmation
    if (_currentSchoolId != null && _currentSchoolId != _foundSchool!.id) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: Text(
            'Zmeniť školu?',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          content: Text(
            'Už si pripojený k inej škole. Chceš sa odpojiť a pripojiť k tejto škole?',
            style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Zrušiť'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
              ),
              child: const Text('Zmeniť'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    setState(() => _isConnecting = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;
      if (userId == null) {
        throw Exception('Nie ste prihlásený');
      }

      final firebaseService = context.read<FirebaseService>();
      await firebaseService.connectUserToSchool(
        userId,
        _foundSchool!.id,
        _foundSchool!.code,
      );

      if (mounted) {
        setState(() {
          _currentSchoolId = _foundSchool!.id;
          _currentSchoolVerifiedAt = DateTime.now();
          _isConnecting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Úspešne si sa pripojil k škole'),
            backgroundColor: Color(0xFF10B981),
          ),
        );

        // Reload to show connected state
        _loadCurrentSchool();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chyba pri pripojení: $e'),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _disconnectFromSchool() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: Text(
          'Odpojiť sa od školy?',
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Naozaj sa chceš odpojiť od školy?',
          style: GoogleFonts.poppins(color: const Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Zrušiť'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            child: const Text('Odpojiť'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isConnecting = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;
      if (userId == null) {
        throw Exception('Nie ste prihlásený');
      }

      final firebaseService = context.read<FirebaseService>();
      await firebaseService.disconnectUserFromSchool(userId);

      if (mounted) {
        setState(() {
          _currentSchoolId = null;
          _currentSchoolVerifiedAt = null;
          _foundSchool = null;
          _isConnecting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Odpojil si sa od školy'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chyba pri odpojení: $e'),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        title: Text(
          'Pripojiť školu',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: _currentSchoolId != null && _foundSchool != null
            ? _buildConnectedView()
            : _buildConnectView(),
      ),
    );
  }

  Widget _buildConnectView() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(
            Icons.school_outlined,
            size: 64,
            color: Color(0xFF5E18EA),
          ),
          const SizedBox(height: 24),
          Text(
            'Pripojiť sa k škole',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Zadaj kód školy, ktorý ti poskytol správca',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF9CA3AF),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _codeController,
            style: const TextStyle(color: Colors.white),
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Kód školy *',
              labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
              hintText: 'ABC123',
              hintStyle: const TextStyle(color: Color(0xFF6B7280)),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFF929292)),
                borderRadius: BorderRadius.circular(8),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Zadajte kód školy';
              }
              if (value.trim().length < 6) {
                return 'Kód musí mať aspoň 6 znakov';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isConnecting ? null : _findSchool,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E18EA),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isConnecting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    'Nájsť školu',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
          if (_foundSchool != null) ...[
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF5E18EA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.school, color: Color(0xFF5E18EA)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _foundSchool!.name,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_foundSchool!.city != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _foundSchool!.city!,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isConnecting ? null : _connectToSchool,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E18EA),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isConnecting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Pripojiť sa',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConnectedView() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(
          Icons.check_circle,
          size: 64,
          color: Color(0xFF10B981),
        ),
        const SizedBox(height: 24),
        Text(
          'Pripojený k škole',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF10B981)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.school, color: Color(0xFF10B981)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _foundSchool!.name,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              if (_foundSchool!.city != null) ...[
                const SizedBox(height: 8),
                Text(
                  _foundSchool!.city!,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
              if (_currentSchoolVerifiedAt != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Pripojený: ${_formatDate(_currentSchoolVerifiedAt!)}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: _isConnecting ? null : _disconnectFromSchool,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFEF4444)),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, color: Color(0xFFEF4444)),
              const SizedBox(width: 8),
              Text(
                'Odpojiť sa od školy',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year}';
  }
}

