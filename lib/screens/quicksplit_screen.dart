import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html; // web-only open
import 'dart:async';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../widgets/animated_amount_input.dart';
import '../widgets/participants_card.dart';
import '../widgets/payer_field.dart';
import '../widgets/split_items_field.dart';
import '../widgets/split_items_modal.dart';
import '../widgets/action_buttons.dart';

class QuickSplitScreen extends StatefulWidget {
  const QuickSplitScreen({super.key});

  @override
  State<QuickSplitScreen> createState() => _QuickSplitScreenState();
}

class _QuickSplitScreenState extends State<QuickSplitScreen> {
  bool _payPressed = false;
  bool _askedPayeeOnce = false;
  String? _lastPayerPrompted;
  String? _lastLoggedInUserId; // Track logged in user ID
  StreamSubscription? _authSubscription;
  String? _cachedShareUrl; // Cache pre share URL a QR kód
  String? _cachedQuicksplitId; // Track pre ktorý quicksplit je URL
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.read<AppState>();
    appState.addListener(_onAppStateChanged);
    
    // Sleduj zmeny prihlásenia len raz
    if (_authSubscription == null) {
      final authService = context.read<AuthService>();
      
      // Načítaj aktuálneho používateľa
      final currentUser = authService.currentUser;
      _lastLoggedInUserId = currentUser?.uid;
      
      // Ak je už prihlásený, načítaj údaje pomocou centralizovanej metódy
      if (currentUser != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          appState.loadUserDataFromFirestore().then((loaded) {
            if (loaded && mounted) {
              // Aplikuj údaje do QuickSplitu
              final fullName = appState.userFullName;
              final iban = appState.userIban;
              if (fullName != null && iban != null) {
                _applyUserData(appState, fullName, iban);
                // applyUserDataToQuickSplit sa už nevolá, lebo _applyUserData to robí cez savePaymentData
              }
              appState.notifyListeners();
            }
          });
        });
      }
      
      // Sleduj zmeny prihlásenia
      _authSubscription = authService.authStateChanges.listen((user) {
        if (!mounted) return;
        
        final currentUserId = user?.uid;
        
        // Ak sa používateľ prihlásil (nový user alebo zmena)
        if (currentUserId != null && currentUserId != _lastLoggedInUserId) {
          _lastLoggedInUserId = currentUserId;
          
          print('DEBUG: User logged in - loading user data');
          
          // Načítaj údaje z účtu pomocou centralizovanej metódy
          appState.loadUserDataFromFirestore().then((loaded) {
            if (loaded && mounted) {
              // Aplikuj údaje do QuickSplitu
              final fullName = appState.userFullName;
              final iban = appState.userIban;
              if (fullName != null && iban != null) {
                _applyUserData(appState, fullName, iban);
                // applyUserDataToQuickSplit sa už nevolá, lebo _applyUserData to robí cez savePaymentData
              }
              appState.notifyListeners();
            }
          });
        } else if (currentUserId == null && _lastLoggedInUserId != null) {
          // Používateľ sa odhlásil
          _lastLoggedInUserId = null;
          
          // Pri odhlásení resetuj QuickSplit - používateľ si musí zadať údaje znova
          print('DEBUG: ========== USER LOGGED OUT - RESETTING QUICKSPLIT ==========');
          appState.resetQuickSplitAfterLogout();
          
          // Zabezpeč, že sa UI aktualizuje OKAMŽITE
          if (mounted) {
            // Force rebuild widgetu
            setState(() {});
            appState.notifyListeners();
            print('DEBUG: UI updated after logout');
          }
        }
      });
    }
  }
  
  @override
  void dispose() {
    try {
      context.read<AppState>().removeListener(_onAppStateChanged);
      _authSubscription?.cancel();
    } catch (_) {}
    super.dispose();
  }
  
  bool _hasShownCompletionNotification = false;
  String? _lastQuicksplitId;
  
  // Táto metóda už nie je potrebná - používa sa centralizovaná loadUserDataFromFirestore()
  
  void _applyUserData(AppState appState, String fullName, String iban) {
    // DÔLEŽITÉ: Skontroluj, či je používateľ skutočne prihlásený
    final authService = context.read<AuthService>();
    final isLoggedIn = authService.currentUser != null;
    
    if (!isLoggedIn) {
      print('DEBUG: User not logged in, skipping _applyUserData');
      return;
    }
    
    print('DEBUG: Applying user data after login: $fullName, $iban');
    
    // POZNÁMKA: Údaje už sú nastavené v AppState cez loadUserDataFromFirestore()
    // Len aplikujme ich do QuickSplitu
    
    // DÔLEŽITÉ: Najprv skontroluj, či už existuje participant s fullName a iban (aby sa nevytvoril duplikát)
    final existingParticipantWithFullName = appState.participants.indexWhere(
      (p) => (p.fullName != null && p.fullName == fullName && p.iban != null && p.iban == iban) ||
             (p.name == fullName && p.iban != null && p.iban == iban) ||
             (p.nickname == fullName && p.iban != null && p.iban == iban),
    );
    
    // Ak už existuje participant s rovnakým fullName a iban, len aktualizuj údaje a skonči
    if (existingParticipantWithFullName != -1) {
      print('DEBUG: Participant with fullName "$fullName" and iban "$iban" already exists at index $existingParticipantWithFullName, skipping _applyUserData');
      // Len aktualizuj currentUserName a payee, ale nepridávaj participant
      appState.setCurrentUserName(fullName);
      appState.setPayee(iban: iban, name: fullName);
      return;
    }
    
    // Nastav currentUserName PRVÉ
    appState.setCurrentUserName(fullName);
    
    // Nastav payee údaje
    appState.setPayee(iban: iban, name: fullName);
    
    // DÔLEŽITÉ: Skontroluj, či už existuje participant s fullName (bez kontroly iban)
    final existingParticipant = appState.participants.indexWhere(
      (p) => p.name == fullName || p.nickname == fullName || (p.fullName != null && p.fullName == fullName),
    );
    
    if (existingParticipant != -1) {
      // Participant už existuje s fullName - len ho aktualizuj
      print('DEBUG: Participant with fullName "$fullName" already exists at index $existingParticipant, upgrading...');
      appState.upgradeParticipant(fullName, fullName: fullName, iban: iban);
    } else {
      // Participant neexistuje s fullName - nájdi "Tvorca Quicksplitu" alebo currentUserName
      final participantsToUpdate = <int>[];
      for (int i = 0; i < appState.participants.length; i++) {
        final participant = appState.participants[i];
        if (participant.name == 'Tvorca Quicksplitu' || 
            participant.nickname == 'Tvorca Quicksplitu' ||
            (appState.currentUserName != null && participant.name == appState.currentUserName)) {
          participantsToUpdate.add(i);
        }
      }
      
      // Aktualizuj len prvého nájdeného participant (aby sa nevytvoril duplikát)
      if (participantsToUpdate.isNotEmpty) {
        final idx = participantsToUpdate.first;
        print('DEBUG: Upgrading participant at index $idx to "$fullName"');
        appState.upgradeParticipant(appState.participants[idx].name, fullName: fullName, iban: iban);
      } else if (appState.participants.isEmpty) {
        // Ak nie je žiadny participant, vytvor nový
        print('DEBUG: No participants found, creating new one...');
        appState.addParticipant(fullName, nickname: fullName);
        appState.upgradeParticipant(fullName, fullName: fullName, iban: iban);
      }
    }
    
    // Aktualizuj payer ak je "Tvorca Quicksplitu" alebo aktuálny používateľ
    if (appState.payer == 'Tvorca Quicksplitu' || (appState.currentUserName != null && appState.payer == appState.currentUserName)) {
      appState.setPayer(fullName);
    }
    
    // DÔLEŽITÉ: Odstráň duplikáty participantov (ak nejaké vznikli)
    // Poznámka: _removeDuplicateParticipants je private, takže použijeme metódu cez AppState
    // Ale AppState už má _removeDuplicateParticipants, ktorá sa volá po savePaymentData
    // Takže duplikáty by sa mali odstrániť automaticky
    
    print('DEBUG: User data applied successfully - name: $fullName, payer: ${appState.payer}, participants: ${appState.participants.map((p) => p.name).toList()}');
  }
  
  void _onAppStateChanged() {
    if (!mounted) return;
    final appState = context.read<AppState>();
    
    // Reset _payPressed keď sa quicksplit uzatvoril alebo je nový
    if (appState.quicksplitId != _lastQuicksplitId) {
      _payPressed = false;
      _lastQuicksplitId = appState.quicksplitId;
      // Reset cache ak sa quicksplit zmenil alebo bol uzavretý
      if (appState.quicksplitId == null || appState.quicksplitId != _cachedQuicksplitId) {
        _cachedShareUrl = null;
        _cachedQuicksplitId = null;
      }
    }
    
    // Ak je quicksplit dokončený a ešte sme nezobrazili notifikáciu
    if (appState.isCompleted && appState.quicksplitId == null && !_hasShownCompletionNotification) {
      _hasShownCompletionNotification = true;
      _payPressed = false; // Reset pri uzatváraní
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Quicksplit bol úspešne uzavretý!'),
              backgroundColor: Color(0xFF10B981),
              duration: Duration(seconds: 3),
            ),
          );
        }
      });
    }
    
    // Reset flag ak je nový quicksplit
    if (appState.quicksplitId != null) {
      _hasShownCompletionNotification = false;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final double horizontalPadding = width <= 420 ? 20 : (width <= 768 ? 32 : 40);
    final double maxContentWidth = width <= 480 ? 420 : (width <= 1024 ? 560 : 720);
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _maybeAskPayee(context),
            const SizedBox(height: 24), // väčšia medzera pred prvým nadpisom
            // Page title with split items button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Pridať platbu',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SplitItemsField(),
              ],
            ),
            const SizedBox(height: 12), // menšia medzera po nadpise
            
            // Amount input section - veľký šedý text
            _buildAmountSection(),
            const SizedBox(height: 32), // väčšia medzera pred ďalším nadpisom
            
            // Split between section
            _buildSplitBetweenSection(),
            const SizedBox(height: 32), // väčšia medzera pred ďalším nadpisom
            
            // Who paid section
            const PayerField(),
            const SizedBox(height: 32), // väčšia medzera nad tlačidlom
            
            // Action buttons - len Zaplatiť tlačidlo
            _buildPayButton(),
            const SizedBox(height: 12),
            // Tlačidlo Preošlé quicksplity
            _buildHistoryButton(),
          ],
        ),
          ),
        ),
      ),
    );
  }
  
  Widget _maybeAskPayee(BuildContext context) {
    final appState = context.watch<AppState>();
    final currentName = appState.currentUserName ?? 'Tvorca Quicksplitu';
    final isCurrentPayer = appState.payer == currentName;
    // Automatické pýtanie platobných údajov je vypnuté.
    // Údaje sa vyžadujú len pri kliknutí na "Zaplatiť" alebo pri pripojení cez link
    // ak používateľ odpovie "Áno" na otázku "Zaplatil si niečo za skupinu?"
    return const SizedBox.shrink();
  }

  Future<void> _askForPayeeDetails(AppState appState) async {
    // DÔLEŽITÉ: Skontroluj, či je používateľ prihlásený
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
      print('DEBUG _askForPayeeDetails: Using existing payee data from quicksplit: $prefillName, $prefillIban');
    } else if (isLoggedIn && appState.hasUserPaymentData) {
      // Ak nie sú údaje v quicksplite, skús použiť údaje z účtu
      prefillName = appState.userFullName ?? '';
      prefillIban = appState.userIban ?? '';
      print('DEBUG _askForPayeeDetails: Using user account data: $prefillName, $prefillIban');
    } else {
      // Ak nie sú žiadne údaje, použij currentUserName ak existuje
      prefillName = appState.currentUserName ?? '';
      prefillIban = '';
      print('DEBUG _askForPayeeDetails: No existing data, using empty/default values');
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
            title: const Text('Nastaviť platobné údaje', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Celé meno',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF929292))),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF5E18EA))),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'IBAN (napr. SK... )',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF929292))),
                    focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF5E18EA))),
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
                    print('DEBUG _askForPayeeDetails: Deleting payee data...');
                    
                    // DÔLEŽITÉ: Vymaž všetky údaje a nastav na "Ty"
                    // 1. Vymaž payee údaje
                    appState.setPayee(iban: '', name: '');
                    
                    // DÔLEŽITÉ: Vymaž aj z localStorage
                    try {
                      html.window.localStorage.remove('quicksplit_payee_data');
                      print('DEBUG _askForPayeeDetails: Cleared payee data from localStorage');
                    } catch (e) {
                      print('ERROR _askForPayeeDetails: Failed to clear localStorage: $e');
                    }
                    
                    // 2. Vymaž údaje z participantov a nastav na "Ty"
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
                  
                  print('DEBUG _askForPayeeDetails: ========== START SAVING DATA ==========');
                  print('DEBUG _askForPayeeDetails: Input - name: "$name", iban: "$iban"');
                  print('DEBUG _askForPayeeDetails: Current state before save:');
                  print('DEBUG _askForPayeeDetails:   quicksplitId: ${appState.quicksplitId}');
                  print('DEBUG _askForPayeeDetails:   currentUserName: ${appState.currentUserName}');
                  print('DEBUG _askForPayeeDetails:   payer: ${appState.payer}');
                  print('DEBUG _askForPayeeDetails:   payeeIban: ${appState.payeeIban}');
                  print('DEBUG _askForPayeeDetails:   payeeName: ${appState.payeeName}');
                  print('DEBUG _askForPayeeDetails:   hasUserPaymentData: ${appState.hasUserPaymentData}');
                  
                  // JEDNODUCHÝ SPÔSOB: Použi novú metódu savePaymentData ktorá uloží všetko naraz
                  print('DEBUG _askForPayeeDetails: ========== START SAVING DATA ==========');
                  
                  // KROK 1: Vytvor quicksplit PRED nastavením údajov, aby sa uložili do Firestore
                  // DÔLEŽITÉ: Quicksplit musí existovať, aby sa údaje uložili do Firestore a boli dostupné pre všetkých
                  print('DEBUG _askForPayeeDetails: Step 1: Ensuring quicksplit exists...');
                  if (appState.quicksplitId == null) {
                    print('DEBUG _askForPayeeDetails: Step 1: quicksplitId is null, creating quicksplit...');
                    await appState.ensureQuickSplitCreated();
                    print('DEBUG _askForPayeeDetails: Step 1: SUCCESS - Quicksplit created: ${appState.quicksplitId}');
                  } else {
                    print('DEBUG _askForPayeeDetails: Step 1: quicksplitId already exists: ${appState.quicksplitId}');
                  }
                  
                  // KROK 2: Ulož všetky údaje naraz (globálne, participantov, payee, Firestore)
                  // DÔLEŽITÉ: Táto metóda automaticky uloží do Firestore, takže údaje budú dostupné pre všetkých používateľov
                  print('DEBUG _askForPayeeDetails: Step 2: Saving all payment data...');
                  
                  // DÔLEŽITÉ: Identifikuj participant, ktorý má byť aktualizovaný
                  // Ak je payer "Tvorca Quicksplitu", nájdi participant s týmto menom
                  String? participantNameToUpdate;
                  if (appState.payer == 'Tvorca Quicksplitu') {
                    // Nájdeme participant, ktorý je "Tvorca Quicksplitu"
                    final tvorcaParticipant = appState.participants.firstWhere(
                      (p) => p.name == 'Tvorca Quicksplitu' || p.nickname == 'Tvorca Quicksplitu',
                      orElse: () => appState.participants.isNotEmpty ? appState.participants.first : Participant(
                        name: 'Tvorca Quicksplitu',
                        selected: true,
                        amount: 0.0,
                        isPaid: false,
                      ),
                    );
                    participantNameToUpdate = tvorcaParticipant.name;
                  } else {
                    participantNameToUpdate = appState.currentUserName ?? appState.payer;
                  }
                  
                  print('DEBUG _askForPayeeDetails: Step 2: participantNameToUpdate: "$participantNameToUpdate"');
                  
                  try {
                    await appState.savePaymentData(
                      fullName: name,
                      iban: iban,
                      participantName: participantNameToUpdate,
                    );
                    print('DEBUG _askForPayeeDetails: Step 2: SUCCESS - All data saved to Firestore');
                    print('DEBUG _askForPayeeDetails:   payeeIban: ${appState.payeeIban}');
                    print('DEBUG _askForPayeeDetails:   payeeName: ${appState.payeeName}');
                    print('DEBUG _askForPayeeDetails:   payer: ${appState.payer}');
                  } catch (e) {
                    print('ERROR _askForPayeeDetails: Step 2: FAILED - $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Chyba pri ukladaní údajov: $e')),
                      );
                    }
                    return;
                  }
                  
                  print('DEBUG _askForPayeeDetails: ========== END SAVING DATA ==========');
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    // DÔLEŽITÉ: Aktualizuj UI aby sa zobrazilo správne tlačidlo
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Údaje boli uložené a sú dostupné pre všetkých')),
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
  
  Widget _buildAmountSection() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        // Vždy zobraz celkovú sumu (nie sumu z položiek)
        final displayAmount = appState.amount;
        final splitAmount = appState.totalSplitItemsAmount;
        final isFullySplit = splitAmount >= appState.amount;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _EditableAmountField(
              amount: displayAmount,
              onAmountChanged: (amount) => appState.setAmount(amount),
            ),
              if (appState.splitItems.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Text(
                        '${appState.splitItems.length} polož${appState.splitItems.length == 1 ? 'ka' : appState.splitItems.length < 5 ? 'ky' : 'iek'}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF5E18EA),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isFullySplit 
                              ? const Color(0xFF10B981).withOpacity(0.2)
                              : const Color(0xFF5E18EA).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isFullySplit 
                                ? const Color(0xFF10B981)
                                : const Color(0xFF5E18EA), 
                            width: 1,
                          ),
                        ),
                        child: Text(
                          isFullySplit 
                              ? '✓ Rozdelené'
                              : '${splitAmount.toStringAsFixed(2)}€ rozdelené',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: isFullySplit 
                                ? const Color(0xFF10B981)
                                : const Color(0xFF5E18EA),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
      },
    );
  }
  
  Widget _buildReceiptScannerButton(BuildContext context) {
    return OutlinedButton(
      onPressed: () => _handleReceiptScan(context),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF5E18EA),
        side: const BorderSide(
          color: Color(0xFF5E18EA),
          width: 2,
          style: BorderStyle.solid,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '📷',
            style: TextStyle(fontSize: 20),
          ),
          SizedBox(width: 8),
          Text(
            'Naskenuj bloček',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
  
  void _handleReceiptScan(BuildContext context) {
    // Pre mobilnú verziu: zatiaľ len placeholder
    // V budúcnosti tu môžeme implementovať kameru + OCR
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '📱',
              style: TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 16),
            const Text(
              'Funkcia bude čoskoro dostupná',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Skenovanie bločku s automatickým rozpoznaním položiek príde v nasledujúcej verzii.',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAmountEditDialog(BuildContext context, AppState appState) {
    final controller = TextEditingController(text: appState.amount.toStringAsFixed(2));
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'Zadať sumu',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*([.,]\d{0,2})?$')),
          ],
          decoration: const InputDecoration(
            hintText: 'Suma v €',
            hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
            filled: true,
            fillColor: Color(0xFF2A2A2A),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFD9D9D9)),
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFD9D9D9)),
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF5E18EA)),
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Zrušiť',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
          TextButton(
            onPressed: () {
              final normalized = controller.text.replaceAll(',', '.');
              final amount = double.tryParse(normalized) ?? 0.0;
              appState.setAmount(amount);
              Navigator.pop(context);
            },
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFF5E18EA)),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSplitBetweenSection() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
            return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rozdeliť medzi',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12), // menšia medzera po nadpise
            ParticipantsCard(
              onAddTap: () async {
                final id = await appState.ensureQuickSplitCreated();
                if (id == null) return;
                
                // Použi cache URL ak existuje a quicksplitId sa nezmenil
                String shareUrl;
                if (_cachedShareUrl != null && _cachedQuicksplitId == id) {
                  shareUrl = _cachedShareUrl!;
                } else {
                  final origin = Uri.base.origin; // http://localhost:8080
                  shareUrl = '$origin/?qs=$id';
                  _cachedShareUrl = shareUrl;
                  _cachedQuicksplitId = id;
                }
                
                _showShareDialog(context, shareUrl);
              },
            ),
          ],
        );
      },
    );
  }
  
  Widget _buildPayButton() {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        // DÔLEŽITÉ: Skontroluj, či je používateľ prihlásený
        final authService = context.read<AuthService>();
        final isLoggedIn = authService.currentUser != null;
        
        final currentName = appState.currentUserName ?? 'Tvorca Quicksplitu';
        // Skontroluj, či som payer - porovnaj mená a prezývky
        // Nájdeme môj participant
        final myParticipant = appState.participants.firstWhere(
          (p) => p.name == currentName || p.nickname == currentName,
          orElse: () => appState.participants.isNotEmpty ? appState.participants.first : Participant(
            name: currentName,
            selected: true,
            amount: 0.0,
            isPaid: false,
          ),
        );
        
        // Skontroluj, či som payer - porovnaj s participant údajmi
        final isPayerMe = appState.payer == currentName || 
                         appState.payer == myParticipant.name ||
                         appState.payer == myParticipant.nickname ||
                         (appState.payer == 'Tvorca Quicksplitu' && 
                          (currentName == 'Tvorca Quicksplitu' || 
                           myParticipant.name == 'Tvorca Quicksplitu' ||
                           myParticipant.nickname == 'Tvorca Quicksplitu'));
        
        // Použij už nájdený myParticipant
        final me = myParticipant;
        
        // DÔLEŽITÉ: Ak nie je žiadny quicksplit (prázdna stránka po resete alebo defaultne)
        if (appState.quicksplitId == null) {
          // Nájdeme payera v participants
          final payer = appState.participants.firstWhere(
            (p) => p.name == appState.payer || p.nickname == appState.payer,
            orElse: () => appState.participants.isNotEmpty ? appState.participants.first : Participant(
              name: appState.payer,
              selected: true,
              amount: 0.0,
              isPaid: false,
            ),
          );
          
          // Kontrola či payer má údaje
          final payerHasData = payer.isVerified && payer.iban != null && payer.iban!.isNotEmpty &&
                              payer.fullName != null && payer.fullName!.isNotEmpty;
          
          // Kontrola či mám ja (neplatiteľ) údaje
          final iHaveData = me.isVerified && me.iban != null && me.iban!.isNotEmpty &&
                           me.fullName != null && me.fullName!.isNotEmpty;
          
          // LOGIKA PODĽA POŽIADAVKY (aj keď quicksplitId je null):
          // 1. Ak som platiteľ a nemám údaje -> "Doplniť údaje"
          if (isPayerMe && !payerHasData) {
            return SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _askForPayeeDetails(appState),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5E18EA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  minimumSize: const Size.fromHeight(58),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(225),
                  ),
                ),
                child: Text(
                  'Doplniť údaje',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 300.ms, duration: 400.ms).slideY(begin: 0.2, end: 0);
          }
          
          // 2. Ak som platiteľ a mám údaje -> skry tlačidlo
          if (isPayerMe && payerHasData) {
            return const SizedBox.shrink();
          }
          
          // 3. Ak nie som platiteľ:
          if (!isPayerMe) {
            // 3a. Ak platiteľ nemá údaje -> skry tlačidlo (čakáme)
            if (!payerHasData) {
              return const SizedBox.shrink();
            }
            
            // 3b. Ak platiteľ má údaje a mám ja údaje -> "Zaplatiť" (ale len ak je quicksplit vytvorený)
            // Pre quicksplitId == null, neplatiteľ nemôže platiť, lebo quicksplit ešte neexistuje
            return const SizedBox.shrink();
          }
          
          // Fallback - skry tlačidlo
          return const SizedBox.shrink();
        }
        
        // Ak je quicksplit aktívny - použij už nájdený myParticipant (už definovaný vyššie)
        // Nájdeme payera v participants
        final payer = appState.participants.firstWhere(
          (p) => p.name == appState.payer || p.nickname == appState.payer,
          orElse: () => appState.participants.isNotEmpty ? appState.participants.first : Participant(
            name: appState.payer,
            selected: true,
            amount: 0.0,
            isPaid: false,
          ),
        );
        
        // Kontrola či payer má údaje
        final payerHasData = payer.isVerified && payer.iban != null && payer.iban!.isNotEmpty &&
                            payer.fullName != null && payer.fullName!.isNotEmpty;
        
        // Kontrola či mám ja (neplatiteľ) údaje
        final iHaveData = me.isVerified && me.iban != null && me.iban!.isNotEmpty &&
                         me.fullName != null && me.fullName!.isNotEmpty;
        
        // LOGIKA PODĽA POŽIADAVKY:
        // 1. Ak som platiteľ a nemám údaje -> "Doplniť údaje"
        if (isPayerMe && !payerHasData) {
          return SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _askForPayeeDetails(appState),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                minimumSize: const Size.fromHeight(58),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(225),
                ),
              ),
              child: Text(
                'Doplniť údaje',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          );
        }
        
        // 2. Ak som platiteľ a mám údaje -> skry tlačidlo
        if (isPayerMe && payerHasData) {
          return const SizedBox.shrink();
        }
        
        // 3. Ak nie som platiteľ:
        if (!isPayerMe) {
          // 3a. Ak platiteľ nemá údaje -> skry tlačidlo (čakáme)
          if (!payerHasData) {
            return const SizedBox.shrink();
          }
          
          // 3b. Ak platiteľ má údaje -> zobraz "Zaplatiť" (DÔLEŽITÉ: aj keď používateľ ešte nemá údaje)
          // Skontroluj či mám čo platiť
          final canPay = me.selected && me.amount > 0 && !me.isPaid;
          
          if (!canPay) {
            // Nemám čo platiť
            return const SizedBox.shrink();
          }
          
          // Môžem platiť - zobraz "Zaplatiť"
          // DÔLEŽITÉ: Tlačidlo sa zobrazí hneď, ako platiteľ vyplní údaje, aj keď používateľ ešte nemá údaje
          String buttonText = _payPressed ? 'Potvrdiť platbu' : 'Zaplatiť';
          Color buttonColor = _payPressed ? const Color(0xFFEF4444) : const Color(0xFF5E18EA);
          
          return SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // DÔLEŽITÉ: Ak používateľ nemá údaje, zobraz dialog na vyplnenie
                if (!iHaveData) {
                  _askForPayeeDetails(appState);
                  return;
                }
                
                // Ak má údaje, pokračuj s platbou
                if (_payPressed) {
                  // Potvrdiť platbu - spusti PayMe proces
                  _handlePayMeForYou();
                  setState(() {
                    _payPressed = false; // Reset po spustení platby
                  });
                } else {
                  setState(() {
                    _payPressed = true;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                minimumSize: const Size.fromHeight(58),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(225),
                ),
              ),
              child: Text(
                buttonText,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          );
        }
        
        // Fallback - skry tlačidlo
        return const SizedBox.shrink();
      },
    );
  }
  
  void _handlePayMeForYou() {
    final appState = context.read<AppState>();
    if (appState.amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadajte sumu väčšiu ako 0'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    final currentName = appState.currentUserName ?? 'Tvorca Quicksplitu';
    final me = appState.participants.firstWhere(
      (p) => p.name == currentName || p.nickname == currentName,
      orElse: () => appState.participants.first,
    );
    final amount = me.selected ? me.amount : 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Žiadna suma na platenie pre „Tvorca Quicksplitu"'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    
    // Nájdeme payera v participants
    final payer = appState.participants.firstWhere(
      (p) => p.name == appState.payer || p.nickname == appState.payer,
      orElse: () => appState.participants.first,
    );
    
    final iban = payer.iban ?? appState.payeeIban;
    final cc = appState.currency;
    final msg = 'Platba za QuickSplit';
    final cn = payer.fullName ?? appState.payeeName;

    // Formátuj IBAN bez medzier a veľkými písmenami
    final formattedIban = iban.replaceAll(' ', '').toUpperCase();
    
    // Validuj že IBAN nie je prázdny
    if (formattedIban.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('IBAN príjemcu nie je nastavený'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    
    // URL encode všetky hodnoty správne (plné URL encodovanie s %20 pre medzery)
    final encodedAmount = amount.toStringAsFixed(2);
    final encodedMsg = msg.isNotEmpty ? Uri.encodeQueryComponent(msg) : '';
    // CN je povinný parameter - použijeme cn ak existuje, inak použijeme fallback
    final cnValue = cn.isNotEmpty ? cn : formattedIban; // fallback na IBAN ak nie je meno
    final encodedCn = Uri.encodeQueryComponent(cnValue);
    
    // PayMe formát: https://payme.sk/?V=1&IBAN=<IBAN>&AM=<suma>&CC=<mena>&MSG=<poznámka>&CN=<meno_príjemcu>
    // CN je povinný parameter, takže ho vždy pridáme
    final queryParams = <String>[];
    queryParams.add('V=1');
    queryParams.add('IBAN=$formattedIban');
    queryParams.add('AM=$encodedAmount');
    queryParams.add('CC=$cc');
    queryParams.add('CN=$encodedCn');
    
    // Pridaj MSG len ak nie je prázdny
    if (encodedMsg.isNotEmpty) {
      queryParams.add('MSG=$encodedMsg');
    }
    
    final urlString = 'https://payme.sk/?${queryParams.join('&')}';
    
    print('PayMe URL: $urlString');
    print('IBAN check: $formattedIban (length: ${formattedIban.length})');
    
    // Otvor PayMe link v novom okne
    _openExternalString(urlString);
    _showPaymentPendingDialog(currentName, amount, formattedIban, cn, cc, msg);
  }

  void _showPaymentPendingDialog(
    String currentName,
    double amount,
    String iban,
    String cn,
    String cc,
    String msg,
  ) {
    double progress = 0.0;
    const totalMs = 60000;
    const tickMs = 100;
    int elapsed = 0;
    Timer? timer;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        timer ??= Timer.periodic(const Duration(milliseconds: tickMs), (t) {
          elapsed += tickMs;
          progress = (elapsed / totalMs).clamp(0.0, 1.0);
          if (elapsed >= totalMs) {
            t.cancel();
            // auto-confirm po minúte
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
            context.read<AppState>().markParticipantPaid(currentName);
          } else {
            // vyžiadaj rebuild dialogu
            (context as Element).markNeedsBuild();
          }
        });

        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Potvrdzujeme platbu', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Po návrate z banky potvrď platbu, alebo počkaj na automatické potvrdenie.', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF2A2A2A),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF5E18EA)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _showPaymentDetails(amount, iban, cn, cc, msg);
              },
              child: const Text('Chcem platobné údaje', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
            TextButton(
              onPressed: () {
                timer?.cancel();
                Navigator.of(context).pop('pay_later');
              },
              child: const Text('Zaplatím neskôr', style: TextStyle(color: Color(0xFF9CA3AF))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5E18EA), foregroundColor: Colors.white),
              onPressed: () {
                timer?.cancel();
                context.read<AppState>().markParticipantPaid(currentName);
                Navigator.of(context).pop();
              },
              child: const Text('Podarilo sa mi zaplatiť'),
            ),
          ],
        );
      },
    ).then((result) {
      timer?.cancel();
      // Ak používateľ stlačil "Zaplatím neskôr", reset _payPressed
      if (result == 'pay_later' && mounted) {
        setState(() {
          _payPressed = false;
        });
      }
    });
  }

  void _showPaymentDetails(double amount, String iban, String cn, String cc, String msg) {
    final formatted = amount.toStringAsFixed(2);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Platobné údaje', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('IBAN', iban),
            const SizedBox(height: 8),
            _kv('Príjemca', cn),
            const SizedBox(height: 8),
            _kv('Suma', '$formatted $cc'),
            const SizedBox(height: 8),
            _kv('Správa', msg),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Zavrieť', style: TextStyle(color: Color(0xFF5E18EA))),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(k, style: const TextStyle(color: Colors.white70)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SelectableText(v, style: const TextStyle(color: Colors.white)),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: v));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Skopírované do schránky')),
            );
          },
          icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          tooltip: 'Kopírovať',
        ),
      ],
    );
  }

  void _showShareDialog(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) {
        // Vytvor QR widget len raz a cachuj ho
        final qrWidget = QrImageView(
          data: url,
          version: QrVersions.auto,
          size: 180,
          backgroundColor: Colors.white,
        );
        
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Zdieľať QuickSplit', style: TextStyle(color: Colors.white)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Center(
                child: GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: url));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link skopírovaný do schránky')),
                    );
                  },
                  child: SizedBox(
                    width: 204,
                    height: 204,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: qrWidget,
                    ),
                  ),
                ),
              ),
            ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link skopírovaný')));
              },
              child: const Text('Kopírovať', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Zavrieť', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _openExternal(Uri url) {
    // Flutter web: otvor do novej karty
    html.window.open(url.toString(), '_blank');
  }
  
  void _openExternalString(String url) {
    // Flutter web: otvor do novej karty priamo z URL stringu
    // Použijeme Uri.parse aby sme mali kontrolu nad formátovaním, ale potom vytvoríme string znovu
    try {
      // Skúsime otvoriť priamo s URL stringom
      html.window.open(url, '_blank');
    } catch (e) {
      print('Error opening PayMe link: $e');
      // Fallback - parse ako URI a znova vytvor string
      final uri = Uri.parse(url);
      html.window.open(uri.toString(), '_blank');
    }
  }
  
  Widget _buildHistoryButton() {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final history = appState.getQuickSplitHistory();
        if (history.isEmpty) {
          return const SizedBox.shrink();
        }
        
        return TextButton(
          onPressed: () => _showHistoryModal(context),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: const Size.fromHeight(50),
          ),
          child: Text(
            'Predošlé quicksplity',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF9CA3AF),
            ),
          ),
        );
      },
    );
  }
  
  void _showHistoryModal(BuildContext context) {
    final appState = context.read<AppState>();
    final history = appState.getQuickSplitHistory();
    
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Predošlé quicksplity',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            if (history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Zatiaľ žiadne ukončené quicksplity',
                  style: TextStyle(color: Color(0xFF9CA3AF)),
                  textAlign: TextAlign.center,
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final item = history[index];
                    final date = DateTime.tryParse(item['completedAt'] ?? '');
                    final amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2A2A),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF929292)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${amount.toStringAsFixed(2)} ${item['currency'] ?? 'EUR'}',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              if (date != null)
                                Text(
                                  '${date.day}.${date.month}.${date.year}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Platca: ${item['payer'] ?? 'Neznámy'}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Účastníci: ${(item['participants'] as List?)?.length ?? 0}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFD9D9D9)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Zavrieť'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableAmountField extends StatefulWidget {
  final double amount;
  final Function(double) onAmountChanged;

  const _EditableAmountField({
    required this.amount,
    required this.onAmountChanged,
  });

  @override
  State<_EditableAmountField> createState() => _EditableAmountFieldState();
}

class _EditableAmountFieldState extends State<_EditableAmountField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isUpdatingFromOutside = false;

  // Formátuj sumu - ak sú centy 0, nezobrazuj desatinné miesta
  String _formatAmount(double amount) {
    if (amount == 0.0) {
      return '0€';
    }
    // Skontroluj či sú desatinné miesta 0
    final rounded = amount.round();
    if ((amount - rounded).abs() < 0.001) {
      return rounded.toString() + '€';
    }
    return amount.toStringAsFixed(2) + '€';
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatAmount(widget.amount),
    );
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
    _controller.addListener(_handleTextChange);
  }

  @override
  void didUpdateWidget(_EditableAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount != widget.amount && !_isUpdatingFromOutside) {
      final currentText = _controller.text.replaceAll('€', '');
      final currentAmount = double.tryParse(currentText.replaceAll(',', '.')) ?? 0.0;
      if ((currentAmount - widget.amount).abs() > 0.01) {
        final newText = _formatAmount(widget.amount);
        final textLength = newText.replaceAll('€', '').length;
        _isUpdatingFromOutside = true;
        _controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: textLength),
        );
        _isUpdatingFromOutside = false;
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTextChange);
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      // Keď získava fokus, ak je tam "0€" alebo "0.00€", vymaž to
      final text = _controller.text.replaceAll('€', '').trim();
      final amount = double.tryParse(text.replaceAll(',', '.')) ?? 0.0;
      
      if (amount == 0.0) {
        // Vymaž nulu, nech používateľ môže začať písať
        _isUpdatingFromOutside = true;
        _controller.value = TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
        _isUpdatingFromOutside = false;
      } else {
        // Ak už je tam nejaká suma, odstráň € aby používateľ mohol pokračovať v písaní
        _isUpdatingFromOutside = true;
        _controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        _isUpdatingFromOutside = false;
      }
    } else {
      // Keď stráca fokus, uprav text a pridaj €
      final text = _controller.text.trim();
      
      if (text.isEmpty) {
        // Ak je text prázdny, nastav na 0€
        _isUpdatingFromOutside = true;
        final newText = '0€';
        _controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length - 1),
        );
        _isUpdatingFromOutside = false;
        widget.onAmountChanged(0.0);
      } else if (text.endsWith(',') || text.endsWith('.')) {
        // Odstráň čiarku/bodku na konci ak za ňou nie je číslo
        final cleanText = text.substring(0, text.length - 1);
        final amount = double.tryParse(cleanText.replaceAll(',', '.')) ?? 0.0;
        
        _isUpdatingFromOutside = true;
        final newText = _formatAmount(amount);
        _controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length - 1),
        );
        _isUpdatingFromOutside = false;
        
        widget.onAmountChanged(amount);
      } else {
        // Zabezpeč, že text je správne formátovaný a pridaj €
        final amount = double.tryParse(text.replaceAll(',', '.')) ?? 0.0;
        _isUpdatingFromOutside = true;
        final newText = _formatAmount(amount);
        _controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length - 1),
        );
        _isUpdatingFromOutside = false;
        widget.onAmountChanged(amount);
      }
    }
  }

  void _handleTextChange() {
    if (_isUpdatingFromOutside) return;

    final text = _controller.text;
    final currentSelection = _controller.selection;
    final currentOffset = currentSelection.baseOffset;
    
    // Zistiť pozíciu kurzora relatívne k číselnej časti (bez €)
    final textBeforeCursor = text.substring(0, currentOffset.clamp(0, text.length));
    final cleanTextBeforeCursor = textBeforeCursor.replaceAll('€', '').trim();
    final relativeOffset = cleanTextBeforeCursor.length;
    
    // Odstráň € z textu
    String cleanText = text.replaceAll('€', '').trim();
    
    // Validuj len čísla a desatinnú čiarku/bodku
    cleanText = cleanText.replaceAll(RegExp(r'[^\d.,]'), '');
    
    // Normalizuj desatinnú čiarku na bodku
    cleanText = cleanText.replaceAll(',', '.');
    
    // Povol len jednu desatinnú bodku
    final parts = cleanText.split('.');
    if (parts.length > 2) {
      // Ak je viac bodiek, spoj všetko okrem prvej časti
      cleanText = '${parts[0]}.${parts.sublist(1).join()}';
    }
    
    // Obmedz desatinné miesta na 2 (len ak už máme desatinnú časť)
    if (parts.length == 2 && parts[1].length > 2) {
      cleanText = '${parts[0]}.${parts[1].substring(0, 2)}';
    }
    
    // DÔLEŽITÉ: Počas písania nezobrazuj € - len čísla
    // Euro sa zobrazí len pri strate fokusu
    final newText = cleanText;
    final newTextLength = newText.length;
    
    // Zachovať pozíciu kurzora - upraviť len ak je mimo platného rozsahu
    int newOffset = relativeOffset.clamp(0, newTextLength);
    
    // Ak sa text zmenil, aktualizuj
    if (newText != text || newOffset != currentOffset) {
      _isUpdatingFromOutside = true;
      
      _controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newOffset),
      );
      
      _isUpdatingFromOutside = false;
      
      // Aktualizuj amount
      if (cleanText.isNotEmpty) {
        final amount = double.tryParse(cleanText) ?? 0.0;
        widget.onAmountChanged(amount);
      } else {
        widget.onAmountChanged(0.0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      style: GoogleFonts.poppins(
        fontSize: 64,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF929292),
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        isDense: true,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
      ],
    );
  }
}
