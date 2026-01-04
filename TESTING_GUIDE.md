# Návod na testovanie GroupPocket

## 🚀 Spustenie aplikácie

### Web (najjednoduchšie)
```bash
flutter run -d chrome
```
alebo
```bash
flutter run -d web-server
```

### Android/iOS
```bash
flutter run
```

---

## ✅ Základné testovanie

### 1. Autentifikácia
- [ ] **Registrácia nového používateľa**
  - Email + heslo
  - Google Sign-In
  - Overiť, že sa uložil IBAN a meno

- [ ] **Prihlásenie existujúceho používateľa**
  - Email + heslo
  - Google Sign-In
  - Overiť, že sa načítali uložené údaje

- [ ] **Odhlásenie**
  - Overiť, že sa používateľ odhlásil

### 2. QuickSplit (existujúca funkcionalita)
- [ ] **Vytvorenie QuickSplit**
  - Pridať účastníkov
  - Pridať výdavky
  - Overiť výpočet zostatkov

- [ ] **PayMe linky**
  - Generovanie PayMe linkov
  - Otvorenie bankovej aplikácie

### 3. Škola (PR4)
- [ ] **Registrácia školy**
  - Vytvoriť školu cez "Registrácia školy"
  - Overiť, že sa vygeneroval `schoolCode`
  - Skopírovať kód

- [ ] **Pripojenie ku škole**
  - Použiť `schoolCode` z registrácie
  - Overiť, že sa používateľ pripojil
  - Overiť zobrazenie v "Škola" sekcii

- [ ] **Odpojenie od školy**
  - Overiť, že sa používateľ odpojil

### 4. Pockety (PR3)
- [ ] **Vytvorenie pocketu**
  - Vytvoriť nový pocket
  - Zadať názov, cieľovú sumu (voliteľné)
  - Overiť, že sa pocket vytvoril a zobrazí v zozname

- [ ] **Zoznam pocketov**
  - Overiť, že sa zobrazujú vytvorené pockets
  - Overiť prázdny stav (ak nie sú žiadne)

- [ ] **Detail pocketu**
  - Otvoriť pocket
  - Overiť zobrazenie členov
  - Overiť zobrazenie transakcií (ledger)

- [ ] **Pridanie transakcie**
  - Pridať "obligation" (záväzok)
  - Pridať "contribution" (príspevok)
  - Overiť, že sa zobrazuje v ledgeri

- [ ] **PayMe link pre člena**
  - Vygenerovať PayMe link pre člena
  - Overiť, že sa otvorí banková aplikácia

- [ ] **Pozvánka do pocketu**
  - Vytvoriť pozvánku (invite code)
  - Zdieľať kód
  - Pripojiť sa cez kód
  - Overiť, že sa používateľ pridal ako člen

---

## 🐛 Testovanie edge cases

### Chybové stavy
- [ ] **Neplatný invite kód**
  - Skúsiť pripojiť sa s neplatným kódom
  - Overiť, že sa zobrazí správna chybová správa

- [ ] **Neplatný school code**
  - Skúsiť pripojiť sa s neplatným school code
  - Overiť chybovú správu

- [ ] **Duplicitné pripojenie**
  - Skúsiť pripojiť sa do pocketu, kde už som členom
  - Overiť správnu správu

- [ ] **Offline režim**
  - Odpojiť internet
  - Skúsiť vytvoriť pocket/transakciu
  - Overiť chybovú správu

### Prázdne stavy
- [ ] **Prázdny zoznam pocketov**
  - Overiť, že sa zobrazuje empty state s CTA tlačidlami

- [ ] **Prázdny ledger**
  - Overiť, že sa zobrazuje správny empty state

- [ ] **Pocket bez členov**
  - Overiť správne zobrazenie

---

## 🔍 Kontrola funkcií

### Firestore
- [ ] **Kontrola dát v Firebase Console**
  - Overiť, že sa vytvárajú správne dokumenty
  - Overiť security rules (skúsiť neautorizovaný prístup)

### Indexy
- [ ] **Kontrola Firestore indexov**
  - Overiť, že všetky potrebné indexy sú vytvorené
  - Overiť status "Enabled" pre všetky indexy

### Performance
- [ ] **Rýchlosť načítania**
  - Overiť, že sa dáta načítavajú rýchlo
  - Overiť, že nie sú nekonečné loading stavy

---

## 📱 Testovacie scenáre

### Scenár 1: Nový používateľ
1. Registrácia
2. Pripojenie ku škole
3. Vytvorenie pocketu
4. Pridanie transakcie
5. Generovanie PayMe linku

### Scenár 2: Existujúci používateľ
1. Prihlásenie
2. Zobrazenie existujúcich pocketov
3. Pridanie nového člena do pocketu
4. Vytvorenie pozvánky

### Scenár 3: Škola
1. Admin vytvorí školu
2. Získa `schoolCode`
3. Zdieľa kód študentom
4. Študenti sa pripoja
5. Všetci môžu vytvárať pockets

---

## 🛠️ Debugovanie

### Flutter DevTools
```bash
flutter pub global activate devtools
flutter pub global run devtools
```

### Logy
- Otvoriť Developer Console (F12 v prehliadači)
- Sledovať `print()` výstupy v konzole

### Firebase Console
- https://console.firebase.google.com/project/grouppocket-402df
- Firestore Database → sledovať zmeny v dátach
- Firestore Indexes → kontrolovať stav indexov

---

## ✅ Checklist pred demo

- [ ] Všetky indexy sú vytvorené a "Enabled"
- [ ] Security rules sú nasadené
- [ ] Aplikácia sa spúšťa bez chýb
- [ ] Základné funkcie fungujú
- [ ] Chybové stavy sú ošetrené
- [ ] UI je konzistentné a čitateľné
- [ ] Loading stavy fungujú správne
- [ ] Empty states sú zobrazené

---

## 📝 Zaznamenávanie problémov

Pri nájdení problému zaznamenajte:
1. **Čo sa stalo** (kroky na reprodukciu)
2. **Očakávané správanie**
3. **Skutočné správanie**
4. **Screenshot/error message**
5. **Flutter verzia** (`flutter --version`)
6. **Platforma** (web/Android/iOS)

---

## 🚨 Známe problémy

- Indexy musia byť vytvorené v Firebase pred použitím Pockets
- School code sa generuje automaticky pri registrácii školy
- PayMe linky fungujú len na zariadeniach s nainštalovanou bankovou aplikáciou

---

**Tip:** Začnite s jednoduchými scenármi a postupne prechádzajte na komplexnejšie. Testujte na rôznych prehliadačoch/zariadeniach.

