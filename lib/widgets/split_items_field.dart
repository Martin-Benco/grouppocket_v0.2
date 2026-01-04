import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'dart:html' as html;
import 'dart:convert';
import 'split_items_modal.dart';

class SplitItemsField extends StatelessWidget {
  const SplitItemsField({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => _showSettingsMenu(context),
      icon: SvgPicture.asset(
        'assets/icons/Settings.svg',
        width: 20,
        height: 20,
        colorFilter: const ColorFilter.mode(
          Color(0xFF5E18EA),
          BlendMode.srcIn,
        ),
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
    );
  }
  
  void _showSettingsMenu(BuildContext context) {
    final appState = context.read<AppState>();
    final authService = context.read<AuthService>();
    final isLoggedIn = authService.currentUser != null;
    
    // Skontroluj či existujú platobné údaje
    bool hasPaymentData = false;
    
    // Skontroluj globálne údaje alebo aktuálny QuickSplit
    hasPaymentData = appState.hasUserPaymentData ||
                     (appState.payeeName.isNotEmpty && 
                      appState.payeeIban.startsWith('SK'));
    
    final paymentTitle = hasPaymentData 
        ? 'Zmeniť platobné údaje' 
        : 'Doplniť platobné údaje';
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nastavenia',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            _buildMenuItem(
              context,
              icon: Icons.list_alt,
              title: 'Rozdeliť platbu na položky',
              onTap: () {
                Navigator.pop(context);
                _showSplitItemsModal(context);
              },
            ),
            const SizedBox(height: 12),
            _buildMenuItem(
              context,
              icon: Icons.account_circle,
              title: paymentTitle,
              onTap: () {
                Navigator.pop(context);
                _showPaymentDetailsDialog(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF929292),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: const Color(0xFF5E18EA),
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Color(0xFF929292),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
  
  void _showSplitItemsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (context) => const SplitItemsModal(),
    );
  }

  Future<void> _showPaymentDetailsDialog(BuildContext context) async {
    // Použi metódu z QuickSplitScreen pre konzistentnosť
    final appState = context.read<AppState>();
    
    // Získaj QuickSplitScreen context alebo vytvor nový dialog
    // Pre jednoduchosť vytvorím vlastný dialog, ale použijem rovnakú logiku
    final authService = context.read<AuthService>();
    final isLoggedIn = authService.currentUser != null;
    
    // DÔLEŽITÉ: Najprv skontroluj, či už existujú údaje v quicksplite (z Firestore)
    // Tieto údaje sú dostupné pre všetkých používateľov
    final hasPayeeData = appState.payeeIban.isNotEmpty && 
                        appState.payeeIban.startsWith('SK') &&
                        appState.payeeName.isNotEmpty;
    
    // Ak existujú údaje v quicksplite, použij ich ako predvyplnenie
    // Ak nie, skús použiť údaje z účtu (ak je prihlásený)
    String prefillName = '';
    String prefillIban = '';
    
    if (hasPayeeData) {
      // DÔLEŽITÉ: Použij údaje z quicksplitu (z Firestore) - tieto sú dostupné pre všetkých
      prefillName = appState.payeeName;
      prefillIban = appState.payeeIban;
      print('DEBUG _showPaymentDetailsDialog: Using existing payee data from quicksplit: $prefillName, $prefillIban');
    } else if (isLoggedIn && appState.hasUserPaymentData) {
      // Ak nie sú údaje v quicksplite, skús použiť údaje z účtu
      prefillName = appState.userFullName ?? '';
      prefillIban = appState.userIban ?? '';
      print('DEBUG _showPaymentDetailsDialog: Using user account data: $prefillName, $prefillIban');
    } else {
      // Ak nie sú žiadne údaje, použij currentUserName ak existuje
      prefillName = appState.currentUserName ?? '';
      prefillIban = '';
      print('DEBUG _showPaymentDetailsDialog: No existing data, using empty/default values');
    }
    
    final nameController = TextEditingController(text: prefillName);
    final ibanController = TextEditingController(text: prefillIban);
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: Text(
              isLoggedIn ? 'Zmeniť platobné údaje' : 'Doplniť platobné údaje',
              style: const TextStyle(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoggedIn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Údaje budú uložené do vášho účtu a použité pre budúce platby.',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                  ),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Celé meno',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'Celé meno',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'IBAN',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    hintText: 'IBAN (napr. SK... )',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                    ),
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              // Tlačidlo na zmazanie údajov (len ak existujú)
              if (hasPayeeData)
                TextButton(
                  onPressed: () async {
                    // Zmazať údaje z quicksplitu
                    print('DEBUG _showPaymentDetailsDialog: Deleting payee data...');
                    
                    // DÔLEŽITÉ: Vymaž všetky údaje a nastav na "Tvorca Quicksplitu"
                    // 1. Vymaž payee údaje
                    appState.setPayee(iban: '', name: '');
                    
                    // DÔLEŽITÉ: Vymaž aj z localStorage
                    try {
                      html.window.localStorage.remove('quicksplit_payee_data');
                      print('DEBUG _showPaymentDetailsDialog: Cleared payee data from localStorage');
                    } catch (e) {
                      print('ERROR _showPaymentDetailsDialog: Failed to clear localStorage: $e');
                    }
                    
                    // 2. Vymaž údaje z participantov a nastav na "Tvorca Quicksplitu"
                    final currentName = appState.currentUserName ?? appState.payer;
                    for (var p in appState.participants) {
                      if (p.name == currentName || 
                          p.nickname == currentName || 
                          p.name == appState.payer ||
                          p.iban != null ||
                          p.fullName != null) {
                        p.iban = null;
                        p.fullName = null;
                        p.authLevel = AuthLevel.anonymous;
                        // Nastav meno na "Tvorca Quicksplitu" ak to bol aktuálny používateľ
                        if (p.name == currentName || p.nickname == currentName || p.name == appState.payer) {
                          p.name = 'Tvorca Quicksplitu';
                          p.nickname = 'Tvorca Quicksplitu';
                        }
                      }
                    }
                    
                    // 3. Nastav currentUserName na null (bude "Tvorca Quicksplitu")
                    appState.setCurrentUserName(null);
                    
                    // 4. Nastav payera na "Tvorca Quicksplitu"
                    appState.setPayer('Tvorca Quicksplitu', shouldPromptForVerification: false);
                    
                    // 5. Ulož do Firestore
                    if (appState.quicksplitId != null) {
                      await appState.updateQuickSplit();
                    }
                    
                    // 6. Notify listeners aby sa UI aktualizovalo okamžite
                    appState.notifyListeners();
                    
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Údaje boli zmazané')),
                      );
                      // Force rebuild aby sa zobrazil button "Doplniť údaje"
                      setState(() {});
                    }
                  },
                  child: const Text('Zmazať údaje', style: TextStyle(color: Color(0xFFEF4444))),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
              TextButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  final ok = name.isNotEmpty && iban.startsWith('SK') && iban.length >= 24;
                  if (!ok) {
                    setState(() => error = 'Zadajte platný IBAN a meno');
                    return;
                  }
                  
                  // JEDNODUCHÝ SPÔSOB: Použi novú metódu savePaymentData ktorá uloží všetko naraz
                  // DÔLEŽITÉ: Quicksplit musí existovať, aby sa údaje uložili do Firestore
                  try {
                    // Vytvor quicksplit ak neexistuje
                    if (appState.quicksplitId == null) {
                      await appState.ensureQuickSplitCreated();
                    }
                    
                    final currentName = appState.currentUserName ?? appState.payer;
                    await appState.savePaymentData(
                      fullName: name,
                      iban: iban,
                      participantName: currentName,
                    );
                    print('DEBUG: Payment data saved from split_items_field: $name, $iban');
                  } catch (e) {
                    print('ERROR: Failed to save payment data: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Chyba pri ukladaní údajov: $e')),
                      );
                    }
                    return;
                  }
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Platobné údaje boli uložené a sú dostupné pre všetkých'),
                        backgroundColor: Color(0xFF10B981),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: const Text('Uložiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
            ],
          ),
        );
      },
    );
  }
}
