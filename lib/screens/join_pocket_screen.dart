import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/pocket_state.dart';
import '../services/auth_service.dart';
import 'pocket_detail_screen.dart';

class JoinPocketScreen extends StatefulWidget {
  final String? initialCode;
  final String? initialPocketId;

  const JoinPocketScreen({
    super.key,
    this.initialCode,
    this.initialPocketId,
  });

  @override
  State<JoinPocketScreen> createState() => _JoinPocketScreenState();
}

class _JoinPocketScreenState extends State<JoinPocketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null) {
      _codeController.text = widget.initialCode!;
    }
    // Try to get name from auth service
    final authService = context.read<AuthService>();
    final user = authService.currentUser;
    if (user != null && user.displayName != null) {
      _nameController.text = user.displayName!;
    }
    if (user != null && user.email != null) {
      _emailController.text = user.email!;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _joinPocket() async {
    if (!_formKey.currentState!.validate() || !mounted) return;

    final pocketState = context.read<PocketState>();
    if (pocketState.isJoining) return; // Prevent double-submit

    final pocketId = widget.initialPocketId ?? _codeController.text.trim().split('-').first;

    try {
      final memberId = await pocketState.joinPocketByInvite(
        pocketId: pocketId,
        inviteCode: _codeController.text.trim().toUpperCase(),
        name: _nameController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      );

      if (memberId != null && mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PocketDetailScreen(pocketId: pocketId),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Úspešne ste sa pripojili'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } else if (mounted) {
        final errorMsg = pocketState.error ?? 'Nepodarilo sa pripojiť';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorStr = e.toString().toLowerCase();
        String errorMsg;
        if (errorStr.contains('už') || errorStr.contains('already')) {
          errorMsg = 'Už si členom tohto pocketu';
        } else if (errorStr.contains('neplatný') || errorStr.contains('invalid')) {
          errorMsg = 'Neplatný alebo expirovaný kód';
        } else {
          errorMsg = 'Chyba pri pripojení';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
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
          'Pripojiť sa k Pocketu',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(
                Icons.qr_code_scanner,
                size: 64,
                color: Color(0xFF5E18EA),
              ),
              const SizedBox(height: 24),
              Text(
                'Zadajte pozvánkový kód',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Kód vám poskytol správca pocketu',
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
                  labelText: 'Pozvánkový kód *',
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
                    return 'Zadajte pozvánkový kód';
                  }
                  if (value.trim().length < 6) {
                    return 'Kód musí mať aspoň 6 znakov';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Vaše meno *',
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
                    return 'Zadajte vaše meno';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email (voliteľné)',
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
                  if (value != null && value.trim().isNotEmpty) {
                    if (!value.contains('@')) {
                      return 'Zadajte platný email';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              Consumer<PocketState>(
                builder: (context, pocketState, child) {
                  return ElevatedButton(
                    onPressed: pocketState.isJoining ? null : _joinPocket,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E18EA),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: pocketState.isJoining
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Pripojiť sa',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  );
                },
              ),
              if (widget.initialPocketId != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Poznámka: Pocket ID bol automaticky detekovaný z URL',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

