import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'dart:async';
import 'dart:convert';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import 'dart:html' as html;

class AppState extends ChangeNotifier {
  final FirebaseService _firebaseService;
  AuthService? _authService; // Voliteľný AuthService pre získanie userId
  String? _quicksplitId; // id dokumentu v quicksplits
  bool _createdAfterFirstChange = false; // vytvoriť až pri prvej zmene defaultnej sumy
  StreamSubscription<Map<String, dynamic>?>? _watchSub;

  AppState({required FirebaseService firebaseService, AuthService? authService}) 
      : _firebaseService = firebaseService,
        _authService = authService {
    _calculateAmounts();
    // DÔLEŽITÉ: Načítaj payee údaje z localStorage pri štarte
    _loadPayeeDataFromLocalStorage();
    // DÔLEŽITÉ: Načítaj quicksplit údaje z localStorage pri štarte
    _loadQuickSplitDataFromLocalStorage();
    // NENAČÍTAVAJ údaje pri štarte - počkaj na prihlásenie
    // Údaje sa načítajú len ak je používateľ prihlásený
  }
  
  // Načítaj payee údaje z localStorage
  void _loadPayeeDataFromLocalStorage() {
    try {
      final payeeDataJson = html.window.localStorage['quicksplit_payee_data'];
      if (payeeDataJson != null && payeeDataJson.isNotEmpty) {
        final payeeData = jsonDecode(payeeDataJson) as Map<String, dynamic>;
        final iban = payeeData['iban'] as String?;
        final name = payeeData['name'] as String?;
        
        if (iban != null && iban.isNotEmpty && name != null && name.isNotEmpty) {
          _payeeIban = iban;
          _payeeName = name;
          print('DEBUG _loadPayeeDataFromLocalStorage: Loaded payee data from localStorage - name: "$name", iban: "$iban"');
        }
      }
    } catch (e) {
      print('ERROR _loadPayeeDataFromLocalStorage: Failed to load from localStorage: $e');
    }
  }
  
  // Ulož payee údaje do localStorage
  void _savePayeeDataToLocalStorage() {
    try {
      if (_payeeIban.isNotEmpty && _payeeName.isNotEmpty) {
        final payeeData = {
          'iban': _payeeIban,
          'name': _payeeName,
        };
        html.window.localStorage['quicksplit_payee_data'] = jsonEncode(payeeData);
        print('DEBUG _savePayeeDataToLocalStorage: Saved payee data to localStorage - name: "$_payeeName", iban: "$_payeeIban"');
      } else {
        // Ak sú údaje prázdne, vymaž z localStorage
        html.window.localStorage.remove('quicksplit_payee_data');
        print('DEBUG _savePayeeDataToLocalStorage: Cleared payee data from localStorage');
      }
    } catch (e) {
      print('ERROR _savePayeeDataToLocalStorage: Failed to save to localStorage: $e');
    }
  }
  
  // Načítaj quicksplit údaje z sessionStorage (pre každú session/okno samostatne)
  // DÔLEŽITÉ: Pre tvorcu načíta všetko, pre pridávaných len currentUserName
  void _loadQuickSplitDataFromLocalStorage() {
    try {
      // Skontroluj, či používateľ je tvorca (nie je query parameter qs)
      final uri = Uri.base;
      final qs = uri.queryParameters['qs'];
      
      final quicksplitDataJson = html.window.sessionStorage['quicksplit_data'];
      if (quicksplitDataJson == null || quicksplitDataJson.isEmpty) {
        return;
      }
      
      final quicksplitData = jsonDecode(quicksplitDataJson) as Map<String, dynamic>;
      
      // Ak je query parameter qs, používateľ nie je tvorca - načítaj len jeho údaje
      if (qs != null && qs.isNotEmpty) {
        // Pre pridávaných: načítaj len currentUserName
        final currentUserName = quicksplitData['currentUserName'] as String?;
        if (currentUserName != null && currentUserName.isNotEmpty) {
          _currentUserName = currentUserName;
          print('DEBUG _loadQuickSplitDataFromLocalStorage: Loaded currentUserName for joined user: $currentUserName');
        }
        
        notifyListeners();
        return;
      }
      
      // Pre tvorcu: načítaj všetko
      // Načítaj sumu
      final amount = (quicksplitData['amount'] as num?)?.toDouble();
      if (amount != null && amount > 0) {
        _amount = amount;
        print('DEBUG _loadQuickSplitDataFromLocalStorage: Loaded amount: $amount');
      }
      
      // Načítaj participants
      final participantsData = quicksplitData['participants'] as List<dynamic>?;
      if (participantsData != null && participantsData.isNotEmpty) {
        _participants = participantsData.map((e) {
          final authLevelStr = e['authLevel'] as String?;
          AuthLevel authLevel = AuthLevel.anonymous;
          if (authLevelStr == 'AuthLevel.verified') {
            authLevel = AuthLevel.verified;
          }
          return Participant(
            name: e['name'] as String? ?? '',
            selected: e['selected'] as bool? ?? true,
            amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
            isPaid: e['isPaid'] as bool? ?? false,
            authLevel: authLevel,
            iban: e['iban'] as String?,
            fullName: e['fullName'] as String?,
            nickname: e['nickname'] as String?,
          );
        }).toList();
        print('DEBUG _loadQuickSplitDataFromLocalStorage: Loaded ${_participants.length} participants');
      }
      
      // Načítaj payer
      final payer = quicksplitData['payer'] as String?;
      if (payer != null && payer.isNotEmpty) {
        _payer = payer;
        print('DEBUG _loadQuickSplitDataFromLocalStorage: Loaded payer: $payer');
      }
      
      // Načítaj currentUserName
      final currentUserName = quicksplitData['currentUserName'] as String?;
      if (currentUserName != null && currentUserName.isNotEmpty) {
        _currentUserName = currentUserName;
        print('DEBUG _loadQuickSplitDataFromLocalStorage: Loaded currentUserName: $currentUserName');
      }
      
      // Načítaj quicksplitId (ak existuje)
      final quicksplitId = quicksplitData['quicksplitId'] as String?;
      if (quicksplitId != null && quicksplitId.isNotEmpty) {
        // NENASTAVUJ _quicksplitId priamo - nech sa načíta z Firestore ak existuje
        // _quicksplitId = quicksplitId;
        print('DEBUG _loadQuickSplitDataFromLocalStorage: Found quicksplitId in sessionStorage: $quicksplitId (will be loaded from Firestore if exists)');
      }
      
      // Prepočítaj sumy
      _calculateAmounts();
      notifyListeners();
    } catch (e) {
      print('ERROR _loadQuickSplitDataFromLocalStorage: Failed to load from sessionStorage: $e');
    }
  }
  
  // Ulož quicksplit údaje do sessionStorage (pre každú session/okno samostatne)
  void _saveQuickSplitDataToLocalStorage() {
    try {
      final quicksplitData = {
        'amount': _amount,
        'participants': _participants.map((p) => {
          'name': p.name,
          'selected': p.selected,
          'amount': p.amount,
          'isPaid': p.isPaid,
          'authLevel': p.authLevel.toString(),
          'iban': p.iban,
          'fullName': p.fullName,
          'nickname': p.nickname,
        }).toList(),
        'payer': _payer,
        'currentUserName': _currentUserName,
        'quicksplitId': _quicksplitId,
      };
      html.window.sessionStorage['quicksplit_data'] = jsonEncode(quicksplitData);
      print('DEBUG _saveQuickSplitDataToLocalStorage: Saved quicksplit data to sessionStorage - amount: $_amount, participants: ${_participants.length}, payer: $_payer');
    } catch (e) {
      print('ERROR _saveQuickSplitDataToLocalStorage: Failed to save to sessionStorage: $e');
    }
  }
  
  // Metóda na nastavenie AuthService (ak sa pridá neskôr)
  void setAuthService(AuthService authService) {
    _authService = authService;
  }

  @override
  void dispose() {
    _watchSub?.cancel();
    super.dispose();
  }
  int _currentPageIndex = 0;
  
  int get currentPageIndex => _currentPageIndex;
  
  void setCurrentPage(int index) {
    _currentPageIndex = index;
    notifyListeners();
  }
  
  // Globálne používateľské údaje - JEDEN IBAN, JEDNO MENO pre celú appku
  String? _userFullName; // Celé meno používateľa (z Firestore alebo manuálne zadané)
  String? _userIban; // IBAN používateľa (z Firestore alebo manuálne zadaný)
  
  // QuickSplit data
  double _amount = 0.0; // Počiatočná suma
  List<Participant> _participants = [
    Participant(name: 'Tvorca Quicksplitu', selected: true, amount: 0.0, isPaid: false, nickname: 'Tvorca Quicksplitu'),
  ];
  String _payer = 'Tvorca Quicksplitu';
  bool _hasShownInitialPrompt = false; // pre sledovanie či sme už pýtali pri prvom otvorení
  List<SplitItem> _splitItems = [];
  // PayMe konfigurácia príjemcu – vyplní tvorca pri prvom vstupe
  String _payeeIban = '';
  String _payeeName = '';
  String _currency = 'EUR';
  String? _currentUserName;
  bool _hasChangedAmount = false;
  
  // Getters pre globálne údaje
  String? get userFullName => _userFullName;
  String? get userIban => _userIban;
  
  // CENTRALIZOVANÁ METÓDA: Nastav globálne údaje používateľa
  // Ak je používateľ prihlásený, uloží aj do Firestore
  // Ak nie je prihlásený, uloží len lokálne
  Future<void> setUserData({String? fullName, String? iban}) async {
    print('DEBUG setUserData: ========== START ==========');
    print('DEBUG setUserData: Input - fullName: "$fullName", iban: "$iban"');
    print('DEBUG setUserData: Before - _userFullName: "$_userFullName", _userIban: "$_userIban"');
    
    // Nastav lokálne údaje
    _userFullName = fullName;
    _userIban = iban;
    print('DEBUG setUserData: After - _userFullName: "$_userFullName", _userIban: "$_userIban"');
    
    // Ak je používateľ prihlásený, uloží aj do Firestore
    final isLoggedIn = _authService?.currentUser != null;
    if (isLoggedIn && fullName != null && iban != null && fullName.isNotEmpty && iban.isNotEmpty) {
      try {
        final userId = _authService!.currentUser!.uid;
        final firebaseService = FirebaseService();
        await firebaseService.updateUserProfile(userId, {
          'fullName': fullName,
          'iban': iban,
          'email': _authService!.currentUser!.email,
        });
        print('DEBUG setUserData: Data saved to Firestore for user: $userId');
      } catch (e) {
        print('ERROR setUserData: Failed to save to Firestore: $e');
        // Pokračuj aj keď Firestore zlyhá - údaje sú uložené lokálne
      }
    } else {
      print('DEBUG setUserData: User not logged in or data incomplete, saved locally only');
    }
    
    print('DEBUG setUserData: hasUserPaymentData: $hasUserPaymentData');
    notifyListeners();
    print('DEBUG setUserData: ========== END ==========');
  }
  
  // CENTRALIZOVANÁ METÓDA: Načítaj údaje z Firestore (ak je prihlásený)
  // Vráti true ak sa údaje načítali, false ak nie
  Future<bool> loadUserDataFromFirestore() async {
    print('DEBUG loadUserDataFromFirestore: ========== START ==========');
    final isLoggedIn = _authService?.currentUser != null;
    if (!isLoggedIn) {
      print('DEBUG loadUserDataFromFirestore: User not logged in, skipping');
      print('DEBUG loadUserDataFromFirestore: ========== END (NOT LOGGED IN) ==========');
      return false;
    }
    
    try {
      final userId = _authService!.currentUser!.uid;
      final firebaseService = FirebaseService();
      final firestoreData = await firebaseService.getUserProfileFromFirestore(userId);
      
      if (firestoreData != null) {
        final fullName = firestoreData['fullName'] as String?;
        final iban = firestoreData['iban'] as String?;
        
        // Skontroluj, či máme platné údaje
        if (fullName != null && 
            fullName.isNotEmpty && 
            iban != null && 
            iban.isNotEmpty &&
            iban.startsWith('SK')) {
          // Skontroluj, či IBAN nie je testovací/placeholder
          final isTestIban = iban.contains('1234567890') || 
                            iban == 'SK1200000000000000000000' ||
                            (iban.contains('0000') && iban.length == 24 && iban.replaceAll('0', '').length < 4);
          
          if (!isTestIban) {
            // Nastav lokálne údaje (bez ukladania do Firestore, lebo už sú tam)
            _userFullName = fullName;
            _userIban = iban;
            
            // DÔLEŽITÉ: Nastav currentUserName na fullName, ak je null alebo "Tvorca Quicksplitu"
            if (_currentUserName == null || _currentUserName == 'Tvorca Quicksplitu') {
              _currentUserName = fullName;
              print('DEBUG loadUserDataFromFirestore: currentUserName set to: $fullName');
            }
            
            notifyListeners();
            print('DEBUG loadUserDataFromFirestore: Data loaded from Firestore: $fullName, $iban');
            print('DEBUG loadUserDataFromFirestore: ========== END (SUCCESS) ==========');
            return true;
          } else {
            print('DEBUG loadUserDataFromFirestore: Test IBAN detected, skipping: $iban');
          }
        }
      }
    } catch (e) {
      print('ERROR loadUserDataFromFirestore: Failed to load from Firestore: $e');
    }
    
    print('DEBUG loadUserDataFromFirestore: No valid data found in Firestore');
    print('DEBUG loadUserDataFromFirestore: ========== END (NO DATA) ==========');
    return false;
  }
  
  // Vymaž globálne údaje používateľa
  void clearUserData() {
    _userFullName = null;
    _userIban = null;
    notifyListeners();
    print('DEBUG: User data cleared');
  }
  
  double get amount => _amount;
  List<Participant> get participants => _participants;
  String get payer => _payer;
  List<SplitItem> get splitItems => _splitItems;
  String get payeeIban => _payeeIban;
  String get payeeName => _payeeName;
  String get currency => _currency;
  String? get currentUserName => _currentUserName;
  bool get hasChangedAmount => _hasChangedAmount;
  bool get hasShownInitialPrompt => _hasShownInitialPrompt;
  void markInitialPromptShown() {
    _hasShownInitialPrompt = true;
    notifyListeners();
  }

  void setCurrentUserName(String? name) {
    _currentUserName = name;
    notifyListeners();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
  }

  void setPayee({required String iban, String? name, String? currency}) {
    print('DEBUG setPayee: ========== START ==========');
    print('DEBUG setPayee: Input - iban: "$iban", name: "$name", currency: "$currency"');
    print('DEBUG setPayee: Before - _payeeIban: "$_payeeIban", _payeeName: "$_payeeName", _payer: "$_payer"');
    print('DEBUG setPayee: _quicksplitId: $_quicksplitId');
    _payeeIban = iban;
    if (name != null) {
      _payeeName = name;
      // Ak je payer aktuálny používateľ, zmeň payer na name
      final currentName = _currentUserName ?? 'Tvorca Quicksplitu';
      if (_payer == currentName || _payer == 'Tvorca Quicksplitu') {
        _payer = name;
      }
    }
    if (currency != null) _currency = currency;
    
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätali aj po reload
    _savePayeeDataToLocalStorage();
    
    print('DEBUG setPayee: After - _payeeIban: "$_payeeIban", _payeeName: "$_payeeName", _payer: "$_payer"');
    notifyListeners();
    print('DEBUG setPayee: Calling _updateQuickSplit()...');
    _updateQuickSplit();
    print('DEBUG setPayee: ========== END ==========');
  }
  
  void setAmount(double amount) {
    // Ak existujú položky a nová suma je menšia ako súčet položiek, uprav položky
    if (_splitItems.isNotEmpty && amount < totalSplitItemsAmount) {
      // Skráť položky proporcionálne alebo odstráň najnovšie
      final currentTotal = totalSplitItemsAmount;
      final ratio = amount / currentTotal;
      
      // Proporcionálne uprav všetky položky
      for (var item in _splitItems) {
        item.amount = (item.amount * ratio).clamp(0.0, amount);
      }
    }
    _amount = amount;
    _calculateAmounts();
    notifyListeners();
    _persistQuickSplit();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
    if (!_hasChangedAmount) {
      _hasChangedAmount = true;
      notifyListeners();
    }
  }
  
  void setPayer(String payer, {bool shouldPromptForVerification = true}) {
    print('DEBUG setPayer: ========== START ==========');
    print('DEBUG setPayer: New payer: "$payer", shouldPromptForVerification: $shouldPromptForVerification');
    final oldPayer = _payer;
    print('DEBUG setPayer: Old payer: "$oldPayer"');
    _payer = payer;
    
    // DÔLEŽITÉ: Skontroluj, či participant pre nového platiteľa existuje
    // Ak neexistuje, vytvor ho (ale len ak nie je to "Tvorca Quicksplitu" - ten už existuje)
    if (payer != 'Tvorca Quicksplitu') {
      final payerExists = _participants.any((p) => 
        p.name == payer || p.nickname == payer);
      
      if (!payerExists) {
        print('DEBUG setPayer: Payer "$payer" does not exist, creating participant...');
        addParticipant(payer, sync: false, nickname: payer);
      } else {
        print('DEBUG setPayer: Payer "$payer" already exists in participants');
      }
    }
    
    // DÔLEŽITÉ: Aktualizuj payee údaje z participant údajov nového platiteľa
    // Nájdeme participant, ktorý je nový platiteľ
    final payerParticipant = _participants.firstWhere(
      (p) => p.name == payer || p.nickname == payer,
      orElse: () => _participants.isNotEmpty ? _participants.first : Participant(
        name: payer,
        selected: true,
        amount: 0.0,
        isPaid: false,
      ),
    );
    
    // Aktualizuj payee údaje z participant údajov
    // DÔLEŽITÉ: Nechaj payee údaje zachované, ak nový platiteľ nemá údaje
    // Len aktualizuj, ak nový platiteľ má údaje
    if (payerParticipant.iban != null && payerParticipant.iban!.isNotEmpty &&
        payerParticipant.fullName != null && payerParticipant.fullName!.isNotEmpty) {
      _payeeIban = payerParticipant.iban!;
      _payeeName = payerParticipant.fullName!;
      print('DEBUG setPayer: Updated payee data from participant - iban: "$_payeeIban", name: "$_payeeName"');
    } else {
      // Ak nový platiteľ nemá údaje, nechaj payee údaje zachované (nech sa môže zmeniť platiteľ aj bez údajov)
      // Vymaž len ak sú payee údaje z predchádzajúceho platiteľa (ktorý už nie je platiteľ)
      // Ale ak nový platiteľ nemá údaje, nechaj payee údaje tak, ako sú
      print('DEBUG setPayer: New payer has no data, keeping existing payee data (if any)');
    }
    
    // Ak sme nastavili nového payera a mal by to spustiť výzvu
    if (shouldPromptForVerification && oldPayer != payer) {
      _lastChangedPayer = payer;
      _shouldPromptNewPayer = true;
    }
    
    _calculateAmounts();
    notifyListeners();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
    _updateQuickSplit();
    
    print('DEBUG setPayer: ========== END (success) ==========');
    print('DEBUG setPayer: Final payer: "$_payer"');
  }
  
  String? _lastChangedPayer;
  bool _shouldPromptNewPayer = false;
  
  String? get lastChangedPayer => _lastChangedPayer;
  bool get shouldPromptNewPayer => _shouldPromptNewPayer;
  void clearNewPayerPrompt() {
    _shouldPromptNewPayer = false;
    _lastChangedPayer = null;
  }
  
  void toggleParticipant(int index) {
    _participants[index].selected = !_participants[index].selected;
    _calculateAmounts();
    notifyListeners();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
  }
  
  void addParticipant(String name, {bool sync = true, String? nickname}) {
    // DÔLEŽITÉ: Skontroluj, či participant už neexistuje (podľa mena, nickname alebo fullName)
    final alreadyExists = _participants.any((p) => 
      p.name == name || 
      p.nickname == name ||
      (p.fullName != null && p.fullName == name) ||
      (nickname != null && (p.name == nickname || p.nickname == nickname || (p.fullName != null && p.fullName == nickname))));
    
    if (alreadyExists) {
      print('DEBUG addParticipant: Participant "$name" (nickname: "$nickname") already exists, skipping duplicate');
      return;
    }
    
    _participants.add(Participant(
      name: name, 
      selected: true, 
      amount: 0.0, 
      isPaid: false,
      nickname: nickname ?? name,
    ));
    _calculateAmounts();
    notifyListeners();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
    if (sync) {
      _updateQuickSplit();
    }
  }
  
  // JEDNODUCHÁ METÓDA: Ulož IBAN a fullName VŠADE naraz
  // Táto metóda garantuje, že sa IBAN uloží do:
  // 1. Globálnych premenných (_userFullName, _userIban)
  // 2. Participantov (participant.iban, participant.fullName)
  // 3. Payee údajov (_payeeIban, _payeeName)
  // 4. Firestore (cez _updateQuickSplit)
  Future<void> savePaymentData({
    required String fullName,
    required String iban,
    String? participantName,
  }) async {
    print('DEBUG savePaymentData: ========== START ==========');
    print('DEBUG savePaymentData: Input - fullName: "$fullName", iban: "$iban", participantName: "$participantName"');
    
    // KROK 1: Nastav globálne údaje (uloží aj do Firestore ak je prihlásený)
    print('DEBUG savePaymentData: Step 1: Setting global user data...');
    await setUserData(fullName: fullName, iban: iban);
    print('DEBUG savePaymentData: Step 1: SUCCESS');
    
    // KROK 2: Nastav currentUserName
    print('DEBUG savePaymentData: Step 2: Setting currentUserName...');
    setCurrentUserName(fullName);
    print('DEBUG savePaymentData: Step 2: SUCCESS');
    
    // KROK 3: Upgrade participantov (PRED kontrolou payera)
    print('DEBUG savePaymentData: Step 3: Upgrading participants...');
    final nameToUpgrade = participantName ?? _currentUserName ?? fullName;
    print('DEBUG savePaymentData: Step 3: Looking for participant: "$nameToUpgrade"');
    
    // DÔLEŽITÉ: Nájdi JEDEN participant - prioritizuj presné zhodu
    int? participantIndexToUpdate;
    
    // 0. NAJPRV skontroluj, či už existuje participant s fullName (aby sa nevytvoril duplikát)
    participantIndexToUpdate = _participants.indexWhere(
      (p) => p.fullName == fullName || (p.name == fullName && p.fullName != null),
    );
    
    if (participantIndexToUpdate != -1) {
      print('DEBUG savePaymentData: Step 3: Found existing participant with fullName "$fullName" at index $participantIndexToUpdate');
    } else {
      // 1. Skús nájsť podľa nameToUpgrade (najpresnejšie)
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == nameToUpgrade || p.nickname == nameToUpgrade,
      );
    }
    
    // 2. Ak sa nenašiel, skús nájsť podľa fullName
    if (participantIndexToUpdate == -1) {
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == fullName || p.nickname == fullName,
      );
    }
    
    // 3. Ak sa nenašiel, skús nájsť podľa _payer (ak je to platiteľ)
    if (participantIndexToUpdate == -1 && _payer == nameToUpgrade) {
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == _payer || p.nickname == _payer,
      );
    }
    
    // 4. Ak sa nenašiel, skús nájsť podľa _currentUserName
    if (participantIndexToUpdate == -1 && _currentUserName != null) {
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == _currentUserName || p.nickname == _currentUserName,
      );
    }
    
    // 5. Ak sa nenašiel a payer je "Tvorca Quicksplitu", skús nájsť "Tvorca Quicksplitu"
    if (participantIndexToUpdate == -1 && _payer == 'Tvorca Quicksplitu') {
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == 'Tvorca Quicksplitu' || p.nickname == 'Tvorca Quicksplitu',
      );
    }
    
    print('DEBUG savePaymentData: Step 3: Found participant at index: $participantIndexToUpdate');
    
    // DÔLEŽITÉ: Ak sa nenašiel žiadny participant, vytvor ho (ale len ak naozaj neexistuje)
    if (participantIndexToUpdate == -1) {
      print('DEBUG savePaymentData: Step 3: No participant found, checking if should create...');
      
      // Finálna kontrola - skús nájsť podľa akéhokoľvek mena alebo fullName
      participantIndexToUpdate = _participants.indexWhere(
        (p) => p.name == nameToUpgrade || 
               p.nickname == nameToUpgrade ||
               p.name == _payer ||
               p.nickname == _payer ||
               p.name == fullName ||
               p.nickname == fullName ||
               p.fullName == fullName, // DÔLEŽITÉ: Kontrola aj podľa fullName
      );
      
      if (participantIndexToUpdate == -1) {
        // Naozaj neexistuje - vytvor ho
        print('DEBUG savePaymentData: Step 3: Creating new participant...');
        final newParticipant = Participant(
          name: fullName,
          selected: true,
          amount: 0.0,
          isPaid: false,
          nickname: fullName,
        );
        _participants.add(newParticipant);
        participantIndexToUpdate = _participants.length - 1;
        print('DEBUG savePaymentData: Step 3: Created new participant at index $participantIndexToUpdate');
      } else {
        print('DEBUG savePaymentData: Step 3: Found existing participant at index $participantIndexToUpdate');
      }
    }
    
    // Použij len jeden index
    final indicesToUpdate = participantIndexToUpdate != -1 ? [participantIndexToUpdate!] : [];
    
    // DÔLEŽITÉ: Skontroluj, či je používateľ platiteľ PRED aktualizáciou participant údajov
    final isPayerBeforeUpdate = indicesToUpdate.any((idx) => 
                      _participants[idx].name == _payer || 
                      _participants[idx].nickname == _payer ||
                      _payer == 'Tvorca Quicksplitu') ||
                    _payer == nameToUpgrade || 
                    _payer == 'Tvorca Quicksplitu';
    
    print('DEBUG savePaymentData: Step 3: isPayerBeforeUpdate: $isPayerBeforeUpdate');
    
    // Aktualizuj participantov - LEN pre aktuálneho používateľa
    for (final idx in indicesToUpdate) {
      print('DEBUG savePaymentData: Step 3: Upgrading participant[$idx]...');
      print('DEBUG savePaymentData:   Before: name="${_participants[idx].name}", nickname="${_participants[idx].nickname}", iban="${_participants[idx].iban}", fullName="${_participants[idx].fullName}"');
      
      final currentNickname = _participants[idx].nickname ?? _participants[idx].name;
      _participants[idx].authLevel = AuthLevel.verified;
      _participants[idx].iban = iban; // DÔLEŽITÉ: Nastav IBAN pre tohto participant
      _participants[idx].fullName = fullName; // DÔLEŽITÉ: Nastav fullName pre tohto participant
      
      // Zachovaj nickname ak existuje a nie je to "Tvorca Quicksplitu"
      if (currentNickname.isNotEmpty && currentNickname != 'Tvorca Quicksplitu') {
        _participants[idx].nickname = currentNickname;
      } else {
        _participants[idx].nickname = fullName;
      }
      
      // Zmeň meno na vyplnené meno
      _participants[idx].name = fullName;
      
      print('DEBUG savePaymentData:   After: name="${_participants[idx].name}", nickname="${_participants[idx].nickname}", iban="${_participants[idx].iban}", fullName="${_participants[idx].fullName}"');
    }
    
    print('DEBUG savePaymentData: Step 3: SUCCESS');
    
    // KROK 4: Aktualizuj payee údaje LEN ak je používateľ platiteľ
    print('DEBUG savePaymentData: Step 4: Checking if user is payer...');
    // Použij kontrolu z predchádzajúceho kroku
    final isPayer = isPayerBeforeUpdate;
    
    if (isPayer) {
      print('DEBUG savePaymentData: Step 4: User is payer, updating payee data and payer name...');
      // Aktualizuj payee údaje
      _payeeIban = iban;
      _payeeName = fullName;
      
      // DÔLEŽITÉ: Aktualizuj _payer na nové meno (vždy, ak je používateľ platiteľ)
      _payer = fullName;
      print('DEBUG savePaymentData: Step 4: Payer updated to: "$_payer"');
      
      // DÔLEŽITÉ: Ulož do localStorage aby sa pamätali aj po reload
      _savePayeeDataToLocalStorage();
      print('DEBUG savePaymentData: Step 4: SUCCESS - _payeeIban: "$_payeeIban", _payeeName: "$_payeeName", _payer: "$_payer"');
    } else {
      print('DEBUG savePaymentData: Step 4: User is NOT payer, skipping payee data update');
    }
    
    // KROK 5: Ulož do Firestore (ak existuje quicksplitId)
    if (_quicksplitId != null) {
      print('DEBUG savePaymentData: Step 5: Saving to Firestore...');
      await _updateQuickSplit();
      print('DEBUG savePaymentData: Step 5: SUCCESS');
    } else {
      print('DEBUG savePaymentData: Step 5: SKIPPED - quicksplitId is null');
    }
    
    notifyListeners();
    
    // DÔLEŽITÉ: Odstráň duplikáty participantov (ak nejaké vznikli)
    _removeDuplicateParticipants();
    
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
    
    print('DEBUG savePaymentData: Final state:');
    print('DEBUG savePaymentData:   _userFullName: "$_userFullName", _userIban: "$_userIban"');
    print('DEBUG savePaymentData:   _payeeIban: "$_payeeIban", _payeeName: "$_payeeName"');
    print('DEBUG savePaymentData:   _payer: "$_payer"');
    for (int i = 0; i < _participants.length; i++) {
      print('DEBUG savePaymentData:   participant[$i]: name="${_participants[i].name}", iban="${_participants[i].iban}", fullName="${_participants[i].fullName}"');
    }
    print('DEBUG savePaymentData: ========== END ==========');
  }

  // Metóda na upgrade používateľa na vyšší stupeň overenia
  // DEPRECATED: Používaj savePaymentData namiesto toho
  void upgradeParticipant(String name, {required String fullName, required String iban}) {
    // Volaj novú metódu
    savePaymentData(fullName: fullName, iban: iban, participantName: name);
  }
  
  // Skontroluj či má používateľ vyplnené údaje
  bool get hasUserPaymentData {
    return _userFullName != null && _userFullName!.isNotEmpty && 
           _userIban != null && _userIban!.isNotEmpty;
  }
  
  // Metóda na kontrolu či má aktuálny payer vyšší stupeň overenia
  bool get currentPayerIsVerified {
    final payerParticipant = _participants.firstWhere(
      (p) => p.name == _payer || p.nickname == _payer,
      orElse: () => _participants.first,
    );
    return payerParticipant.isVerified;
  }

  /// Premenuje aktuálneho používateľa (default "Tvorca Quicksplitu") na celé meno
  void renameCurrentUser(String newName) {
    final oldName = _currentUserName ?? 'Tvorca Quicksplitu';
    _currentUserName = newName;
    for (final p in _participants) {
      if (p.name == oldName || p.nickname == oldName) {
        p.name = newName;
        p.nickname = oldName; // zachováme prezývku
        break;
      }
    }
    if (_payer == oldName || _payer == newName) {
      _payer = newName;
    }
    notifyListeners();
    _updateQuickSplit();
  }

  /// Pridá ďalšieho účastníka so štandardným názvom "Kamoš N"
  void addNextFriend() {
    final nextNumber = _participants.length; // pri default 1 (Ty) -> Kamoš 1
    addParticipant('Kamoš $nextNumber');
  }
  
  void removeParticipant(int index) {
    if (_participants.length > 1) {
      _participants.removeAt(index);
      _calculateAmounts();
      notifyListeners();
      // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
      _saveQuickSplitDataToLocalStorage();
      _updateQuickSplit();
    }
  }
  
  void addSplitItem(String name, double amount) {
    // Skontroluj či súčet položiek nepresahuje celkovú sumu
    final currentTotal = totalSplitItemsAmount;
    if (currentTotal + amount > _amount) {
      // Ak presahuje, uprav sumu položky tak, aby sa zmestila
      final maxAmount = (_amount - currentTotal).clamp(0.0, _amount);
      if (maxAmount <= 0) {
        // Už nie je miesto pre ďalšiu položku
        return;
      }
      _splitItems.add(SplitItem(name: name, amount: maxAmount));
    } else {
      _splitItems.add(SplitItem(name: name, amount: amount));
    }
    _calculateAmounts();
    notifyListeners();
    _updateQuickSplit();
  }
  
  void removeSplitItem(int index) {
    _splitItems.removeAt(index);
    _calculateAmounts();
    notifyListeners();
    _updateQuickSplit();
  }
  
  // Priradí položku k participant
  void assignItemToParticipant(int itemIndex, String participantName) {
    if (itemIndex >= 0 && itemIndex < _splitItems.length) {
      _splitItems[itemIndex].assignedParticipantName = participantName;
      _calculateAmounts();
      notifyListeners();
      _updateQuickSplit();
    }
  }
  
  // Zruší priradenie položky
  void unassignItem(int itemIndex) {
    if (itemIndex >= 0 && itemIndex < _splitItems.length) {
      _splitItems[itemIndex].assignedParticipantName = null;
      _calculateAmounts();
      notifyListeners();
      _updateQuickSplit();
    }
  }
  
  void markParticipantPaid(String name) {
    final idx = _participants.indexWhere((p) => p.name == name || p.nickname == name);
    if (idx != -1) {
      _participants[idx].isPaid = true;
      notifyListeners();
      _updateQuickSplit();
      
      // Skontroluj či sú všetci vybraní zaplatení
      _checkIfAllPaid();
    }
  }
  
  bool _isCompleted = false;
  bool get isCompleted => _isCompleted;
  
  void _checkIfAllPaid() {
    // Zisti či všetci vybraní participants (OKREM PAYERA) sú zaplatení a majú sumu > 0
    // Payer nemá platiť sebe, takže ho nepočítame
    final selectedWithAmount = _participants.where((p) => 
      p.selected && 
      p.amount > 0 && 
      p.name != _payer && 
      p.nickname != _payer
    ).toList();
    
    print('DEBUG _checkIfAllPaid:');
    print('  Payer: $_payer');
    print('  Selected with amount (okrem payera): ${selectedWithAmount.length}');
    for (var p in selectedWithAmount) {
      print('    - ${p.name} (nickname: ${p.nickname}): amount=${p.amount}, isPaid=${p.isPaid}');
    }
    
    // Musí byť aspoň jeden participant ktorý má platiť (okrem payera)
    if (selectedWithAmount.isNotEmpty && selectedWithAmount.every((p) => p.isPaid)) {
      print('DEBUG: All participants paid! Setting isCompleted = true');
      if (!_isCompleted) {
        _isCompleted = true;
        notifyListeners();
        // Aktualizuj Firestore so statusom completed
        if (_quicksplitId != null) {
          _updateQuickSplit().then((_) {
            // Po uložení do Firestore uzavri a presmeruj
            print('DEBUG: Update sent, closing quicksplit');
            Future.delayed(const Duration(milliseconds: 200), () {
              closeAndArchiveQuickSplit();
              html.window.history.pushState(null, '', '/');
            });
          });
        }
      }
    } else {
      print('DEBUG: Not all paid yet. Missing: ${selectedWithAmount.where((p) => !p.isPaid).map((p) => p.name).join(", ")}');
    }
  }
  
  // Metóda na uloženie quicksplitu do histórie a reset
  Future<void> closeAndArchiveQuickSplit() async {
    if (_quicksplitId == null) return;
    
    print('DEBUG: closeAndArchiveQuickSplit called');
    
    final quicksplitIdToArchive = _quicksplitId;
    
    // Ulož do histórie
    final historyItem = {
      'id': quicksplitIdToArchive,
      'amount': _amount,
      'currency': _currency,
      'participants': _participants.map((p) => {
        'name': p.name,
        'nickname': p.nickname,
        'amount': p.amount,
      }).toList(),
      'payer': _payer,
      'completedAt': DateTime.now().toIso8601String(),
    };
    
    // Ulož do localStorage cez dart:html (pre web)
    // Ulož len ak ešte nemáme uložený tento konkrétny quicksplit (podľa ID)
    try {
      final historyJson = html.window.localStorage['quicksplit_history'] ?? '[]';
      final history = (historyJson.isNotEmpty) 
          ? (jsonDecode(historyJson) as List).cast<Map<String, dynamic>>()
          : <Map<String, dynamic>>[];
      
      // Skontroluj či už tento quicksplitId je v histórii
      final alreadyExists = history.any((item) => item['id'] == quicksplitIdToArchive);
      
      if (!alreadyExists) {
        history.insert(0, historyItem);
        html.window.localStorage['quicksplit_history'] = jsonEncode(history);
        print('DEBUG: History saved for quicksplit $quicksplitIdToArchive');
      } else {
        print('DEBUG: Quicksplit $quicksplitIdToArchive already in history, skipping save');
      }
    } catch (e) {
      print('Error saving history: $e');
    }
    
    // Zruš Firebase listener PRED resetom
    _watchSub?.cancel();
    _watchSub = null;
    
    // Reset state
    _resetQuickSplit();
    
    print('DEBUG: QuickSplit reset complete');
    
    notifyListeners();
  }
  
  void _resetQuickSplit({bool loadUserData = true}) {
    _quicksplitId = null;
    _createdAfterFirstChange = false;
    _amount = 0.0;
    
    String initialName = 'Tvorca Quicksplitu';
    String initialNickname = 'Tvorca Quicksplitu';
    AuthLevel initialAuthLevel = AuthLevel.anonymous;
    String? initialIban;
    String? initialFullName;
    
    // DÔLEŽITÉ: NIKDY nepoužívaj payee údaje pre defaultné meno participant
    // Payee údaje sú len pre platobné účely, nie pre meno participant
    // Vždy použij "Ty" ako default, alebo údaje z účtu ak je používateľ prihlásený
    
    if (loadUserData) {
      // Načítaj údaje z globálnych premenných LEN ak je používateľ prihlásený a má údaje
      // DÔLEŽITÉ: Skontroluj, či je používateľ skutočne prihlásený
      final isLoggedIn = _authService?.currentUser != null;
      
      // DÔLEŽITÉ: Ak nie je prihlásený, NIKDY nenačítavaj údaje
      if (!isLoggedIn) {
        print('DEBUG: User not logged in, using default "Tvorca Quicksplitu" in _resetQuickSplit');
      } else if (hasUserPaymentData) {
        // Použij globálne údaje LEN ak je prihlásený A má údaje
        initialName = _userFullName!;
        initialNickname = _userFullName!;
        initialAuthLevel = AuthLevel.verified;
        initialIban = _userIban;
        initialFullName = _userFullName;
        
        if (_currentUserName == null || _currentUserName == 'Tvorca Quicksplitu') {
          _currentUserName = _userFullName;
        }
        
        print('DEBUG _resetQuickSplit: Using global user data - name: "$initialName", iban: "$initialIban"');
      } else {
        print('DEBUG: User logged in but has no payment data, using default "Tvorca Quicksplitu" in _resetQuickSplit');
      }
    }
    
    _participants = [
      Participant(
        name: initialName,
        selected: true,
        amount: 0.0,
        isPaid: false,
        nickname: initialNickname,
        authLevel: initialAuthLevel,
        iban: initialIban,
        fullName: initialFullName,
      ),
    ];
    _payer = initialName;
    _splitItems = [];
    
    // DÔLEŽITÉ: NECHÁJ PAYEE ÚDAJE BEZ ZMENY - ak už boli vyplnené, zostanú zachované
    // Tieto údaje sú uložené v Firestore a majú zostať dostupné aj po resete
    // Len vymaž quicksplitId, aby sa vytvoril nový quicksplit
    final savedPayeeIban = _payeeIban;
    final savedPayeeName = _payeeName;
    
    // Vymaž quicksplitId, aby sa vytvoril nový quicksplit
    _quicksplitId = null;
    _createdAfterFirstChange = false;
    
    // Obnov payee údaje - ak už boli vyplnené, zostanú zachované
    _payeeIban = savedPayeeIban;
    _payeeName = savedPayeeName;
    
    _currency = 'EUR';
    _hasChangedAmount = false;
    _isCompleted = false;
    _hasShownInitialPrompt = false;
    _watchSub?.cancel();
    _watchSub = null;
    _calculateAmounts();
    
    print('DEBUG resetQuickSplit: Payee data preserved - iban: "$_payeeIban", name: "$_payeeName"');
    
    notifyListeners();
  }
  
  // Reset QuickSplit po odhlásení - vymaže všetky údaje a nastaví na čistý stav
  void resetQuickSplitAfterLogout() {
    print('DEBUG: ========== STARTING QUICKSPLIT RESET AFTER LOGOUT ==========');
    
    // Zruš Firebase listener a odpoj sa od QuickSplitu
    _watchSub?.cancel();
    _watchSub = null;
    
    // VYMAŽ GLOBÁLNE ÚDAJE OKAMŽITE PRVÉ - PRED VŠETKÝM
    _userFullName = null;
    _userIban = null;
    print('DEBUG: Global user data cleared - fullName: $_userFullName, iban: $_userIban');
    
    // VYTVOR ÚPLNE NOVÝ ZOZNAM PARTICIPANTOV - NEMODIFIKUJ EXISTUJÚCE
    // VYMAŽ VŠETKY EXISTUJÚCE PARTICIPANTS A VYTVOR NOVÝ
    _participants.clear();
    _participants = [
      Participant(
        name: 'Tvorca Quicksplitu',
        selected: true,
        amount: 0.0,
        isPaid: false,
        nickname: 'Tvorca Quicksplitu',
        authLevel: AuthLevel.anonymous,
        iban: null,
        fullName: null,
      ),
    ];
    print('DEBUG: Participants reset - new list created with only "Tvorca Quicksplitu"');
    
    // Reset všetkých údajov na čistý stav
    _quicksplitId = null;
    _createdAfterFirstChange = false;
    _amount = 0.0;
    _currentUserName = null;
    _payer = 'Tvorca Quicksplitu';
    _splitItems = [];
    _payeeIban = '';
    _payeeName = '';
    _currency = 'EUR';
    _hasChangedAmount = false;
    _isCompleted = false;
    _hasShownInitialPrompt = false;
    
    print('DEBUG: All QuickSplit data reset - payer: $_payer, payeeIban: $_payeeIban, payeeName: $_payeeName');
    
    _calculateAmounts();
    
    // DÔLEŽITÉ: Notify listeners OKAMŽITE aby sa UI aktualizovalo
    notifyListeners();
    
    print('DEBUG: ========== QUICKSPLIT RESET COMPLETE ==========');
    print('DEBUG: Final state - fullName: $_userFullName, iban: $_userIban');
    print('DEBUG: Final participants: ${_participants.map((p) => '${p.name} (iban: ${p.iban}, fullName: ${p.fullName}, authLevel: ${p.authLevel})').toList()}');
    print('DEBUG: Final payer: $_payer');
    print('DEBUG: Final payee: $_payeeName ($_payeeIban)');
  }
  
  // Aplikuj globálne údaje používateľa do QuickSplitu
  // Používa sa len keď je používateľ prihlásený a má údaje
  void applyUserDataToQuickSplit({bool forceUpdate = false}) {
    // DÔLEŽITÉ: Skontroluj, či je používateľ prihlásený a má údaje
    final isLoggedIn = _authService?.currentUser != null;
    
    // AK NIE JE PRIHLÁSENÝ ALEBO NEMÁ ÚDAJE, NIKDY NEAKTUALIZUJ
    if (!isLoggedIn) {
      print('DEBUG: User not logged in, skipping applyUserDataToQuickSplit');
      return;
    }
    
    // AK NEMÁ GLOBÁLNE ÚDAJE, NIKDY NEAKTUALIZUJ
    if (!hasUserPaymentData) {
      print('DEBUG: User has no payment data, skipping applyUserDataToQuickSplit');
      return;
    }
    
    // Ak existuje aktívny QuickSplit a nechceme forcnúť update, nechaj údaje QuickSplitu nezmenené
    if (_quicksplitId != null && !forceUpdate) {
      print('DEBUG: Active QuickSplit exists, not updating participant data');
      return;
    }
    
    final fullName = _userFullName!;
    final iban = _userIban!;
    
    // Nastav currentUserName
    if (_currentUserName == null || _currentUserName == 'Tvorca Quicksplitu') {
      _currentUserName = fullName;
    }
    
    // Aktualizuj prvého participant LEN ak nie je aktívny QuickSplit
    if (_participants.isNotEmpty) {
      final firstParticipant = _participants[0];
      // Ak je meno "Tvorca Quicksplitu" alebo currentUserName, zmeň na fullName
      if (firstParticipant.name == 'Tvorca Quicksplitu' || firstParticipant.name == _currentUserName) {
        firstParticipant.name = fullName;
      }
      firstParticipant.authLevel = AuthLevel.verified;
      firstParticipant.iban = iban;
      firstParticipant.fullName = fullName;
      firstParticipant.nickname = fullName;
    }
    
    // Aktualizuj payer ak je to "Tvorca Quicksplitu" alebo currentUserName (len ak nie je aktívny QuickSplit)
    if (_quicksplitId == null && (_payer == 'Tvorca Quicksplitu' || _payer == _currentUserName)) {
      _payer = fullName;
    }
    
    // Nastav payee údaje
    _payeeName = fullName;
    _payeeIban = iban;
    
    notifyListeners();
  }
  
  // Metóda na získanie histórie quicksplitov
  List<Map<String, dynamic>> getQuickSplitHistory() {
    try {
      final historyJson = html.window.localStorage['quicksplit_history'];
      if (historyJson == null || historyJson.isEmpty) return [];
      return (jsonDecode(historyJson) as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error loading history: $e');
      return [];
    }
  }
  
  // Odstráň duplikáty participantov (rovnaké meno, nickname alebo fullName)
  void _removeDuplicateParticipants() {
    final seen = <String>{};
    final uniqueParticipants = <Participant>[];
    
    for (final p in _participants) {
      // Vytvor kľúče z mena, nickname a fullName
      final nameKey = p.name;
      final nicknameKey = p.nickname ?? '';
      final fullNameKey = p.fullName ?? '';
      
      // Skontroluj, či už existuje participant s rovnakým menom, nickname alebo fullName
      final isDuplicate = seen.contains(nameKey) ||
                         (nicknameKey.isNotEmpty && seen.contains(nicknameKey)) ||
                         (fullNameKey.isNotEmpty && seen.contains(fullNameKey)) ||
                         uniqueParticipants.any((existing) => 
                           // Kontrola podľa mena
                           (existing.name.isNotEmpty && existing.name == p.name) ||
                           (existing.nickname.isNotEmpty && existing.nickname == p.name) ||
                           (p.nickname.isNotEmpty && existing.name == p.nickname) ||
                           (p.nickname.isNotEmpty && existing.nickname == p.nickname) ||
                           // Kontrola podľa fullName (DÔLEŽITÉ pre duplikáty pri prihlásení)
                           (existing.fullName != null && existing.fullName!.isNotEmpty && 
                            p.fullName != null && p.fullName!.isNotEmpty &&
                            existing.fullName == p.fullName) ||
                           (existing.fullName != null && existing.fullName!.isNotEmpty &&
                            existing.fullName == p.name) ||
                           (p.fullName != null && p.fullName!.isNotEmpty &&
                            p.fullName == existing.name));
      
      if (!isDuplicate) {
        uniqueParticipants.add(p);
        if (nameKey.isNotEmpty) {
          seen.add(nameKey);
        }
        if (nicknameKey.isNotEmpty) {
          seen.add(nicknameKey);
        }
        if (fullNameKey.isNotEmpty) {
          seen.add(fullNameKey);
        }
      } else {
        print('DEBUG _removeDuplicateParticipants: Removed duplicate participant: name="${p.name}", nickname="${p.nickname}", fullName="${p.fullName}"');
      }
    }
    
    if (uniqueParticipants.length != _participants.length) {
      print('DEBUG _removeDuplicateParticipants: Removed ${_participants.length - uniqueParticipants.length} duplicate(s)');
      _participants = uniqueParticipants;
      notifyListeners();
    }
  }
  
  void _calculateAmounts() {
    // Zohľadni všetkých vybraných vrátane platcu
    final selectedParticipants = _participants.where((p) => p.selected).toList();

    // Resetuj sumy, ale nezmeň isPaid pre ostatných
    for (var participant in _participants) {
      participant.amount = 0.0;
    }

    if (selectedParticipants.isEmpty) {
      return;
    }

    // Ak existujú položky, použij ich na rozdelenie
    if (_splitItems.isNotEmpty) {
      // Rozdeľ položky podľa priradenia
      for (final item in _splitItems) {
        if (item.assignedParticipantName != null && item.assignedParticipantName!.isNotEmpty) {
          // Položka je priradená konkrétnemu participant
          final participant = _participants.firstWhere(
            (p) => p.name == item.assignedParticipantName || p.nickname == item.assignedParticipantName,
            orElse: () => selectedParticipants.first,
          );
          if (participant.selected) {
            participant.amount += item.amount;
          }
        } else {
          // Položka nie je priradená - rozdel rovnomerne medzi všetkých vybraných
          final perPerson = item.amount / selectedParticipants.length;
          for (final p in selectedParticipants) {
            p.amount += perPerson;
          }
        }
      }
      
      // Zaokrúhli sumy
      for (var participant in _participants) {
        participant.amount = double.parse(participant.amount.toStringAsFixed(2));
      }
    } else {
      // Ak nie sú položky, použij klasické rozdelenie
      // Rozdelenie s dorovnaním centov medzi všetkých vybraných (vrátane platcu)
      final rawPerPerson = _amount / selectedParticipants.length;
      final roundedPerPerson = double.parse(rawPerPerson.toStringAsFixed(2));
      final preliminaryTotal = roundedPerPerson * selectedParticipants.length;
      double remainder = double.parse((_amount - preliminaryTotal).toStringAsFixed(2));

      for (final p in selectedParticipants) {
        p.amount = roundedPerPerson;
      }

      int cents = (remainder.abs() * 100).round();
      final sign = remainder >= 0 ? 1 : -1;
      int i = 0;
      while (cents > 0 && selectedParticipants.isNotEmpty) {
        final idx = i % selectedParticipants.length;
        selectedParticipants[idx].amount = double.parse((selectedParticipants[idx].amount + sign * 0.01).toStringAsFixed(2));
        i += 1;
        cents -= 1;
      }
    }

    // isPaid sa nemení pri prepočte; označuje len permanentné zaplatenie
  }
  
  double get totalSplitItemsAmount {
    return _splitItems.fold(0.0, (sum, item) => sum + item.amount);
  }
  
  // Suma priradených položiek
  double get assignedItemsAmount {
    return _splitItems
        .where((item) => item.isAssigned)
        .fold(0.0, (sum, item) => sum + item.amount);
  }
  
  // Suma nepriradených položiek
  double get unassignedItemsAmount {
    return _splitItems
        .where((item) => !item.isAssigned)
        .fold(0.0, (sum, item) => sum + item.amount);
  }
  
  // Počet priradených položiek
  int get assignedItemsCount {
    return _splitItems.where((item) => item.isAssigned).length;
  }
  
  // Počet nepriradených položiek
  int get unassignedItemsCount {
    return _splitItems.where((item) => !item.isAssigned).length;
  }

  // Firestore persist
  String? get quicksplitId => _quicksplitId;

  Future<String?> ensureQuickSplitCreated() async {
    if (_quicksplitId == null) {
      // DÔLEŽITÉ: Ak už existujú payee údaje (z predchádzajúceho quicksplitu), použij ich
      // Tieto údaje sa zachovali aj po resete
      final dataMap = _toMap();
      
      // Ak payee údaje nie sú v mape ale existujú lokálne, pridaj ich
      if ((dataMap['payeeIban'] as String? ?? '').isEmpty && _payeeIban.isNotEmpty) {
        dataMap['payeeIban'] = _payeeIban;
      }
      if ((dataMap['payeeName'] as String? ?? '').isEmpty && _payeeName.isNotEmpty) {
        dataMap['payeeName'] = _payeeName;
      }
      
      _quicksplitId = await _firebaseService.createQuickSplit(dataMap);
      _createdAfterFirstChange = true;
      _startWatching();
      
      print('DEBUG ensureQuickSplitCreated: New quicksplit created with payee data - iban: "$_payeeIban", name: "$_payeeName"');
      print('DEBUG ensureQuickSplitCreated: Participant name: "${_participants.isNotEmpty ? _participants[0].name : 'N/A'}", payer: "$_payer"');
    }
    return _quicksplitId;
  }

  void connectToQuickSplit(String id) {
    _quicksplitId = id;
    _createdAfterFirstChange = true;
    _startWatching();
    // DÔLEŽITÉ: Ulož do localStorage aby sa pamätalo aj po reload
    _saveQuickSplitDataToLocalStorage();
    // DÔLEŽITÉ: Notify listeners aby sa UI aktualizovalo po pripojení
    notifyListeners();
  }

  Future<void> _persistQuickSplit() async {
    if (!_createdAfterFirstChange) {
      _createdAfterFirstChange = true;
      _quicksplitId = await _firebaseService.createQuickSplit(_toMap());
      _startWatching();
    } else {
      await _updateQuickSplit();
    }
  }

  Future<void> _updateQuickSplit() async {
    print('DEBUG _updateQuickSplit: ========== START ==========');
    print('DEBUG _updateQuickSplit: _quicksplitId: $_quicksplitId');
    if (_quicksplitId == null) {
      print('DEBUG _updateQuickSplit: quicksplitId is null, skipping update');
      print('DEBUG _updateQuickSplit: ========== END (SKIPPED) ==========');
      return;
    }
    final dataMap = _toMap();
    print('DEBUG _updateQuickSplit: Data to save:');
    print('DEBUG _updateQuickSplit:   payeeIban: "${dataMap['payeeIban']}"');
    print('DEBUG _updateQuickSplit:   payeeName: "${dataMap['payeeName']}"');
    print('DEBUG _updateQuickSplit:   payer: "${dataMap['payer']}"');
    print('DEBUG _updateQuickSplit:   participants count: ${(dataMap['participants'] as List).length}');
    for (int i = 0; i < (dataMap['participants'] as List).length; i++) {
      final p = (dataMap['participants'] as List)[i] as Map;
      print('DEBUG _updateQuickSplit:   participant[$i]: name="${p['name']}", iban="${p['iban']}", fullName="${p['fullName']}"');
    }
    print('DEBUG _updateQuickSplit: Calling firebaseService.updateQuickSplit...');
    await _firebaseService.updateQuickSplit(_quicksplitId!, dataMap);
    print('DEBUG _updateQuickSplit: Firestore update completed');
    print('DEBUG _updateQuickSplit: ========== END ==========');
  }
  
  Future<void> updateQuickSplit() => _updateQuickSplit();

  Map<String, dynamic> _toMap() {
    // Získaj userId ak je používateľ prihlásený
    String? userId;
    if (_authService != null) {
      final currentUser = _authService!.currentUser;
      userId = currentUser?.uid;
    }
    
    print('DEBUG _toMap: ========== START ==========');
    print('DEBUG _toMap: Current state:');
    print('DEBUG _toMap:   _payeeIban: "$_payeeIban"');
    print('DEBUG _toMap:   _payeeName: "$_payeeName"');
    print('DEBUG _toMap:   _payer: "$_payer"');
    print('DEBUG _toMap:   _userFullName: "$_userFullName"');
    print('DEBUG _toMap:   _userIban: "$_userIban"');
    print('DEBUG _toMap:   participants count: ${_participants.length}');
    for (int i = 0; i < _participants.length; i++) {
      final p = _participants[i];
      print('DEBUG _toMap:   participant[$i]: name="${p.name}", iban="${p.iban}", fullName="${p.fullName}", authLevel="${p.authLevel}"');
    }
    
    final result = {
      'amount': _amount,
      'participants': _participants.map((p) => {
        'name': p.name, 
        'selected': p.selected, 
        'amount': p.amount, 
        'isPaid': p.isPaid,
        'authLevel': p.authLevel.toString(),
        'iban': p.iban,
        'fullName': p.fullName,
        'nickname': p.nickname,
      }).toList(),
      'payer': _payer,
      'splitItems': _splitItems
          .map((i) => {
                'name': i.name, 
                'amount': i.amount,
                'assignedParticipantName': i.assignedParticipantName,
              })
          .toList(),
      'currency': _currency,
      'payeeIban': _payeeIban,
      'payeeName': _payeeName,
      'isCompleted': _isCompleted,
      'userId': userId, // Pridaj userId ku quicksplitu
      'updatedAt': DateTime.now().toIso8601String(),
    };
    
    print('DEBUG _toMap: Serialized result:');
    print('DEBUG _toMap:   payeeIban: "${result['payeeIban']}"');
    print('DEBUG _toMap:   payeeName: "${result['payeeName']}"');
    print('DEBUG _toMap:   payer: "${result['payer']}"');
    print('DEBUG _toMap: ========== END ==========');
    
    return result;
  }

  void _startWatching() {
    final id = _quicksplitId;
    if (id == null) return;
    _watchSub?.cancel();
    _watchSub = _firebaseService.watchQuickSplit(id).listen((data) {
      print('DEBUG _startWatching: ========== RECEIVED DATA FROM FIRESTORE ==========');
      print('DEBUG _startWatching: quicksplitId: $id');
      if (data == null) {
        print('DEBUG _startWatching: Data is null, skipping');
        print('DEBUG _startWatching: ========== END (NULL DATA) ==========');
        return;
      }
      print('DEBUG _startWatching: Received data:');
      print('DEBUG _startWatching:   payeeIban: "${data['payeeIban']}"');
      print('DEBUG _startWatching:   payeeName: "${data['payeeName']}"');
      print('DEBUG _startWatching:   payer: "${data['payer']}"');
      print('DEBUG _startWatching:   participants count: ${(data['participants'] as List?)?.length ?? 0}');
      if (data['participants'] != null) {
        final participants = data['participants'] as List;
        for (int i = 0; i < participants.length; i++) {
          final p = participants[i] as Map;
          print('DEBUG _startWatching:   participant[$i]: name="${p['name']}", iban="${p['iban']}", fullName="${p['fullName']}"');
        }
      }
      // Ignoruj updates ak už je quicksplit uzavretý lokálne
      if (_isCompleted && _quicksplitId == null) {
        print('DEBUG _startWatching: Ignoring Firebase update - quicksplit already closed locally');
        print('DEBUG _startWatching: ========== END (IGNORED - CLOSED) ==========');
        return;
      }
      // Aktualizuj lokálny stav z DB (source of truth)
      final amount = (data['amount'] as num?)?.toDouble();
      if (amount != null) {
        _amount = amount;
      }
      final participants = (data['participants'] as List<dynamic>?)
              ?.map((e) {
                final authLevelStr = e['authLevel'] as String?;
                AuthLevel authLevel = AuthLevel.anonymous;
                if (authLevelStr == 'AuthLevel.verified') {
                  authLevel = AuthLevel.verified;
                }
                return Participant(
                  name: e['name'] as String? ?? '',
                  selected: e['selected'] as bool? ?? true,
                  amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
                  isPaid: e['isPaid'] as bool? ?? false,
                  authLevel: authLevel,
                  iban: e['iban'] as String?,
                  fullName: e['fullName'] as String?,
                  nickname: e['nickname'] as String?,
                );
              })
              .toList() ??
          [];
      _participants = participants;
      
      // DÔLEŽITÉ: Odstráň duplikáty participantov (rovnaké meno alebo nickname)
      _removeDuplicateParticipants();
      
      print('DEBUG _startWatching: Participants loaded from Firestore:');
      for (int i = 0; i < _participants.length; i++) {
        print('DEBUG _startWatching:   participant[$i]: name="${_participants[i].name}", iban="${_participants[i].iban}", fullName="${_participants[i].fullName}"');
      }
      
      final payer = data['payer'] as String?;
      if (payer != null) {
        print('DEBUG _startWatching: Payer updated from Firestore: "$payer"');
        // DÔLEŽITÉ: Už neprepisuj lokálnu voľbu len preto, že prvý účastník nemá údaje
        // Ponechaj hodnotu z DB tak, ako je
        _payer = payer;
      }
      
      // DÔLEŽITÉ: Aktualizuj payee údaje z participant údajov aktuálneho platiteľa
      // Payee údaje sa odvodzujú z participant údajov, nie z Firestore payee polí
      print('DEBUG _startWatching: Updating payee data from payer participant...');
      final currentPayer = _payer;
      final payerParticipant = _participants.firstWhere(
        (p) => p.name == currentPayer || p.nickname == currentPayer,
        orElse: () => _participants.isNotEmpty ? _participants.first : Participant(
          name: '',
          selected: true,
          amount: 0.0,
          isPaid: false,
        ),
      );
      
      // Aktualizuj payee údaje z participant údajov platiteľa
      if (payerParticipant.iban != null && payerParticipant.iban!.isNotEmpty &&
          payerParticipant.fullName != null && payerParticipant.fullName!.isNotEmpty) {
        _payeeIban = payerParticipant.iban!;
        _payeeName = payerParticipant.fullName!;
        print('DEBUG _startWatching: Payee data updated from payer participant - iban: "$_payeeIban", name: "$_payeeName"');
      } else {
        // Ak platiteľ nemá údaje, NEČISTI payee údaje – zachovaj existujúce, aby UI ostalo plynulé
        print('DEBUG _startWatching: Payer has no data, keeping existing payee data');
      }
      
      final splitItems = (data['splitItems'] as List<dynamic>?)
              ?.map((e) => SplitItem(
                    name: e['name'] as String? ?? '',
                    amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
                    assignedParticipantName: e['assignedParticipantName'] as String?,
                  ))
              .toList() ??
          [];
      _splitItems = splitItems;
      
      print('DEBUG _startWatching: After loading from Firestore:');
      print('DEBUG _startWatching:   _payeeIban: "$_payeeIban"');
      print('DEBUG _startWatching:   _payeeName: "$_payeeName"');
      print('DEBUG _startWatching:   _payer: "$_payer"');
      
      // Najprv prepočítaj sumy
      _calculateAmounts();
      
      // Potom skontroluj isCompleted flag
      final isCompleted = data['isCompleted'] as bool? ?? false;
      if (isCompleted && !_isCompleted) {
        _isCompleted = true;
        // Automaticky uzavri quicksplit ak je dokončený (pre všetkých)
        Future.delayed(const Duration(milliseconds: 100), () {
          closeAndArchiveQuickSplit();
          // Presmeruj na základnú doménu
          html.window.history.pushState(null, '', '/');
        });
      } else if (!_isCompleted) {
        // Ak nie je completed, skontroluj či by mal byť (napr. pri update z iného klienta)
        // Volá sa až po _calculateAmounts() aby mali správne sumy
        _checkIfAllPaid();
      }
      
      notifyListeners();
    });
  }
}

enum AuthLevel { anonymous, verified }

class Participant {
  String name; // prezývka alebo celé meno
  bool selected;
  double amount;
  bool isPaid;
  AuthLevel authLevel;
  String? iban; // IBAN pre overených používateľov
  String? fullName; // celé meno pre overených používateľov
  String nickname; // vždy prezývka (užitočné pre zobrazenie)
  
  Participant({
    required this.name,
    required this.selected,
    required this.amount,
    required this.isPaid,
    this.authLevel = AuthLevel.anonymous,
    this.iban,
    this.fullName,
    String? nickname,
  }) : nickname = nickname ?? name;
  
  // Pomocná metóda na kontrolu či má vyšší stupeň overenia
  bool get isVerified => authLevel == AuthLevel.verified && iban != null && iban!.isNotEmpty;
}

class SplitItem {
  String name;
  double amount;
  String? assignedParticipantName; // Ktorému participant je položka priradená
  
  SplitItem({
    required this.name,
    required this.amount,
    this.assignedParticipantName,
  });
  
  // Pomocná metóda na kontrolu či je priradená
  bool get isAssigned => assignedParticipantName != null && assignedParticipantName!.isNotEmpty;
}
