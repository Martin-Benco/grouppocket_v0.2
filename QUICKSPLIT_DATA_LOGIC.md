# QuickSplit - Logika ukladania dát a správy skupiny

## 1. ŠTRUKTÚRA DÁT

### 1.1 Globálne údaje (AppState)
```
- _userFullName: String? - meno používateľa z účtu (ak je prihlásený)
- _userIban: String? - IBAN používateľa z účtu (ak je prihlásený)
- _payeeIban: String - IBAN platiteľa (z Firestore, zdieľaný pre všetkých)
- _payeeName: String - meno platiteľa (z Firestore, zdieľaný pre všetkých)
- _payer: String - meno aktuálneho platiteľa
- _currentUserName: String? - meno aktuálneho používateľa v tejto session
- _participants: List<Participant> - zoznam účastníkov
```

### 1.2 Účastník (Participant)
```
- nickname: String? - prezývka účastníka
- iban: String? - IBAN účastníka (VLASTNÝ, len pre tohto účastníka)
- fullName: String? - plné meno účastníka (VLASTNÉ, len pre tohto účastníka)
- authLevel: AuthLevel - úroveň overenia (anonymous/verified)
- amount: double - suma na zaplatenie
- isPaid: bool - či už zaplatil
```

## 2. LOGIKA UKLADANIA DÁT

### 2.1 Tvorca Quicksplitu (bez qs parametra)

#### 2.1.1 Pri vytvorení Quicksplitu
```
┌─────────────────────────────────────┐
│ Tvorca vytvorí Quicksplit           │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Nastaví defaultné hodnoty:          │
│ - payer = "Tvorca Quicksplitu"      │
│ - currentUserName = null            │
│ - participants[0] = "Tvorca..."     │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Tvorca doplní svoje údaje           │
│ (meno + IBAN)                       │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Uloženie:                           │
│ 1. appState.savePaymentData()       │
│    ├─> setUserData()                │
│    │   └─> Firestore (ak prihlásený)│
│    ├─> setPayee(iban, name)         │
│    │   └─> Firestore (quicksplit)   │
│    └─> upgradeParticipant()         │
│        └─> participant.iban = iban  │
│        └─> participant.fullName = name│
│        └─> participant.authLevel = verified│
│ 2. _saveQuickSplitDataToLocalStorage()│
│    └─> sessionStorage (len pre túto session)│
└─────────────────────────────────────┘
```

#### 2.1.2 Pri zmene platiteľa
```
┌─────────────────────────────────────┐
│ Tvorca zmení platiteľa              │
│ (napr. z "Tvorca" na "Ján")         │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Aktualizácia:                       │
│ - _payer = "Ján"                    │
│ - payeeIban = participant["Ján"].iban│
│ - payeeName = participant["Ján"].fullName│
│ - Ulož do Firestore                  │
└─────────────────────────────────────┘
```

### 2.2 Pridávaný účastník (s qs parametrom)

#### 2.2.1 Pri prvom pripojení
```
┌─────────────────────────────────────┐
│ Používateľ otvorí link s qs=...     │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Načíta quicksplit z Firestore       │
│ - participants[]                    │
│ - payer                             │
│ - payeeIban, payeeName              │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Skontroluje sessionStorage          │
│ - Ak má currentUserName → použije    │
│ - Ak nemá → pýta sa na prezývku     │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Pridá sa ako participant:           │
│ - name = prezývka                   │
│ - nickname = prezývka               │
│ - iban = null                     │
│ - fullName = null                   │
│ - authLevel = anonymous             │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Uloženie:                           │
│ 1. appState.setCurrentUserName()    │
│    └─> sessionStorage               │
│ 2. appState.addParticipant()        │
│    └─> Firestore (quicksplit)       │
└─────────────────────────────────────┘
```

#### 2.2.2 Pri doplnení vlastných údajov
```
┌─────────────────────────────────────┐
│ Účastník doplní svoje údaje         │
│ (meno + IBAN)                       │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Uloženie:                           │
│ 1. appState.savePaymentData()       │
│    ├─> setUserData()                │
│    │   └─> Firestore (ak prihlásený)│
│    ├─> upgradeParticipant()         │
│    │   └─> participant[moje].iban = iban│
│    │   └─> participant[moje].fullName = name│
│    │   └─> participant[moje].authLevel = verified│
│    └─> Firestore (quicksplit)       │
│ 2. _saveQuickSplitDataToLocalStorage()│
│    └─> sessionStorage               │
└─────────────────────────────────────┘
```

## 3. LOGIKA ZOBRAZOVANIA TLAČIDIEL

### 3.1 Tvorca Quicksplitu

```
┌─────────────────────────────────────┐
│ quicksplitId == null?                │
└──────────────┬──────────────────────┘
               │
        ┌──────┴──────┐
        │             │
       ANO          NIE
        │             │
        ▼             ▼
┌──────────────┐  ┌──────────────────┐
│ Nemá údaje?  │  │ Som payer?       │
└──────┬───────┘  └──────┬───────────┘
       │                 │
   ┌───┴───┐         ┌───┴───┐
   │       │         │       │
  ANO     NIE      ANO     NIE
   │       │         │       │
   ▼       ▼         ▼       ▼
┌─────┐ ┌─────┐  ┌─────────┐ ┌─────┐
│Dopln│ │Skry│  │Nemám    │ │Skry│
│údaje│ │    │  │údaje?   │ │    │
└─────┘ └─────┘  └────┬────┘ └─────┘
                      │
                 ┌────┴────┐
                 │         │
                ANO       NIE
                 │         │
                 ▼         ▼
            ┌────────┐ ┌─────┐
            │Dopln   │ │Skry │
            │údaje   │ │     │
            └────────┘ └─────┘
```

### 3.2 Pridávaný účastník

```
┌─────────────────────────────────────┐
│ Som payer?                           │
└──────────────┬──────────────────────┘
               │
        ┌──────┴──────┐
        │             │
       ANO          NIE
        │             │
        ▼             ▼
┌──────────────┐  ┌──────────────────┐
│ Mám údaje?   │  │ Payer má údaje?   │
└──────┬───────┘  └──────┬───────────┘
       │                 │
   ┌───┴───┐         ┌───┴───┐
   │       │         │       │
  ANO     NIE      ANO     NIE
   │       │         │       │
   ▼       ▼         ▼       ▼
┌─────┐ ┌─────┐  ┌─────────┐ ┌─────┐
│Skry │ │Dopln│  │Mám čo   │ │Skry │
│     │ │údaje│  │platiť?  │ │     │
└─────┘ └─────┘  └────┬────┘ └─────┘
                     │
                ┌────┴────┐
                │         │
               ANO       NIE
                │         │
                ▼         ▼
           ┌────────┐ ┌─────┐
           │Zaplatiť│ │Skry │
           └────────┘ └─────┘
```

## 4. LOGIKA ZMENY PLATITEĽA

### 4.1 Tvorca zmení platiteľa

```
┌─────────────────────────────────────┐
│ Tvorca vyberie nového platiteľa     │
│ (napr. "Ján")                       │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ appState.setPayer("Ján")            │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Aktualizácia payee údajov:          │
│ - payeeIban = participant["Ján"].iban│
│ - payeeName = participant["Ján"].fullName│
│ - Ak "Ján" nemá údaje:              │
│   - payeeIban = ""                  │
│   - payeeName = ""                  │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Uloženie do Firestore:              │
│ - payer = "Ján"                     │
│ - payeeIban = ...                   │
│ - payeeName = ...                   │
└─────────────────────────────────────┘
```

### 4.2 Synchronizácia pre ostatných

```
┌─────────────────────────────────────┐
│ Firestore sa aktualizuje             │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Všetci účastníci dostanú update     │
│ cez _startWatching()               │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Aktualizácia lokálneho stavu:       │
│ - _payer = nový payer               │
│ - _payeeIban = nový IBAN            │
│ - _payeeName = nové meno            │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ UI sa aktualizuje                    │
│ - Tlačidlá sa zmenia                │
│ - Zobrazia sa správne údaje         │
└─────────────────────────────────────┘
```

## 5. LOGIKA NASTAVENÍ

### 5.1 Tvorca v nastaveniach

```
┌─────────────────────────────────────┐
│ Tvorca otvorí nastavenia            │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Zobrazí sa:                         │
│ - "Doplniť/Zmeniť platobné údaje"   │
│   └─> Zmení svoje vlastné údaje     │
│   └─> participant[tvorca].iban      │
│   └─> participant[tvorca].fullName  │
└─────────────────────────────────────┘
```

### 5.2 Pridávaný účastník v nastaveniach

```
┌─────────────────────────────────────┐
│ Účastník otvorí nastavenia           │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Zobrazí sa:                         │
│ - "Doplniť/Zmeniť platobné údaje"   │
│   └─> Zmení len svoje vlastné údaje │
│   └─> participant[moje].iban        │
│   └─> participant[moje].fullName    │
│   └─> NEMENÍ payee údaje!           │
└─────────────────────────────────────┘
```

## 6. PRAVIDLÁ

### 6.1 Kto môže čo meniť

```
┌─────────────────────────────────────┐
│ Tvorca:                             │
│ ✓ Môže meniť platiteľa              │
│ ✓ Môže meniť svoje údaje            │
│ ✓ Môže pridať/odstrániť účastníkov │
│ ✗ NEMÔŽE meniť údaje iných         │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Pridávaný účastník:                 │
│ ✓ Môže meniť len svoje údaje        │
│ ✗ NEMÔŽE meniť platiteľa            │
│ ✗ NEMÔŽE meniť údaje iných         │
│ ✗ NEMÔŽE pridať/odstrániť účastníkov│
└─────────────────────────────────────┘
```

### 6.2 Ukladanie údajov

```
┌─────────────────────────────────────┐
│ Každý participant má:               │
│ - Vlastný iban (String?)            │
│ - Vlastné fullName (String?)        │
│ - Vlastný authLevel                 │
│                                     │
│ Payee údaje (zdieľané):             │
│ - payeeIban = participant[payer].iban│
│ - payeeName = participant[payer].fullName│
│ - Synchronizované cez Firestore     │
└─────────────────────────────────────┘
```

### 6.3 Session Storage

```
┌─────────────────────────────────────┐
│ Tvorca:                             │
│ - amount                            │
│ - participants[]                    │
│ - payer                             │
│ - currentUserName                   │
│ - quicksplitId                      │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Pridávaný účastník:                 │
│ - currentUserName                   │
│ - quicksplitId (ak existuje)        │
└─────────────────────────────────────┘
```

## 7. FLOW DIAGRAM - Ukladanie údajov

```
┌─────────────────────────────────────┐
│ Používateľ doplní údaje             │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Identifikácia používateľa           │
│ - currentUserName                  │
│ - Alebo participant index           │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ appState.savePaymentData()          │
│ ├─> setUserData()                   │
│ │   └─> Firestore (ak prihlásený)   │
│ ├─> upgradeParticipant()           │
│ │   └─> participant[moje].iban     │
│ │   └─> participant[moje].fullName│
│ │   └─> participant[moje].authLevel│
│ └─> Ak som payer:                   │
│     └─> setPayee()                  │
│         └─> payeeIban = iban       │
│         └─> payeeName = fullName   │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Uloženie do Firestore:              │
│ - participants[] (celý zoznam)      │
│ - payeeIban (ak som payer)          │
│ - payeeName (ak som payer)          │
│ - payer (ak som tvorca)             │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│ Synchronizácia pre ostatných:       │
│ - Všetci dostanú update             │
│ - Každý má svoje údaje              │
│ - Payee údaje sa zmenia len ak      │
│   sa zmení payer                    │
└─────────────────────────────────────┘
```

## 8. KĽÚČOVÉ METÓDY

### 8.1 savePaymentData()
```
VSTUP: fullName, iban, participantName
├─> setUserData(fullName, iban)
│   └─> Firestore (ak prihlásený)
├─> upgradeParticipant(participantName, fullName, iban)
│   └─> participant[participantName].iban = iban
│   └─> participant[participantName].fullName = fullName
│   └─> participant[participantName].authLevel = verified
└─> Ak participantName == payer:
    └─> setPayee(iban, fullName)
        └─> payeeIban = iban
        └─> payeeName = fullName
        └─> Firestore (quicksplit)
```

### 8.2 setPayer()
```
VSTUP: newPayer
├─> _payer = newPayer
├─> Nájdeme participant[newPayer]
├─> payeeIban = participant[newPayer].iban ?? ""
├─> payeeName = participant[newPayer].fullName ?? ""
└─> Firestore (quicksplit)
```

### 8.3 upgradeParticipant()
```
VSTUP: name, fullName, iban
├─> Nájdeme participant[name]
├─> participant.iban = iban
├─> participant.fullName = fullName
├─> participant.authLevel = verified
└─> Firestore (quicksplit)
```

## 9. ZÁVER

**Kľúčové body:**
1. Každý participant má svoje vlastné údaje (iban, fullName)
2. Payee údaje sa odvodzujú z aktuálneho platiteľa
3. Tvorca môže meniť platiteľa, ostatní nie
4. Každý môže meniť len svoje vlastné údaje
5. Údaje sa synchronizujú cez Firestore
6. Session storage sa používa len pre aktuálnu session

