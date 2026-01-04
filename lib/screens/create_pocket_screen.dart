import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/pocket_state.dart';
import '../repositories/school_repository.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'pocket_detail_screen.dart';
import 'connect_school_screen.dart';

class CreatePocketScreen extends StatefulWidget {
  const CreatePocketScreen({super.key});

  @override
  State<CreatePocketScreen> createState() => _CreatePocketScreenState();
}

class _CreatePocketScreenState extends State<CreatePocketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _schoolNameController = TextEditingController();
  final _schoolCodeController = TextEditingController();

  String? _selectedSchoolId;
  bool _isCreatingSchool = false;
  bool _isCreatingPocket = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetAmountController.dispose();
    _schoolNameController.dispose();
    _schoolCodeController.dispose();
    super.dispose();
  }

  Future<void> _createSchool() async {
    if (_schoolNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadajte názov školy'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isCreatingSchool = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;
      if (userId == null) {
        throw Exception('Nie ste prihlásený');
      }

      final schoolRepo = context.read<SchoolRepository>();
      final schoolId = await schoolRepo.createSchool(
        name: _schoolNameController.text.trim(),
        createdBy: userId,
      );

      if (schoolId != null) {
        setState(() {
          _selectedSchoolId = schoolId;
          _isCreatingSchool = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Škola vytvorená'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isCreatingSchool = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chyba: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _createPocket() async {
    if (!_formKey.currentState!.validate() || !mounted) return;

    // Check if user has schoolId in profile
    final authService = context.read<AuthService>();
    final userId = authService.currentUser?.uid;
    String? userSchoolId;
    
    if (userId != null) {
      try {
        final firebaseService = context.read<FirebaseService>();
        final profile = await firebaseService.getUserProfileFromFirestore(userId);
        userSchoolId = profile?['schoolId'] as String?;
      } catch (e) {
        print('Error checking user school: $e');
      }
    }

    // Use user's schoolId if available, otherwise use selected school
    final schoolId = userSchoolId ?? _selectedSchoolId;

    if (schoolId == null) {
      if (mounted) {
        // Show soft gate dialog
        final shouldConnect = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: Text(
              'Pripoj sa ku škole',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              'Na používanie Pockets pre školy sa pripoj ku škole pomocou kódu, ktorý ti poskytol správca.',
              style: GoogleFonts.poppins(
                color: const Color(0xFF9CA3AF),
                fontSize: 14,
              ),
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
                child: const Text('Pripojiť školu'),
              ),
            ],
          ),
        );

        if (shouldConnect == true && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ConnectSchoolScreen(),
            ),
          );
        }
      }
      return;
    }

    if (_isCreatingPocket) return; // Prevent double-submit

    setState(() => _isCreatingPocket = true);

    try {
      final pocketState = context.read<PocketState>();
      if (pocketState.isCreating) {
        setState(() => _isCreatingPocket = false);
        return;
      }

      final targetAmount = _targetAmountController.text.trim().isEmpty
          ? null
          : double.tryParse(_targetAmountController.text.trim().replaceAll(',', '.'));

      if (targetAmount != null && targetAmount <= 0) {
        throw Exception('Cieľová suma musí byť väčšia ako 0');
      }

      final pocketId = await pocketState.createPocket(
        schoolId: schoolId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        targetAmount: targetAmount,
      );

      if (pocketId != null && mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PocketDetailScreen(pocketId: pocketId),
          ),
        );
      } else if (mounted && pocketState.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pocketState.error!),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreatingPocket = false);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      appBar: AppBar(
        title: Text(
          'Vytvoriť Pocket',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // School section
              Text(
                'Škola',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              if (_selectedSchoolId == null) ...[
                TextField(
                  controller: _schoolNameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Názov školy',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFF929292)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _schoolCodeController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Kód školy (voliteľné)',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'Automaticky vygenerovaný',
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
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isCreatingSchool ? null : _createSchool,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5E18EA),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isCreatingSchool
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Vytvoriť školu',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF5E18EA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.school, color: Color(0xFF5E18EA)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _schoolNameController.text.trim(),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedSchoolId = null;
                            _schoolNameController.clear();
                            _schoolCodeController.clear();
                          });
                        },
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              // Pocket fields
              Text(
                'Pocket',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Názov pocketu *',
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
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
                    return 'Zadajte názov pocketu';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Popis (voliteľné)',
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Color(0xFF929292)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Color(0xFF5E18EA)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _targetAmountController,
                style: const TextStyle(color: Colors.white),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Cieľová suma (voliteľné)',
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  suffixText: 'EUR',
                  suffixStyle: const TextStyle(color: Color(0xFF9CA3AF)),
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
                  if (value != null && value.trim().isNotEmpty) {
                    final amount = double.tryParse(value.trim());
                    if (amount == null || amount <= 0) {
                      return 'Zadajte platnú sumu väčšiu ako 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: (_isCreatingPocket || _selectedSchoolId == null) ? null : _createPocket,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5E18EA),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isCreatingPocket
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        'Vytvoriť Pocket',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

