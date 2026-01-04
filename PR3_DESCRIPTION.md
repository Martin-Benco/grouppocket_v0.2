# PR3: Pockets UI MVP Implementation

## Prehľad

Implementácia kompletného UI pre Pockets funkciu v existujúcej Flutter aplikácii. Táto PR pridáva všetky potrebné obrazovky a funkcionalitu pre správu pocketov v školskom prostredí.

## Zmenené súbory

### Nové súbory

1. **lib/providers/pocket_state.dart**
   - Provider pre state management pocketov
   - Streamy pre real-time aktualizácie
   - Metódy pre vytváranie, pripojenie, pridávanie transakcií

2. **lib/screens/pockets_home_screen.dart**
   - Hlavná obrazovka so zoznamom pocketov
   - Empty state s CTA tlačidlami
   - Loading a error stavy

3. **lib/screens/create_pocket_screen.dart**
   - Formulár pre vytvorenie nového pocketu
   - Vytváranie školy (ak neexistuje)
   - Validácia polí

4. **lib/screens/join_pocket_screen.dart**
   - Pripojenie cez pozvánkový kód
   - Podpora deep linkov
   - Error handling pre expirované/neplatné kódy

5. **lib/screens/pocket_detail_screen.dart**
   - Detail pocketu s kartami (Členovia, História)
   - Zobrazenie členov s balance
   - PayMe link generovanie
   - Filtrovanie transakcií

6. **lib/screens/add_transaction_screen.dart**
   - Formulár pre pridanie transakcie
   - Výber typu (záväzok/príspevok)
   - Validácia sumy a člena

### Upravené súbory

1. **lib/main.dart**
   - Pridané PocketRepository a SchoolRepository do providerov
   - Pridaný PocketState provider

2. **lib/screens/pockets_screen.dart**
   - Nahradené placeholderom za PocketsHomeScreen

## Funkcionalita

### A) My Pockets List
- ✅ Zobrazenie zoznamu pocketov používateľa
- ✅ Real-time aktualizácie cez stream
- ✅ Empty state s CTA tlačidlami
- ✅ Loading a error stavy

### B) Pocket Detail
- ✅ Zobrazenie detailu pocketu
- ✅ Karta Členovia s balance a role badges
- ✅ Karta História s transakciami
- ✅ Filtrovanie transakcií (Všetko/Záväzky/Príspevky)
- ✅ Progress bar pre cieľovú sumu

### C) Create Pocket
- ✅ Formulár s validáciou
- ✅ Vytváranie školy (ak neexistuje)
- ✅ Voliteľné polia (popis, cieľová suma)
- ✅ Navigácia na detail po vytvorení

### D) Join Pocket
- ✅ Pripojenie cez pozvánkový kód
- ✅ Podpora deep linkov (pocketId v URL)
- ✅ Error handling (expirovaný/neplatný kód, už člen)
- ✅ Automatické vyplnenie mena z auth

### E) Add Transaction
- ✅ Výber typu (záväzok/príspevok)
- ✅ Výber člena
- ✅ Validácia sumy (> 0)
- ✅ Voliteľná poznámka
- ✅ Automatická aktualizácia balance

### F) PayMe Integration
- ✅ Generovanie PayMe linkov pre členov s negatívnym balance
- ✅ Reuse logiky z QuickSplit
- ✅ Otvorenie v novom okne (web)
- ✅ Prefill sumy a poznámky

## State Management

- **PocketState**: ChangeNotifier provider
  - Streamy pre real-time aktualizácie
  - Loading stavy pre všetky operácie
  - Error handling
  - Metódy pre CRUD operácie

## UX Features

- ✅ Loading indikátory
- ✅ Error stavy s retry
- ✅ Form validácia
- ✅ Null-safe handling
- ✅ Slovak UI strings
- ✅ Konzistentný štýl s aplikáciou

## PayMe Link Generation

Reuse existujúcej logiky z `quicksplit_screen.dart`:
- Formát: `https://payme.sk/?V=1&IBAN=...&AM=...&CC=EUR&CN=...&MSG=...`
- Otvorenie v novom okne cez `html.window.open()`
- Prefill sumy, IBAN, mena a poznámky

## Navigácia

- Pockets tab už existuje v MainScreen
- PocketsScreen teraz zobrazuje PocketsHomeScreen
- Všetky nové obrazovky používajú MaterialPageRoute

## Testovanie

### Manuálne testovanie

1. **Vytvorenie pocketu**:
   - Otvoriť Pockets tab
   - Kliknúť "Vytvoriť Pocket"
   - Vytvoriť školu (ak neexistuje)
   - Vyplniť názov, voliteľne popis a cieľovú sumu
   - Overiť navigáciu na detail

2. **Pripojenie cez kód**:
   - Kliknúť "Pripojiť sa cez kód"
   - Zadať pozvánkový kód
   - Vyplniť meno
   - Overiť pripojenie a navigáciu na detail

3. **Pridanie záväzku**:
   - Otvoriť detail pocketu
   - Kliknúť FAB (len pre adminov)
   - Vybrať typ "Záväzok"
   - Vybrať člena, zadať sumu
   - Overiť aktualizáciu balance

4. **Pridanie príspevku**:
   - Rovnako ako záväzok, ale typ "Príspevok"
   - Overiť zvýšenie balance

5. **PayMe link**:
   - Nájsť člena s negatívnym balance
   - Kliknúť ikonu platby
   - Overiť otvorenie PayMe linku v novom okne

6. **Real-time aktualizácie**:
   - Otvoriť pocket v dvoch oknách
   - Pridať transakciu v jednom
   - Overiť aktualizáciu v druhom

## Známé obmedzenia

1. **Progress výpočet**: Zjednodušený - nepočíta sa skutočne z transakcií
2. **Deep link handling**: Základná podpora, nie je plne integrovaná do MainScreen
3. **School selection**: V CreatePocketScreen sa vždy vytvára nová škola (MVP)
4. **PayMe link**: Zobrazuje sa dialog namiesto priameho otvorenia (pre testovanie)
5. **Transaction filters**: Filtrovanie je len UI, nie server-side

## Ďalšie kroky (mimo PR3)

- School onboarding flow
- Admin panel pre správu pocketov
- QR kód generovanie pre invites
- Notifikácie pri zmene balance
- Export histórie transakcií
- Pagination pre veľké zoznamy

