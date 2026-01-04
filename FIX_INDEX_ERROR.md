# Oprava chyby: failed-precondition (missing index)

## Rýchle riešenie (bez Firebase CLI)

### Krok 1: Otvoriť link z error message
V aplikácii sa zobrazí error s linkom. Kliknite na link alebo skopírujte ho.

Link má formát:
```
https://console.firebase.google.com/v1/r/project/grouppocket-402df/firestore/indexes?create_composite=...
```

### Krok 2: Vytvoriť index v Firebase Console
1. Otvorte link v prehliadači
2. Firebase Console automaticky vyplní potrebné polia
3. Kliknite na **"Create Index"**
4. Počkajte 2-5 minút, kým sa index vytvorí

### Krok 3: Refresh aplikácie
Po vytvorení indexu refresh aplikáciu a otvorte Pockets tab znova.

---

## Alternatíva: Inštalácia Firebase CLI

Ak chcete používať Firebase CLI v budúcnosti:

### Windows (PowerShell)
```powershell
npm install -g firebase-tools
```

### Overenie inštalácie
```powershell
firebase --version
```

### Prihlásenie
```powershell
firebase login
```

### Nasadenie indexov
```powershell
firebase deploy --only firestore:indexes
```

---

## Potrebný index

**Collection:** `pockets`  
**Fields:**
- `createdBy` (ASCENDING)
- `createdAt` (DESCENDING)

Tento index už existuje v `firestore.indexes.json`, len treba nasadiť do Firebase.

