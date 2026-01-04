import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:html' as html;
import 'dart:convert';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../screens/quicksplit_screen.dart';
import '../screens/pockets_screen.dart';
import '../screens/account_screen.dart';
import '../widgets/feedback_button.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  final GlobalKey _quickKey = GlobalKey();
  final GlobalKey _pocketsKey = GlobalKey();
  final GlobalKey _accountKey = GlobalKey();
  final GlobalKey _barKey = GlobalKey();
  double _indicatorLeft = 0;
  double _indicatorWidth = 0;
  double _barWidth = 0;
  double _trackLeft = 0;
  double _trackWidth = 0;
  double _gap = 24;
  
  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recalculateIndicator(context.read<AppState>().currentPageIndex);
      _handleJoinViaQuery();
    });
  }
  String? _extractQsFromUrl() {
    // 1) Štandardný spôsob: https://domain.tld/?qs=ID
    String? qs = Uri.base.queryParameters['qs'];
    if (qs != null && qs.isNotEmpty) return qs;
    
    // 2) Hash router fallback: https://domain.tld/#/?qs=ID
    // Uri.base.fragment môže obsahovať "/?qs=ID" alebo "?qs=ID"
    final frag = Uri.base.fragment;
    if (frag.isNotEmpty) {
      try {
        final normalized = frag.startsWith('/') ? frag : '/$frag';
        final fragUri = Uri.parse(normalized);
        qs = fragUri.queryParameters['qs'];
        if (qs != null && qs.isNotEmpty) return qs;
      } catch (_) {}
    }
    
    // 3) Posledná šanca – ak by niektoré webview manipulovalo URL, skús hrubý parse
    try {
      final href = html.window.location.href;
      final idx = href.indexOf('?');
      if (idx != -1) {
        final query = href.substring(idx + 1);
        final asUri = Uri.parse('?$query');
        qs = asUri.queryParameters['qs'];
        if (qs != null && qs.isNotEmpty) return qs;
      }
    } catch (_) {}
    
    return null;
  }
  void _handleJoinViaQuery() async {
    final qs = _extractQsFromUrl();
    if (qs == null || qs.isEmpty) {
      // Ak nie je query parameter qs, je to tvorca quicksplitu
      _handleCreatorFlow();
      return;
    }
    final appState = context.read<AppState>();
    // Najprv sa pripoj a načítaj dáta z DB, až potom sa pýtaj prezývku
    if (appState.quicksplitId != qs) {
      appState.connectToQuickSplit(qs);
      // počkaj na prvý snapshot, aby sa lokálny stav naplnil
      try {
        await context.read<FirebaseService>().watchQuickSplit(qs).firstWhere((d) => d != null);
      } catch (_) {}
    }
    
    // Pre pridávajúcich sa používateľov - skontroluj, či už má uložené meno v localStorage
    String? trimmed;
    
    // Skús načítať currentUserName z localStorage
    final savedCurrentUserName = appState.currentUserName;
    if (savedCurrentUserName != null && savedCurrentUserName.isNotEmpty) {
      // Ak už má uložené meno, použij ho
      trimmed = savedCurrentUserName;
      print('DEBUG _handleJoinViaQuery: Using saved currentUserName from localStorage: $trimmed');
    } else {
      // Ak nemá uložené meno, pýtaj sa
      final nickname = await _askForNickname();
      if (nickname == null || nickname.trim().isEmpty) return;
      trimmed = nickname.trim();
    }
    
    appState.setCurrentUserName(trimmed);
    
    // pridaj lokálne len ak ešte neexistuje
    final already = appState.participants.any((p) => p.name.trim() == trimmed || p.nickname == trimmed);
    if (!already) {
      // neprerátavať sumu do DB z tohto klienta, nech serverová verzia ostane
      appState.addParticipant(trimmed, sync: false, nickname: trimmed);
    }
    
    // zapíš do Firestore
    await context.read<FirebaseService>().addParticipantToQuickSplit(qs, {
      'name': trimmed,
      'selected': true,
      'amount': 0.0,
      'authLevel': 'AuthLevel.anonymous',
      'nickname': trimmed,
      'iban': null,
      'fullName': null,
    });
  }
  
  void _handleCreatorFlow() async {
    final appState = context.read<AppState>();
    final authService = context.read<AuthService>();
    
    // Ak sme už pýtali, netreba znovu
    if (appState.hasShownInitialPrompt) return;
    
    appState.markInitialPromptShown();
    
    // DÔLEŽITÉ: Najprv skús načítať údaje z Firestore (ak je prihlásený)
    final isLoggedIn = authService.currentUser != null;
    if (isLoggedIn) {
      // Načítaj údaje z Firestore
      final loaded = await appState.loadUserDataFromFirestore();
      if (loaded) {
        print('DEBUG _handleCreatorFlow: User data loaded from Firestore');
      }
    }
    
    // Skontroluj či má používateľ údaje (z globálnych premenných alebo z Firestore)
    final hasPaymentData = appState.hasUserPaymentData;
    
    // DÔLEŽITÉ: Skontroluj aj payee údaje (zachované z predchádzajúceho quicksplitu)
    final hasPayeeData = appState.payeeIban.isNotEmpty && 
                        appState.payeeIban.startsWith('SK') &&
                        appState.payeeName.isNotEmpty;
    
    // Ak má údaje (z účtu alebo z payee), použij ich automaticky a NEPÝTAJ SA
    if (hasPaymentData) {
      final fullName = appState.userFullName!;
      final iban = appState.userIban!;
      
      // Automaticky nastav údaje bez pýtania sa
      appState.setCurrentUserName(fullName);
      appState.setPayee(iban: iban, name: fullName);
      
      // Upgrade participant na verified úroveň
      if (appState.participants.isNotEmpty) {
        appState.upgradeParticipant('Tvorca Quicksplitu', fullName: fullName, iban: iban);
      }
      
      print('DEBUG: Auto-loaded payment data from account (no prompt): $fullName, $iban');
      return; // Nepýtaj sa nič, údaje už máme
    } else if (hasPayeeData) {
      // Ak má payee údaje (zachované z predchádzajúceho quicksplitu), použij ich
      final fullName = appState.payeeName;
      final iban = appState.payeeIban;
      
      // Automaticky nastav údaje bez pýtania sa
      appState.setCurrentUserName(fullName);
      
      // Upgrade participant na verified úroveň
      if (appState.participants.isNotEmpty) {
        appState.upgradeParticipant('Tvorca Quicksplitu', fullName: fullName, iban: iban);
      }
      
      print('DEBUG: Auto-loaded payment data from preserved payee (no prompt): $fullName, $iban');
      return; // Nepýtaj sa nič, údaje už máme
    }
    
    // Ak nemá údaje, NEPÝTAJ SA na nič - len nech má "Tvorca Quicksplitu" ako default
    // Používateľ môže použiť button "Doplniť údaje" dole
    print('DEBUG: No payment data found, using default "Tvorca Quicksplitu" without prompt');
  }

  Future<String?> _askForNickname() async {
    final controller = TextEditingController();
    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Tvoja prezývka', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Zadaj prezývku',
              hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF929292)),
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
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Pokračovať', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _askForCreatorVerification() async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Zvyšovaná úroveň overenia', style: TextStyle(color: Colors.white, fontSize: 18)),
          content: const Text(
            'Ak si platič a chceš platiť cez Quicksplit, zadáme teraz tvoje platobné údaje (IBAN a celé meno). Môžeš to preskočiť a pridať len prezývku.',
            style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                side: const BorderSide(color: Color(0xFFD9D9D9)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('Len prezývka', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('Platobné údaje', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    ) ?? false;
  }
  
  Future<String?> _askForCreatorNickname() async {
    final controller = TextEditingController();
    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Tvoja prezývka', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Zadaj prezývku',
              hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF929292)),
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
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Pokračovať', style: TextStyle(color: Color(0xFF5E18EA))),
            ),
          ],
        );
      },
    );
  }
  
  Future<void> _askForCreatorPaymentDetails(AppState appState, {bool prefillFromAccount = false}) async {
    // Skús naplniť údaje z účtu ak existujú
    String? prefilledName;
    String? prefilledIban;
    
    if (prefillFromAccount) {
      if (appState.hasUserPaymentData) {
        prefilledName = appState.userFullName;
        prefilledIban = appState.userIban;
      }
    }
    
    final nameController = TextEditingController(text: prefilledName ?? '');
    final ibanController = TextEditingController(text: prefilledIban ?? '');
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Platobné údaje', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Zadaj svoje údaje pre platbu cez Quicksplit',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Celé meno (meno a priezvisko)',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'IBAN',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
              TextButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  
                  // Validácia
                  if (name.isEmpty || name.length < 3) {
                    setState(() => error = 'Zadaj celé meno (min. 3 znaky)');
                    return;
                  }
                  
                  if (!iban.startsWith('SK') || iban.length < 24) {
                    setState(() => error = 'Zadaj platný slovenský IBAN');
                    return;
                  }
                  
                  // JEDNODUCHÝ SPÔSOB: Použi novú metódu savePaymentData ktorá uloží všetko naraz
                  try {
                    final currentUserName = appState.currentUserName ?? 'Tvorca Quicksplitu';
                    await appState.savePaymentData(
                      fullName: name,
                      iban: iban,
                      participantName: currentUserName,
                    );
                    print('DEBUG: Payment data saved from creator flow: $name, $iban');
                  } catch (e) {
                    print('ERROR: Failed to save payment data: $e');
                  }
                  
                  Navigator.pop(context);
                },
                child: const Text('Uložiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _askIfPaidForGroup() async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Zaplatil si niečo za skupinu?', style: TextStyle(color: Colors.white, fontSize: 18)),
          content: const Text(
            'Ak si zaplatil nejaké výdavky za skupinu, zadáš teraz svoje platobné údaje pre prípadný refund.',
            style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                side: const BorderSide(color: Color(0xFFD9D9D9)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('Nie, nezaplatil som', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFF5E18EA),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text('Áno, zaplatil som', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    ) ?? false;
  }

  Future<void> _askForPaymentDetailsAfterJoin(AppState appState, String nickname) async {
    final nameController = TextEditingController(text: nickname);
    final ibanController = TextEditingController();
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Platobné údaje', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Zadaj svoje údaje pre prípadný refund výdavkov',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Celé meno (meno a priezvisko)',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ibanController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'IBAN',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF929292)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF5E18EA)),
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Zrušiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
              TextButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final iban = ibanController.text.replaceAll(' ', '').toUpperCase();
                  
                  // Validácia
                  if (name.isEmpty || name.length < 3) {
                    setState(() => error = 'Zadaj celé meno (min. 3 znaky)');
                    return;
                  }
                  
                  if (!iban.startsWith('SK') || iban.length < 24) {
                    setState(() => error = 'Zadaj platný slovenský IBAN');
                    return;
                  }
                  
                  // Nastav platobné údaje
                  appState.renameCurrentUser(name);
                  appState.setPayee(iban: iban, name: name);
                  Navigator.pop(context);
                },
                child: const Text('Uložiť', style: TextStyle(color: Color(0xFF5E18EA))),
              ),
            ],
          ),
        );
      },
    );
  }
  
  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    // Po každom rebuilde (napr. zmena šírky okna) prepočítaj pozície indikátora
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recalculateIndicator(context.read<AppState>().currentPageIndex);
    });
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                const SizedBox(height: 16),
                // Navigation headings with underline indicator
                _buildNavigationHeadings(),
                // Page content with animations
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) {
                      context.read<AppState>().setCurrentPage(index);
                      _recalculateIndicator(index);
                    },
                    children: const [
                      QuickSplitScreen(),
                      PocketsScreen(),
                      AccountScreen(),
                    ],
                  ),
                ),
              ],
            ),
            // Feedback button
            const FeedbackButton(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildNavigationHeadings() {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        final activeIndex = appState.currentPageIndex.clamp(0, 2);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: const Color(0xFF141414),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                            context.read<AppState>().setCurrentPage(0);
                            _recalculateIndicator(0);
                          },
                          child: Text(
                            key: _quickKey,
                            'QuickSplit',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(1, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                            context.read<AppState>().setCurrentPage(1);
                            _recalculateIndicator(1);
                          },
                          child: Text(
                            key: _pocketsKey,
                            'Pockets',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                            context.read<AppState>().setCurrentPage(2);
                            _recalculateIndicator(2);
                          },
                          child: Text(
                            key: _accountKey,
                            'Účet',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // baseline (celá čiara) + fialový indikátor pod aktívnym
                  SizedBox(
                    height: 3,
                    child: Stack(
                      key: _barKey,
                      children: [
                        // Biela baseline len v rozsahu, kde sa fialová môže pohybovať
                        Positioned(
                          left: _trackLeft,
                          top: 0,
                          child: Container(
                            width: _trackWidth,
                            height: 3,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9D9D9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          left: _indicatorLeft,
                          top: 0,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            width: _indicatorWidth,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFF5E18EA),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _recalculateIndicator(int index) {
    // Počkaj na layout a potom zmeriame šírku a pozíciu aktívneho nadpisu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final containerContext = _barKey.currentContext;
      final quickContext = _quickKey.currentContext;
      final pocketsContext = _pocketsKey.currentContext;
      final accountContext = _accountKey.currentContext;
      if (containerContext == null || quickContext == null || pocketsContext == null || accountContext == null) return;
      
      final RenderBox containerBox = containerContext.findRenderObject() as RenderBox;
      final RenderBox? activeBox = index == 0 ? quickContext.findRenderObject() as RenderBox?
          : index == 1 ? pocketsContext.findRenderObject() as RenderBox?
          : accountContext.findRenderObject() as RenderBox?;
      
      if (activeBox == null) return;
      
      final Offset activeGlobal = activeBox.localToGlobal(Offset.zero);
      final Offset containerGlobal = containerBox.localToGlobal(Offset.zero);
      final double containerWidth = containerBox.size.width;
      final double activeWidth = activeBox.size.width;
      final double activeLeft = activeGlobal.dx - containerGlobal.dx;
      final double activeCenter = activeLeft + activeWidth / 2;

      // Zmeraj centrá všetkých troch nadpisov
      final RenderBox quickBox = quickContext.findRenderObject() as RenderBox;
      final RenderBox pocketsBox = pocketsContext.findRenderObject() as RenderBox;
      final RenderBox accountBox = accountContext.findRenderObject() as RenderBox;
      final double quickLeft = quickBox.localToGlobal(Offset.zero).dx - containerGlobal.dx;
      final double pocketsLeft = pocketsBox.localToGlobal(Offset.zero).dx - containerGlobal.dx;
      final double accountLeft = accountBox.localToGlobal(Offset.zero).dx - containerGlobal.dx;
      final double quickCenter = quickLeft + quickBox.size.width / 2;
      final double pocketsCenter = pocketsLeft + pocketsBox.size.width / 2;
      final double accountCenter = accountLeft + accountBox.size.width / 2;

      // Pevná (responzívna) šírka indikátora: širší než texty, ale nezávislý od nich
      double indicatorWidth = (containerWidth * 0.35).clamp(100, 200);

      // Baseline/trasa sa rozťahuje od prvého po posledný nadpis
      final double half = indicatorWidth / 2;
      double trackLeft = (quickCenter - half).clamp(0, containerWidth);
      double trackRight = (accountCenter + half).clamp(0, containerWidth);
      if (trackRight < trackLeft) {
        final tmp = trackLeft;
        trackLeft = trackRight;
        trackRight = tmp;
      }
      final double trackWidth = (trackRight - trackLeft).clamp(0, containerWidth);

      // Cieľová pozícia indikátora je centrovaná pod aktívnym nadpisom, ale v rámci tracku
      double targetLeft = (activeCenter - indicatorWidth / 2);
      if (targetLeft < trackLeft) targetLeft = trackLeft;
      if (targetLeft + indicatorWidth > trackRight) targetLeft = trackRight - indicatorWidth;

      setState(() {
        _indicatorWidth = indicatorWidth;
        _indicatorLeft = targetLeft;
        _barWidth = containerWidth;
        _trackLeft = trackLeft;
        _trackWidth = trackWidth;
        // Medzera medzi nadpismi - rovnomerne rozložená
        final double totalTextWidth = quickBox.size.width + pocketsBox.size.width + accountBox.size.width;
        final double available = (containerWidth - totalTextWidth).clamp(0, containerWidth);
        final double targetGap = (available / 2).clamp(16, containerWidth / 4);
        _gap = targetGap;
      });
    });
  }
}
