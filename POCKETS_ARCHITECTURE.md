# Technický návrh: Pockets for Schools

## 1. Audit existujúceho kódu

### 1.1 Framework a technológie
- **Frontend**: Flutter (Dart) - multiplatformová aplikácia (web/mobil)
- **Backend**: Firebase
  - **Databáza**: Cloud Firestore (NoSQL)
  - **Autentifikácia**: Firebase Auth (Email/Password + Google Sign-In)
  - **State Management**: Provider pattern
- **ORM**: Žiadny - priamy prístup k Firestore cez `cloud_firestore`
- **Deployment**: Firebase Hosting (web)

### 1.2 Existujúce autentifikačné modely
- **AuthService** (`lib/services/auth_service.dart`):
  - Email/Password registrácia a prihlásenie
  - Google Sign-In
  - Reset hesla
  - Aktuálny používateľ: `FirebaseAuth.currentUser`
  - User ID: `user.uid`

### 1.3 Databázová štruktúra
**Firestore kolekcie:**
- `quicksplits/{id}` - QuickSplit dokumenty
  - `amount`, `participants[]`, `payer`, `payeeIban`, `payeeName`, `currency`, `isCompleted`, `userId`, `createdAt`, `updatedAt`
- `users/{userId}` - User profily
  - `fullName`, `iban`, `email`, `updatedAt`
- `feedback/{id}` - Feedback

**Indexy**: Žiadne (prázdny `firestore.indexes.json`)

**Security Rules**: Otvorené pre testovanie (`allow read, write: if true`)

### 1.4 Existujúce entity

#### QuickSplit
- **Účel**: Jednorazové rozdelenie výdavkov medzi účastníkov
- **Životnosť**: Dočasná (uzatvára sa po zaplatení)
- **Štruktúra**:
  ```dart
  {
    amount: double,
    participants: List<Participant>,
    payer: String,
    payeeIban: String,
    payeeName: String,
    currency: String,
    splitItems: List<SplitItem>,
    isCompleted: bool,
    userId: String?,
    createdAt: Timestamp,
    updatedAt: Timestamp
  }
  ```

#### Participant (v rámci QuickSplit)
- **Účel**: Účastník QuickSplitu
- **Štruktúra**:
  ```dart
  {
    name: String,
    nickname: String?,
    selected: bool,
    amount: double,
    isPaid: bool,
    authLevel: AuthLevel (anonymous/verified),
    iban: String?,
    fullName: String?
  }
  ```

#### User Profile
- **Účel**: Globálne údaje používateľa
- **Štruktúra**:
  ```dart
  {
    fullName: String,
    iban: String,
    email: String,
    updatedAt: Timestamp
  }
  ```

### 1.5 PayMe link generovanie
- **Kde**: `lib/screens/quicksplit_screen.dart` → `_handlePayMeForYou()`
- **Formát**: `https://payme.sk/?V=1&IBAN=<IBAN>&AM=<suma>&CC=<mena>&MSG=<poznámka>&CN=<meno_príjemcu>`
- **Ukladanie**: **NIE** - linky sa generujú dynamicky pri kliknutí na "Zaplatiť"
- **Logika**:
  1. Nájde participant[payer] v QuickSplite
  2. Získa IBAN a fullName z participant alebo payee údajov
  3. Vygeneruje PayMe URL s parametrami
  4. Otvorí v novom okne (`html.window.open()`)

### 1.6 Existujúci Pocket model
- **Súbor**: `lib/models/pocket.dart`
- **Status**: **Len UI model** - nie je pripojený k Firestore
- **Použitie**: Simulované dáta v `FirebaseService.getPockets()`
- **Štruktúra**:
  ```dart
  class Pocket {
    title: String,
    participants: int,
    progress: double,
    status: PocketStatus (owed/paid/owedToYou),
    amount: double,
    isRecurring: bool,
    recurringPeriod: String?
  }
  ```

---

## 2. Návrh architektúry Pockets for Schools

### 2.1 Doménové entity

#### School
- **Účel**: Organizačná jednotka (škola)
- **Vzťah**: 1:N s Pockets
- **Firestore**: `schools/{schoolId}`
- **Polia**:
  ```dart
  {
    name: String,                    // Názov školy
    code: String,                    // Unikátny kód (napr. "ZSSK001")
    createdBy: String,               // userId tvorcu
    createdAt: Timestamp,
    updatedAt: Timestamp,
    settings: {
      allowPublicJoin: bool,         // Povoliť verejné pripojenie cez link
      requireApproval: bool         // Vyžadovať schválenie pri pripojení
    }
  }
  ```

#### Pocket
- **Účel**: Dlhodobá peňaženka pre školu (napr. "Školné 2025", "Výlet")
- **Vzťah**: N:1 so School, 1:N s PocketMembers, 1:N s Transactions
- **Firestore**: `pockets/{pocketId}`
- **Polia**:
  ```dart
  {
    schoolId: String,                // Reference na School
    title: String,                   // Názov pocketu
    description: String?,            // Popis
    targetAmount: double?,           // Cieľová suma (voliteľné)
    currency: String,                // "EUR"
    status: String,                  // "active", "archived", "completed"
    createdBy: String,               // userId tvorcu
    createdAt: Timestamp,
    updatedAt: Timestamp,
    settings: {
      allowContributions: bool,      // Povoliť príspevky
      allowObligations: bool,         // Povoliť záväzky
      autoGeneratePayMe: bool        // Automaticky generovať PayMe linky
    }
  }
  ```

#### PocketMember
- **Účel**: Člen pocketu (študent, rodič, učiteľ)
- **Vzťah**: N:1 s Pocket, N:1 s User (voliteľné)
- **Firestore**: `pockets/{pocketId}/members/{memberId}`
- **Polia**:
  ```dart
  {
    pocketId: String,                // Reference na Pocket
    userId: String?,                 // Reference na User (ak je prihlásený)
    name: String,                    // Meno (povinné)
    email: String?,                  // Email (voliteľné)
    role: String,                    // "member", "admin", "school_admin"
    iban: String?,                   // IBAN (ak je overený)
    fullName: String?,               // Plné meno (ak je overený)
    balance: double,                 // Aktuálny zostatok (môže byť záporný = dlh)
    joinedAt: Timestamp,
    updatedAt: Timestamp
  }
  ```

#### Transaction
- **Účel**: Záznam o príspevku alebo záväzku
- **Vzťah**: N:1 s Pocket, N:1 s PocketMember
- **Firestore**: `pockets/{pocketId}/transactions/{transactionId}`
- **Polia**:
  ```dart
  {
    pocketId: String,                // Reference na Pocket
    memberId: String,                // Reference na PocketMember
    type: String,                    // "contribution" (príspevok) alebo "obligation" (záväzok)
    amount: double,                  // Suma (vždy kladná)
    description: String?,            // Popis transakcie
    createdBy: String,               // userId tvorcu transakcie
    createdAt: Timestamp,
    status: String,                  // "pending", "confirmed", "cancelled"
    payMeLink: String?               // PayMe link (ak bol vygenerovaný)
  }
  ```

#### Invite
- **Účel**: Pozvánka na pripojenie k pocketu
- **Vzťah**: N:1 s Pocket
- **Firestore**: `pockets/{pocketId}/invites/{inviteId}`
- **Polia**:
  ```dart
  {
    pocketId: String,                // Reference na Pocket
    code: String,                    // Unikátny kód (napr. "ABC123")
    createdBy: String,               // userId tvorcu
    expiresAt: Timestamp?,           // Dátum expirácie (voliteľné)
    maxUses: int?,                   // Maximálny počet použití (voliteľné)
    usedCount: int,                  // Počet použití
    createdAt: Timestamp
  }
  ```

### 2.2 Vzťahy medzi entitami

```
School (1) ──< (N) Pocket
Pocket (1) ──< (N) PocketMember
Pocket (1) ──< (N) Transaction
Pocket (1) ──< (N) Invite
User (1) ──< (N) PocketMember (voliteľné)
```

### 2.3 Role a oprávnenia

#### school_admin
- **Kto**: Tvorca školy
- **Oprávnenia**:
  - Vytvoriť/mazať školy
  - Vytvoriť/mazať pockets v škole
  - Spravovať všetkých členov
  - Meniť nastavenia školy

#### pocket_admin
- **Kto**: Tvorca pocketu alebo priradený admin
- **Oprávnenia**:
  - Upravovať pocket (názov, popis, nastavenia)
  - Pridať/odstrániť členov
  - Vytvárať transakcie (príspevky/záväzky)
  - Generovať PayMe linky
  - Zobraziť ledger

#### member
- **Kto**: Bežný člen pocketu
- **Oprávnenia**:
  - Zobraziť pocket a svoj zostatok
  - Zobraziť ledger (len svoje transakcie)
  - Použiť PayMe link na zaplatenie
  - Upraviť svoje údaje (meno, IBAN)

### 2.4 Bezpečnostné úvahy

#### Dôležité obmedzenia
1. **Žiadna úschova peňazí**: Aplikácia len sleduje záväzky a príspevky, neukladá peniaze
2. **PayMe linky**: Generujú sa dynamicky, nie sú uložené (okrem `payMeLink` v Transaction pre históriu)
3. **Overenie identity**: Používateľ môže byť anonymný (len meno) alebo overený (meno + IBAN)
4. **Firestore Security Rules**: Musia zabezpečiť, že:
   - Len členovia pocketu môžu vidieť transakcie
   - Len admins môžu vytvárať/mazať transakcie
   - Len pocket_admin môže meniť nastavenia pocketu

---

## 3. MVP rozsah

### 3.1 Must-have funkcie

#### 3.1.1 Vytvorenie pocketu
- **Kto**: school_admin alebo pocket_admin
- **Čo**:
  - Vytvoriť nový Pocket v rámci školy
  - Nastaviť názov, popis, cieľovú sumu (voliteľné)
  - Nastaviť nastavenia (príspevky/záväzky)
- **UI**: Formulár na vytvorenie pocketu
- **Firestore**: `pockets/{pocketId}`

#### 3.1.2 Pripojenie cez link/QR
- **Kto**: Ktokoľvek s pozvánkou
- **Čo**:
  - Generovať pozvánku (Invite) s unikátnym kódom
  - QR kód obsahuje link: `https://app.com/pocket/join?code=ABC123`
  - Pri otvorení linku sa používateľ pridá ako PocketMember
- **UI**: Dialog s QR kódom a linkom na zdieľanie
- **Firestore**: `pockets/{pocketId}/invites/{inviteId}`

#### 3.1.3 Pridanie záväzkov (obligations)
- **Kto**: pocket_admin
- **Čo**:
  - Vytvoriť Transaction s `type: "obligation"`
  - Priradiť k PocketMember
  - Zmeniť `balance` člena (znížiť)
- **UI**: Formulár na pridanie záväzku (člen + suma + popis)
- **Firestore**: `pockets/{pocketId}/transactions/{transactionId}`

#### 3.1.4 Pridanie príspevkov (contributions)
- **Kto**: pocket_admin
- **Čo**:
  - Vytvoriť Transaction s `type: "contribution"`
  - Priradiť k PocketMember
  - Zmeniť `balance` člena (zvýšiť)
- **UI**: Formulár na pridanie príspevku (člen + suma + popis)
- **Firestore**: `pockets/{pocketId}/transactions/{transactionId}`

#### 3.1.5 Generovanie PayMe linkov
- **Kto**: pocket_admin alebo member (pre svoj dlh)
- **Čo**:
  - Pre každého člena s negatívnym `balance` vygenerovať PayMe link
  - Použiť existujúcu logiku z QuickSplit (`_handlePayMeForYou()`)
  - Link obsahuje: IBAN príjemcu (pocket_admin alebo school_admin), suma (abs(balance)), správa (názov pocketu)
- **UI**: Zoznam členov s tlačidlom "Zaplatiť" pre každého s dlhom
- **Firestore**: Uložiť `payMeLink` do Transaction (voliteľné, pre históriu)

#### 3.1.6 Pocket ledger (história)
- **Kto**: Všetci členovia (len svoje transakcie) alebo admins (všetky)
- **Čo**:
  - Zobraziť zoznam Transaction v pocketu
  - Filtrovať podľa typu (príspevky/záväzky)
  - Zobraziť dátum, sumu, popis, člena
- **UI**: Zoznam transakcií s filtrami
- **Firestore**: Query `pockets/{pocketId}/transactions` (s filtrami)

---

## 4. ERD (textový formát)

### 4.1 Firestore Collections

```
schools/{schoolId}
├─ name: String
├─ code: String (unique)
├─ createdBy: String (userId)
├─ createdAt: Timestamp
├─ updatedAt: Timestamp
└─ settings: {
     allowPublicJoin: bool
     requireApproval: bool
   }

pockets/{pocketId}
├─ schoolId: String (reference to schools)
├─ title: String
├─ description: String?
├─ targetAmount: double?
├─ currency: String
├─ status: String ("active"|"archived"|"completed")
├─ createdBy: String (userId)
├─ createdAt: Timestamp
├─ updatedAt: Timestamp
└─ settings: {
     allowContributions: bool
     allowObligations: bool
     autoGeneratePayMe: bool
   }

pockets/{pocketId}/members/{memberId}
├─ pocketId: String
├─ userId: String? (reference to users, optional)
├─ name: String
├─ email: String?
├─ role: String ("member"|"admin"|"school_admin")
├─ iban: String?
├─ fullName: String?
├─ balance: double
├─ joinedAt: Timestamp
└─ updatedAt: Timestamp

pockets/{pocketId}/transactions/{transactionId}
├─ pocketId: String
├─ memberId: String (reference to members)
├─ type: String ("contribution"|"obligation")
├─ amount: double
├─ description: String?
├─ createdBy: String (userId)
├─ createdAt: Timestamp
├─ status: String ("pending"|"confirmed"|"cancelled")
└─ payMeLink: String?

pockets/{pocketId}/invites/{inviteId}
├─ pocketId: String
├─ code: String (unique per pocket)
├─ createdBy: String (userId)
├─ expiresAt: Timestamp?
├─ maxUses: int?
├─ usedCount: int
└─ createdAt: Timestamp

users/{userId} (existujúce)
├─ fullName: String
├─ iban: String
├─ email: String
└─ updatedAt: Timestamp
```

### 4.2 Indexy (Firestore)

```json
{
  "indexes": [
    {
      "collectionGroup": "pockets",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "schoolId", "order": "ASCENDING" },
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "members",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "pocketId", "order": "ASCENDING" },
        { "fieldPath": "userId", "order": "ASCENDING" }
      ]
    },
    {
      "collectionGroup": "transactions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "pocketId", "order": "ASCENDING" },
        { "fieldPath": "memberId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "transactions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "pocketId", "order": "ASCENDING" },
        { "fieldPath": "type", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "invites",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "pocketId", "order": "ASCENDING" },
        { "fieldPath": "code", "order": "ASCENDING" }
      ]
    }
  ]
}
```

---

## 5. API Endpoints (Firestore patterns)

### 5.1 Schools

#### Vytvoriť školu
```dart
Future<String> createSchool({
  required String name,
  required String userId,
  Map<String, dynamic>? settings,
}) async {
  final doc = await _db.collection('schools').add({
    'name': name,
    'code': _generateSchoolCode(), // Unikátny kód
    'createdBy': userId,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'settings': settings ?? {
      'allowPublicJoin': true,
      'requireApproval': false,
    },
  });
  return doc.id;
}
```

#### Získať školy používateľa
```dart
Stream<List<Map<String, dynamic>>> watchUserSchools(String userId) {
  return _db.collection('schools')
    .where('createdBy', isEqualTo: userId)
    .snapshots()
    .map((snap) => snap.docs.map((doc) => {
      'id': doc.id,
      ...doc.data() as Map<String, dynamic>,
    }).toList());
}
```

### 5.2 Pockets

#### Vytvoriť pocket
```dart
Future<String> createPocket({
  required String schoolId,
  required String title,
  required String userId,
  String? description,
  double? targetAmount,
  Map<String, dynamic>? settings,
}) async {
  final doc = await _db.collection('pockets').add({
    'schoolId': schoolId,
    'title': title,
    'description': description,
    'targetAmount': targetAmount,
    'currency': 'EUR',
    'status': 'active',
    'createdBy': userId,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'settings': settings ?? {
      'allowContributions': true,
      'allowObligations': true,
      'autoGeneratePayMe': true,
    },
  });
  return doc.id;
}
```

#### Získať pockets školy
```dart
Stream<List<Map<String, dynamic>>> watchSchoolPockets(String schoolId) {
  return _db.collection('pockets')
    .where('schoolId', isEqualTo: schoolId)
    .where('status', isEqualTo: 'active')
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snap) => snap.docs.map((doc) => {
      'id': doc.id,
      ...doc.data() as Map<String, dynamic>,
    }).toList());
}
```

### 5.3 PocketMembers

#### Pridať člena
```dart
Future<String> addPocketMember({
  required String pocketId,
  required String name,
  String? userId,
  String? email,
  String role = 'member',
}) async {
  final doc = await _db
    .collection('pockets')
    .doc(pocketId)
    .collection('members')
    .add({
      'pocketId': pocketId,
      'userId': userId,
      'name': name,
      'email': email,
      'role': role,
      'balance': 0.0,
      'joinedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  return doc.id;
}
```

#### Získať členov pocketu
```dart
Stream<List<Map<String, dynamic>>> watchPocketMembers(String pocketId) {
  return _db
    .collection('pockets')
    .doc(pocketId)
    .collection('members')
    .snapshots()
    .map((snap) => snap.docs.map((doc) => {
      'id': doc.id,
      ...doc.data() as Map<String, dynamic>,
    }).toList());
}
```

### 5.4 Transactions

#### Vytvoriť transakciu
```dart
Future<String> createTransaction({
  required String pocketId,
  required String memberId,
  required String type, // "contribution" | "obligation"
  required double amount,
  required String userId,
  String? description,
}) async {
  // Transaction
  final transactionDoc = await _db
    .collection('pockets')
    .doc(pocketId)
    .collection('transactions')
    .add({
      'pocketId': pocketId,
      'memberId': memberId,
      'type': type,
      'amount': amount,
      'description': description,
      'createdBy': userId,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'confirmed',
    });
  
  // Aktualizovať balance člena
  final memberRef = _db
    .collection('pockets')
    .doc(pocketId)
    .collection('members')
    .doc(memberId);
  
  await _db.runTransaction((tx) async {
    final memberSnap = await tx.get(memberRef);
    final currentBalance = (memberSnap.data()?['balance'] as num?)?.toDouble() ?? 0.0;
    final newBalance = type == 'contribution'
      ? currentBalance + amount
      : currentBalance - amount;
    
    tx.update(memberRef, {
      'balance': newBalance,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });
  
  return transactionDoc.id;
}
```

#### Získať transakcie pocketu
```dart
Stream<List<Map<String, dynamic>>> watchPocketTransactions(
  String pocketId, {
  String? memberId,
  String? type,
}) {
  Query query = _db
    .collection('pockets')
    .doc(pocketId)
    .collection('transactions');
  
  if (memberId != null) {
    query = query.where('memberId', isEqualTo: memberId);
  }
  if (type != null) {
    query = query.where('type', isEqualTo: type);
  }
  
  return query
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snap) => snap.docs.map((doc) => {
      'id': doc.id,
      ...doc.data() as Map<String, dynamic>,
    }).toList());
}
```

### 5.5 Invites

#### Vytvoriť pozvánku
```dart
Future<String> createInvite({
  required String pocketId,
  required String userId,
  DateTime? expiresAt,
  int? maxUses,
}) async {
  final code = _generateInviteCode(); // Unikátny kód
  final doc = await _db
    .collection('pockets')
    .doc(pocketId)
    .collection('invites')
    .add({
      'pocketId': pocketId,
      'code': code,
      'createdBy': userId,
      'expiresAt': expiresAt?.toIso8601String(),
      'maxUses': maxUses,
      'usedCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  return doc.id;
}
```

#### Pripojiť sa cez kód
```dart
Future<String?> joinPocketByCode({
  required String pocketId,
  required String code,
  required String name,
  String? userId,
  String? email,
}) async {
  // Nájsť invite
  final inviteQuery = await _db
    .collection('pockets')
    .doc(pocketId)
    .collection('invites')
    .where('code', isEqualTo: code)
    .limit(1)
    .get();
  
  if (inviteQuery.docs.isEmpty) {
    return null; // Neplatný kód
  }
  
  final invite = inviteQuery.docs.first;
  final inviteData = invite.data();
  
  // Skontrolovať expiráciu a maxUses
  final expiresAt = inviteData['expiresAt'] as String?;
  if (expiresAt != null && DateTime.parse(expiresAt).isBefore(DateTime.now())) {
    return null; // Expirované
  }
  
  final maxUses = inviteData['maxUses'] as int?;
  final usedCount = (inviteData['usedCount'] as int?) ?? 0;
  if (maxUses != null && usedCount >= maxUses) {
    return null; // Dosiahnutý limit
  }
  
  // Pridať člena
  final memberId = await addPocketMember(
    pocketId: pocketId,
    name: name,
    userId: userId,
    email: email,
  );
  
  // Zvýšiť usedCount
  await invite.reference.update({
    'usedCount': FieldValue.increment(1),
  });
  
  return memberId;
}
```

### 5.6 PayMe link generovanie

#### Generovať PayMe link pre člena
```dart
String generatePayMeLink({
  required String iban,
  required double amount,
  required String currency,
  required String pocketTitle,
  String? recipientName,
}) {
  final formattedIban = iban.replaceAll(' ', '').toUpperCase();
  final encodedAmount = amount.toStringAsFixed(2);
  final encodedMsg = Uri.encodeQueryComponent('Platba za $pocketTitle');
  final encodedCn = Uri.encodeQueryComponent(recipientName ?? formattedIban);
  
  return 'https://payme.sk/?V=1&IBAN=$formattedIban&AM=$encodedAmount&CC=$currency&MSG=$encodedMsg&CN=$encodedCn';
}
```

---

## 6. Migračný plán (kroky PR)

### PR 1: Firestore Collections Setup
**Cieľ**: Vytvoriť Firestore kolekcie a základné modely

**Zmeny**:
- Vytvoriť `lib/models/school.dart`
- Vytvoriť `lib/models/pocket.dart` (rozšíriť existujúci)
- Vytvoriť `lib/models/pocket_member.dart`
- Vytvoriť `lib/models/transaction.dart`
- Vytvoriť `lib/models/invite.dart`
- Aktualizovať `firestore.indexes.json` s novými indexmi
- Aktualizovať `firestore.rules` s bezpečnostnými pravidlami

**Testovanie**:
- Overiť, že modely sa správne serializujú/deserializujú
- Overiť, že indexy sa vytvorili v Firestore Console

---

### PR 2: FirebaseService rozšírenie
**Cieľ**: Pridať metódy pre Pockets do `FirebaseService`

**Zmeny**:
- Pridať `createSchool()`, `watchUserSchools()`
- Pridať `createPocket()`, `watchSchoolPockets()`, `updatePocket()`
- Pridať `addPocketMember()`, `watchPocketMembers()`, `updatePocketMember()`
- Pridať `createTransaction()`, `watchPocketTransactions()`
- Pridať `createInvite()`, `joinPocketByCode()`
- Pridať `generatePayMeLink()` (reuse z QuickSplit)

**Testovanie**:
- Unit testy pre každú metódu
- Overiť, že transakcie správne aktualizujú balance

---

### PR 3: AppState rozšírenie
**Cieľ**: Pridať state management pre Pockets do `AppState`

**Zmeny**:
- Pridať `_currentSchool`, `_currentPocket`, `_pocketMembers`, `_transactions`
- Pridať gettery a settery
- Pridať metódy na načítanie dát z Firestore
- Pridať listenery na real-time updates

**Testovanie**:
- Overiť, že state sa správne aktualizuje pri zmene v Firestore

---

### PR 4: UI Screens - Schools a Pockets
**Cieľ**: Vytvoriť obrazovky pre správu škôl a pocketov

**Zmeny**:
- Vytvoriť `lib/screens/schools_screen.dart` (zoznam škôl)
- Vytvoriť `lib/screens/create_school_screen.dart`
- Vytvoriť `lib/screens/pockets_list_screen.dart` (zoznam pocketov v škole)
- Vytvoriť `lib/screens/create_pocket_screen.dart` (rozšíriť existujúci)
- Vytvoriť `lib/screens/pocket_detail_screen.dart` (detail pocketu)
- Aktualizovať `lib/screens/main_screen.dart` (pridať navigáciu)

**Testovanie**:
- Overiť, že sa dá vytvoriť škola a pocket
- Overiť, že sa zobrazujú správne dáta

---

### PR 5: UI - Members a Invites
**Cieľ**: Pridať funkcionalitu pre členov a pozvánky

**Zmeny**:
- Vytvoriť `lib/widgets/pocket_members_list.dart`
- Vytvoriť `lib/widgets/invite_dialog.dart` (QR kód + link)
- Vytvoriť `lib/screens/join_pocket_screen.dart` (pripojenie cez kód)
- Pridať logiku na pripojenie cez link (`/?pocket=ABC123`)

**Testovanie**:
- Overiť, že sa dá vytvoriť pozvánka a zobraziť QR kód
- Overiť, že sa dá pripojiť cez kód

---

### PR 6: UI - Transactions
**Cieľ**: Pridať funkcionalitu pre transakcie

**Zmeny**:
- Vytvoriť `lib/widgets/add_transaction_modal.dart` (príspevok/záväzok)
- Vytvoriť `lib/widgets/pocket_ledger.dart` (história transakcií)
- Pridať logiku na aktualizáciu balance pri vytvorení transakcie

**Testovanie**:
- Overiť, že sa dá pridať príspevok a záväzok
- Overiť, že sa balance správne aktualizuje
- Overiť, že sa ledger zobrazuje správne

---

### PR 7: UI - PayMe Integration
**Cieľ**: Integrovať PayMe linky do Pockets

**Zmeny**:
- Vytvoriť `lib/widgets/payme_links_list.dart` (zoznam členov s dlhom)
- Pridať tlačidlo "Zaplatiť" pre každého člena s negatívnym balance
- Reuse logiku z `quicksplit_screen.dart` → `_handlePayMeForYou()`
- Uložiť `payMeLink` do Transaction (voliteľné)

**Testovanie**:
- Overiť, že sa generujú správne PayMe linky
- Overiť, že sa linky otvárajú v novom okne

---

### PR 8: Security Rules a Finalizácia
**Cieľ**: Dokončiť bezpečnostné pravidlá a očistiť kód

**Zmeny**:
- Aktualizovať `firestore.rules` s kompletnými pravidlami:
  ```javascript
  match /pockets/{pocketId} {
    allow read: if request.auth != null;
    allow create: if request.auth != null;
    allow update, delete: if request.auth != null && 
      (resource.data.createdBy == request.auth.uid ||
       exists(/databases/$(database)/documents/pockets/$(pocketId)/members/$(request.auth.uid)));
    
    match /members/{memberId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update: if request.auth.uid == memberId || 
        get(/databases/$(database)/documents/pockets/$(pocketId)).data.createdBy == request.auth.uid;
    }
    
    match /transactions/{transactionId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if false; // Transakcie sa nemôžu meniť
    }
  }
  ```
- Pridať error handling
- Pridať loading states
- Dokumentácia

**Testovanie**:
- Overiť, že security rules fungujú správne
- Overiť, že používateľ bez oprávnení nemôže meniť dáta

---

## 7. Neznáme a otázky

### 7.1 Potrebné overenie v kóde

1. **Škola vs. Pocket hierarchia**:
   - **Otázka**: Je škola povinná, alebo môže existovať pocket bez školy?
   - **Návrh**: Overiť s produktovým tímom. Ak nie je škola povinná, pridať `schoolId` ako voliteľné pole.

2. **User mapping**:
   - **Otázka**: Môže byť jeden User členom viacerých pocketov v rôznych školách?
   - **Návrh**: Áno - `userId` v PocketMember je voliteľné, takže anonymný používateľ môže byť členom bez účtu.

3. **PayMe príjemca**:
   - **Otázka**: Kto je príjemca platby? School admin alebo Pocket admin?
   - **Návrh**: Overiť s produktovým tímom. Predvolené: Pocket admin (tvorca pocketu).

4. **Balance výpočet**:
   - **Otázka**: Má sa balance počítať dynamicky z transakcií alebo sa má ukladať?
   - **Návrh**: Ukladať v `PocketMember.balance` a aktualizovať pri každej transakcii (rýchlejšie query).

5. **Archivácia**:
   - **Otázka**: Ako sa archivujú pockets? Automaticky po dosiahnutí cieľovej sumy?
   - **Návrh**: Manuálne cez `status: "archived"` alebo `status: "completed"`.

### 7.2 Návrhy na overenie

1. **Firestore Security Rules**:
   - Overiť, že pravidlá sú dostatočne prísne pre produkciu
   - Testovať edge cases (anonymný používateľ, viacnásobné role)

2. **Performance**:
   - Overiť, že query s indexmi sú rýchle pre veľké počty transakcií
   - Zvážiť pagination pre ledger

3. **UX**:
   - Overiť, že flow pripojenia cez link je intuitívny
   - Zvážiť notifikácie pri zmene balance

---

## 8. Zhrnutie architektúry

### 8.1 Kľúčové rozhodnutia

1. **Separátne kolekcie pre Pockets**: Pockets sú oddelené od QuickSplit (rôzne use cases)
2. **Subcollections pre Members/Transactions**: Použitie subcollections pre lepšiu organizáciu
3. **Reuse PayMe logiky**: Použitie existujúcej logiky z QuickSplit
4. **Balance v Member**: Ukladanie balance priamo v Member (rýchlejšie query)
5. **Anonymný prístup**: Podpora pre anonymných používateľov (len meno)

### 8.2 Konzistencia s existujúcim kódom

- **State Management**: Použitie Provider pattern (rovnako ako QuickSplit)
- **Firebase Service**: Rozšírenie existujúceho `FirebaseService`
- **UI Styl**: Použitie existujúceho dark theme a Google Fonts
- **PayMe**: Reuse existujúcej logiky generovania linkov

### 8.3 Bezpečnostné obmedzenia

- **Žiadna úschova peňazí**: Aplikácia len sleduje záväzky
- **PayMe linky**: Generujú sa dynamicky, nie sú uložené (okrem histórie)
- **Overenie identity**: Voliteľné (anonymný alebo overený používateľ)

---

---

## 9. FINAL DECISIONS - Implementation-Grade Specification

### 9.1 Firestore Collection Structure (EXACT)

#### Collection Names and Document ID Strategy

1. **`schools/{schoolId}`**
   - **Document ID**: Auto-generated Firestore ID (20 chars)
   - **Justification**: Unikátnosť garantovaná Firestore, jednoduché query

2. **`pockets/{pocketId}`**
   - **Document ID**: Auto-generated Firestore ID (20 chars)
   - **Justification**: Konzistentné s existujúcim `quicksplits/{id}` pattern

3. **`pockets/{pocketId}/members/{memberId}`** (SUBCOLLECTION)
   - **Document ID**: Auto-generated Firestore ID (20 chars)
   - **Justification**: 
     - Lepšia organizácia (všetci členovia pod pocketom)
     - Jednoduchšie query pre pocket members
     - Automatické cascade delete pri mazaní pocketu (ak sa použije)
     - **NOT top-level**: Top-level by vyžadoval `pocketId` filter v každom query

4. **`pockets/{pocketId}/transactions/{transactionId}`** (SUBCOLLECTION)
   - **Document ID**: Auto-generated Firestore ID (20 chars)
   - **Justification**: Rovnaké dôvody ako members, plus immutable histórie

5. **`pockets/{pocketId}/invites/{inviteId}`** (SUBCOLLECTION)
   - **Document ID**: Auto-generated Firestore ID (20 chars)
   - **Justification**: 
     - Invites sú viazané na konkrétny pocket
     - Jednoduchšie query pre pocket invites
     - **NOT top-level**: Top-level by vyžadoval `pocketId` filter

### 9.2 Entity Field Specifications (EXACT)

#### School (`schools/{schoolId}`)

| Field | Type | Required | Default | Validation | Notes |
|-------|------|----------|---------|------------|-------|
| `name` | String | YES | - | min 1, max 100 chars | Názov školy |
| `code` | String | YES | - | unique, uppercase, 6-10 chars | Unikátny kód (napr. "ZSSK001") |
| `createdBy` | String | YES | - | must be valid userId | userId tvorcu |
| `createdAt` | Timestamp | YES | serverTimestamp() | - | Automaticky nastavené |
| `updatedAt` | Timestamp | YES | serverTimestamp() | - | Aktualizované pri každej zmene |
| `settings.allowPublicJoin` | Boolean | NO | `true` | - | Povoliť verejné pripojenie |
| `settings.requireApproval` | Boolean | NO | `false` | - | Vyžadovať schválenie pri pripojení |

**Invariants**:
- `code` musí byť unikátny v celej kolekcii (check pri create)
- `createdBy` musí existovať v `users/{userId}` (soft check)

#### Pocket (`pockets/{pocketId}`)

| Field | Type | Required | Default | Validation | Notes |
|-------|------|----------|---------|------------|-------|
| `schoolId` | String | YES | - | must exist in schools | Reference na School |
| `title` | String | YES | - | min 1, max 100 chars | Názov pocketu |
| `description` | String | NO | `null` | max 500 chars | Popis pocketu |
| `targetAmount` | Double | NO | `null` | > 0 if set | Cieľová suma (voliteľné) |
| `currency` | String | YES | `"EUR"` | enum: ["EUR"] | Mena (zatiaľ len EUR) |
| `status` | String | YES | `"active"` | enum: ["active", "archived", "completed"] | Status pocketu |
| `createdBy` | String | YES | - | must be valid userId | userId tvorcu |
| `createdAt` | Timestamp | YES | serverTimestamp() | - | Automaticky nastavené |
| `updatedAt` | Timestamp | YES | serverTimestamp() | - | Aktualizované pri každej zmene |
| `settings.allowContributions` | Boolean | NO | `true` | - | Povoliť príspevky |
| `settings.allowObligations` | Boolean | NO | `true` | - | Povoliť záväzky |
| `settings.autoGeneratePayMe` | Boolean | NO | `true` | - | Automaticky generovať PayMe linky |

**Invariants**:
- `schoolId` musí existovať v `schools/{schoolId}` (soft check)
- `status` môže byť zmenený len na "archived" alebo "completed" (nie späť na "active")
- `targetAmount` ak je nastavené, musí byť > 0

#### PocketMember (`pockets/{pocketId}/members/{memberId}`)

| Field | Type | Required | Default | Validation | Notes |
|-------|------|----------|---------|------------|-------|
| `pocketId` | String | YES | - | must match parent doc | Reference na Pocket |
| `userId` | String | NO | `null` | must be valid userId if set | Reference na User (voliteľné) |
| `name` | String | YES | - | min 1, max 100 chars | Meno člena |
| `email` | String | NO | `null` | valid email format if set | Email (voliteľné) |
| `role` | String | YES | `"member"` | enum: ["member", "admin", "school_admin"] | Role člena |
| `iban` | String | NO | `null` | SK format (24 chars) if set | IBAN (ak je overený) |
| `fullName` | String | NO | `null` | min 1, max 100 chars if set | Plné meno (ak je overený) |
| `balance` | Double | YES | `0.0` | - | Aktuálny zostatok (môže byť záporný) |
| `joinedAt` | Timestamp | YES | serverTimestamp() | - | Dátum pripojenia |
| `updatedAt` | Timestamp | YES | serverTimestamp() | - | Aktualizované pri každej zmene |

**Invariants**:
- `pocketId` musí zodpovedať parent document ID
- `role` môže byť "school_admin" len ak `userId` zodpovedá `schools/{schoolId}.createdBy`
- `balance` sa aktualizuje len cez transakcie (nie manuálne)
- Ak je `userId` nastavené, `name` a `email` by mali zodpovedať `users/{userId}` (soft check)

**Edge Cases**:
- **Duplicitné pripojenie**: Ak sa používateľ pokúsi pripojiť znova s rovnakým `userId` alebo `email`, vrátiť existujúci `memberId` (nie vytvoriť duplikát)
- **Anonymný člen**: `userId` môže byť `null`, vtedy je člen len pod menom

#### Transaction (`pockets/{pocketId}/transactions/{transactionId}`)

| Field | Type | Required | Default | Validation | Notes |
|-------|------|----------|---------|------------|-------|
| `pocketId` | String | YES | - | must match parent doc | Reference na Pocket |
| `memberId` | String | YES | - | must exist in members | Reference na PocketMember |
| `type` | String | YES | - | enum: ["contribution", "obligation"] | Typ transakcie |
| `amount` | Double | YES | - | > 0 | Suma (vždy kladná) |
| `description` | String | NO | `null` | max 200 chars | Popis transakcie |
| `createdBy` | String | YES | - | must be valid userId | userId tvorcu transakcie |
| `createdAt` | Timestamp | YES | serverTimestamp() | - | Dátum vytvorenia |
| `status` | String | YES | `"confirmed"` | enum: ["pending", "confirmed", "cancelled"] | Status transakcie |
| `payMeLink` | String | NO | `null` | valid URL if set | PayMe link (ak bol vygenerovaný) |

**Invariants**:
- `pocketId` musí zodpovedať parent document ID
- `memberId` musí existovať v `pockets/{pocketId}/members/{memberId}`
- `amount` musí byť > 0
- `type` "contribution" zvyšuje `balance`, "obligation" znižuje `balance`
- Transakcie sú **IMMUTABLE** - po vytvorení sa nemôžu meniť ani mazať
- `status` "cancelled" vyžaduje reverznú transakciu (nie update existujúcej)

**Edge Cases**:
- **Offline writes**: Ak sa transakcia vytvorí offline, `createdAt` bude lokálny timestamp, po synchronizácii sa použije serverTimestamp
- **Conflict handling**: Ak sa balance aktualizuje súčasne z viacerých klientov, použiť Firestore transaction s retry

#### Invite (`pockets/{pocketId}/invites/{inviteId}`)

| Field | Type | Required | Default | Validation | Notes |
|-------|------|----------|---------|------------|-------|
| `pocketId` | String | YES | - | must match parent doc | Reference na Pocket |
| `code` | String | YES | - | unique per pocket, 6-10 chars, alphanumeric | Unikátny kód |
| `createdBy` | String | YES | - | must be valid userId | userId tvorcu |
| `expiresAt` | Timestamp | NO | `null` | future date if set | Dátum expirácie |
| `maxUses` | Integer | NO | `null` | > 0 if set | Maximálny počet použití |
| `usedCount` | Integer | YES | `0` | >= 0 | Počet použití |
| `createdAt` | Timestamp | YES | serverTimestamp() | - | Dátum vytvorenia |

**Invariants**:
- `pocketId` musí zodpovedať parent document ID
- `code` musí byť unikátny v rámci pocketu (nie globálne)
- `usedCount` <= `maxUses` (ak je `maxUses` nastavené)
- `expiresAt` musí byť v budúcnosti (ak je nastavené)

**Edge Cases**:
- **Reuse invite**: Ak sa invite použije znova, zvýšiť `usedCount`, ale nepridať nového člena (ak už existuje)
- **Expiration check**: Pri `joinPocketByCode()` skontrolovať `expiresAt` a `maxUses` pred pridaním člena
- **Multiple uses**: Jeden invite môže byť použitý viackrát (ak `maxUses` nie je nastavené alebo nie je dosiahnutý)

### 9.3 Invariants and Edge Cases

#### Member Joining Twice
**Scenario**: Používateľ sa pokúsi pripojiť k pocketu znova (rovnaký `userId` alebo `email`)

**Handling**:
1. Pred vytvorením nového člena skontrolovať:
   - Ak `userId` nie je `null`: query `pockets/{pocketId}/members` where `userId == {userId}`
   - Ak `userId` je `null` ale `email` nie je `null`: query where `email == {email}`
2. Ak existuje, vrátiť existujúci `memberId` (nie vytvoriť duplikát)
3. Ak neexistuje, vytvoriť nového člena

**Implementation**: `addPocketMember()` musí obsahovať duplicate check

#### Invite Reuse / Expiration
**Scenario**: Invite sa použije po expirácii alebo po dosiahnutí `maxUses`

**Handling**:
1. Pri `joinPocketByCode()`:
   - Skontrolovať `expiresAt`: ak je nastavené a `expiresAt < now()`, vrátiť error
   - Skontrolovať `maxUses`: ak je nastavené a `usedCount >= maxUses`, vrátiť error
2. Ak je invite platný:
   - Zvýšiť `usedCount` (atomic increment)
   - Pridať člena (s duplicate check)
3. Ak invite nie je platný, vrátiť error s dôvodom

**Implementation**: `joinPocketByCode()` musí obsahovať validation checks

#### Pocket Admin Removal
**Scenario**: Posledný admin pocketu sa pokúsi odstrániť alebo zmeniť svoju rolu na "member"

**Handling**:
1. Pred zmenou role alebo odstránením admina skontrolovať:
   - Počet adminov v pocketu (query `pockets/{pocketId}/members` where `role == "admin" OR role == "school_admin"`)
2. Ak je len jeden admin, zakázať:
   - Zmenu role na "member"
   - Odstránenie člena
3. Ak je viac adminov, povoliť zmenu/odstránenie

**Implementation**: `updatePocketMember()` a `removePocketMember()` musí obsahovať admin count check

#### Deleting Pocket / Archiving
**Scenario**: Pocket sa má zmazať alebo archivovať

**Handling**:
1. **Archiving** (`status: "archived"`):
   - Povolené pre `pocket_admin` alebo `school_admin`
   - Nezmení dáta, len skryje pocket v UI
   - Transakcie zostanú zachované
2. **Deleting**:
   - Povolené len pre `school_admin` (tvorca školy)
   - **Cascade delete**: Vymazať všetky subcollections:
     - `pockets/{pocketId}/members`
     - `pockets/{pocketId}/transactions`
     - `pockets/{pocketId}/invites`
   - **Soft delete**: Namiesto hard delete nastaviť `status: "deleted"` a skryť v UI (odporúčané)

**Implementation**: `deletePocket()` musí obsahovať cascade delete alebo soft delete

#### Offline Writes and Conflict Handling
**Scenario**: Transakcia sa vytvorí offline a potom sa synchronizuje

**Handling**:
1. **Offline write**:
   - `createdAt` bude lokálny timestamp (nie serverTimestamp)
   - Po synchronizácii Firestore použije serverTimestamp
2. **Balance update conflict**:
   - Použiť Firestore transaction s retry:
     ```dart
     await _db.runTransaction((tx) async {
       final memberSnap = await tx.get(memberRef);
       final currentBalance = memberSnap.data()['balance'];
       final newBalance = type == 'contribution' 
         ? currentBalance + amount 
         : currentBalance - amount;
       tx.update(memberRef, {'balance': newBalance});
     });
     ```
3. **Retry logic**: Ak transaction zlyhá, retry max 3x s exponential backoff

**Implementation**: `createTransaction()` musí používať Firestore transactions

### 9.4 Firestore Indexes (EXACT)

#### Index 1: Pockets by School and Status
**Query**: `pockets` where `schoolId == X` and `status == "active"` order by `createdAt desc`

**Index**:
```json
{
  "collectionGroup": "pockets",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "schoolId", "order": "ASCENDING" },
    { "fieldPath": "status", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Use Case**: Zobrazenie aktívnych pocketov v škole

---

#### Index 2: My Pockets (by User)
**Query**: `pockets` where `createdBy == userId` order by `createdAt desc`

**Index**:
```json
{
  "collectionGroup": "pockets",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "createdBy", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Use Case**: "Moje pockets" - pockets ktoré som vytvoril

---

#### Index 3: Pocket Members by User
**Query**: `pockets/{pocketId}/members` where `userId == X`

**Index**:
```json
{
  "collectionGroup": "members",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "userId", "order": "ASCENDING" }
  ]
}
```

**Use Case**: Nájsť člena pocketu podľa userId

---

#### Index 4: Transactions by Member
**Query**: `pockets/{pocketId}/transactions` where `memberId == X` order by `createdAt desc`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "memberId", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Use Case**: Zobrazenie transakcií konkrétneho člena

---

#### Index 5: Transactions by Type
**Query**: `pockets/{pocketId}/transactions` where `type == "obligation"` order by `createdAt desc`

**Index**:
```json
{
  "collectionGroup": "transactions",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "type", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

**Use Case**: Filtrovanie transakcií podľa typu (príspevky/záväzky)

---

#### Index 6: Unpaid Obligations for User
**Query**: `pockets/{pocketId}/members` where `userId == X` and `balance < 0`

**Index**:
```json
{
  "collectionGroup": "members",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "userId", "order": "ASCENDING" },
    { "fieldPath": "balance", "order": "ASCENDING" }
  ]
}
```

**Use Case**: Zobrazenie nezaplatených záväzkov používateľa

**Note**: Tento query vyžaduje client-side filter pre `balance < 0` (Firestore nepodporuje `<` operátor priamo)

---

#### Index 7: Invites by Code
**Query**: `pockets/{pocketId}/invites` where `code == X`

**Index**:
```json
{
  "collectionGroup": "invites",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "pocketId", "order": "ASCENDING" },
    { "fieldPath": "code", "order": "ASCENDING" }
  ]
}
```

**Use Case**: Nájsť invite podľa kódu pri pripojení

---

### 9.5 Firebase Security Rules (High Level)

#### Schools Collection
- **Read**: 
  - Všetci prihlásení používatelia môžu čítať školy
  - Alebo: Len členovia školy (cez members) môžu čítať
- **Create**: 
  - Len prihlásení používatelia môžu vytvárať školy
- **Update/Delete**: 
  - Len `createdBy` (school_admin) môže meniť/mazať školu

#### Pockets Collection
- **Read**: 
  - Všetci prihlásení používatelia môžu čítať pockets
  - Alebo: Len členovia pocketu (cez members) môžu čítať
- **Create**: 
  - Len prihlásení používatelia môžu vytvárať pockets
  - `schoolId` musí existovať a `createdBy` musí byť school_admin alebo pocket_admin
- **Update**: 
  - Len `createdBy` (pocket_admin) alebo school_admin môže meniť pocket
- **Delete**: 
  - Len school_admin môže mazať pocket

#### Members Subcollection
- **Read**: 
  - Len členovia pocketu môžu čítať members (cez check, že používateľ je v members)
- **Create**: 
  - Len prihlásení používatelia môžu vytvárať members
  - Alebo: Len pocket_admin môže pridávať members
- **Update**: 
  - Len samotný člen (`memberId == request.auth.uid`) alebo pocket_admin môže meniť member
  - `balance` sa NEMÔŽE meniť priamo (len cez transakcie)
- **Delete**: 
  - Len pocket_admin môže odstraňovať members
  - Posledný admin sa NEMÔŽE odstrániť

#### Transactions Subcollection
- **Read**: 
  - Len členovia pocketu môžu čítať transakcie
  - Members vidia len svoje transakcie, admins vidia všetky
- **Create**: 
  - Len pocket_admin môže vytvárať transakcie
- **Update/Delete**: 
  - **ZAKÁZANÉ** - transakcie sú immutable

#### Invites Subcollection
- **Read**: 
  - Len pocket_admin môže čítať invites
- **Create**: 
  - Len pocket_admin môže vytvárať invites
- **Update**: 
  - Len pocket_admin môže meniť invites (napr. zvýšiť `usedCount`)
- **Delete**: 
  - Len pocket_admin môže mazať invites

---

## 10. MVP PR Plan

### PR 1: Data Models and Firestore Setup
**Scope**:
- Vytvoriť Dart modely: `School`, `Pocket`, `PocketMember`, `Transaction`, `Invite`
- Aktualizovať `firestore.indexes.json` s 7 indexmi
- Aktualizovať `firestore.rules` s high-level pravidlami (nie full implementation)

**Acceptance Criteria**:
- [ ] Všetky modely majú `fromMap()` a `toMap()` metódy
- [ ] Všetky modely validujú required fields a enums
- [ ] `firestore.indexes.json` obsahuje všetkých 7 indexov
- [ ] `firestore.rules` obsahuje základné pravidlá pre všetky kolekcie
- [ ] Indexy sa vytvorili v Firestore Console (manuálne overenie)
- [ ] Unit testy pre model serializáciu/deserializáciu

---

### PR 2: FirebaseService Methods
**Scope**:
- Pridať metódy do `FirebaseService`:
  - Schools: `createSchool()`, `watchUserSchools()`, `getSchool()`
  - Pockets: `createPocket()`, `watchSchoolPockets()`, `updatePocket()`, `archivePocket()`
  - Members: `addPocketMember()`, `watchPocketMembers()`, `updatePocketMember()`, `removePocketMember()` (s duplicate check a admin check)
  - Transactions: `createTransaction()` (s Firestore transaction pre balance), `watchPocketTransactions()`
  - Invites: `createInvite()`, `joinPocketByCode()` (s validation)
  - PayMe: `generatePayMeLink()` (reuse z QuickSplit)

**Acceptance Criteria**:
- [ ] Všetky metódy majú error handling
- [ ] `addPocketMember()` kontroluje duplikáty (userId/email)
- [ ] `createTransaction()` používa Firestore transaction pre balance update
- [ ] `joinPocketByCode()` validuje expiresAt a maxUses
- [ ] `removePocketMember()` kontroluje, že nie je posledný admin
- [ ] Unit testy pre každú metódu (mock Firestore)

---

### PR 3: UI Screens and Basic Flow
**Scope**:
- Vytvoriť obrazovky:
  - `schools_screen.dart` - zoznam škôl
  - `create_school_screen.dart` - vytvorenie školy
  - `pockets_list_screen.dart` - zoznam pocketov v škole
  - `create_pocket_screen.dart` - vytvorenie pocketu
  - `pocket_detail_screen.dart` - detail pocketu (len základné info, bez transakcií)
- Aktualizovať `main_screen.dart` - pridať navigáciu k Pockets

**Acceptance Criteria**:
- [ ] Používateľ môže vytvoriť školu
- [ ] Používateľ môže vytvoriť pocket v škole
- [ ] Zobrazujú sa správne dáta (real-time updates)
- [ ] UI používa existujúci dark theme a Google Fonts
- [ ] Error handling a loading states
- [ ] Manual testing: vytvoriť školu → vytvoriť pocket → zobraziť detail

---

**Dátum vytvorenia**: 2025-01-XX  
**Autor**: Senior Full-Stack Engineer  
**Status**: Implementation-Ready Specification

