# School Pocket Fee - Implementácia

## ✅ Implementované

### A) Data Model

#### 1. FeeConfig Model (`lib/models/fee_config.dart`)
- `enabled`: bool
- `amountPerMember`: number
- `currency`: "EUR"
- `recipientUserId`: string (admin uid)
- `recipientIban`: string
- `paymentNoteTemplate`: string (s podporou `{memberName}`)
- `dueDate`: optional DateTime
- `createdAt`/`updatedAt`: DateTime

#### 2. PocketData rozšírenie
- Pridané pole `feeConfig?: FeeConfig` do `PocketData`
- Serializácia/deserializácia podporuje feeConfig

#### 3. PocketTransaction rozšírenie
- `feePayment`: bool (default: false)
- `payerUserId`: string? (ID člena, ktorý platí)
- `status`: TransactionStatus (pending|confirmed|cancelled)

### B) Calculations

#### Repository metódy (`lib/repositories/pocket_repository.dart`)
1. **`calculateMemberFeeStatus`**:
   - Vypočíta `paid` = sum(contribution.amount where feePayment==true and payerUserId==memberId and status in (confirmed, pending))
   - Vypočíta `outstanding` = max(0, amountPerMember - paid)
   - Určí `status` = 'unpaid' | 'partial' | 'paid'

2. **`calculateFeeTotals`**:
   - `totalTarget` = amountPerMember * memberCount
   - `totalCollected` = sum(confirmed contributions linked to feePayment)
   - `remaining` = totalTarget - totalCollected
   - `percent` = totalCollected / totalTarget (clamp 0..1)

3. **`updateFeeConfig`**:
   - Uloží feeConfig do Pocket dokumentu

#### Provider metódy (`lib/providers/pocket_state.dart`)
- `updateFeeConfig()` - aktualizuje fee config
- `calculateMemberFeeStatus()` - vypočíta status pre člena
- `calculateFeeTotals()` - vypočíta celkové štatistiky
- `addFeePaymentTransaction()` - pridá fee payment transakciu

### C) UI Changes

#### 1. Summary Card (`lib/screens/pocket_detail_screen.dart`)
- Zobrazuje fee stats ak je `feeConfig.enabled == true`:
  - Cieľ (totalTarget)
  - Vyzbierané (totalCollected)
  - Zostáva (remaining)
  - Progress bar s percentom
- Tlačidlo "Nastaviť platbu" pre adminov (ak feeConfig nie je enabled)

#### 2. FeeConfigSetupScreen (`lib/screens/fee_config_setup_screen.dart`)
- Formulár pre admina:
  - Enable toggle
  - Suma na člena (amountPerMember)
  - IBAN príjemcu (recipientIban)
  - Šablóna poznámky (paymentNoteTemplate s {memberName})
- Validácia a uloženie

#### 3. Members Tab
- **Filtre** (len ak je feeConfig enabled):
  - Všetci / Nezaplatené / Čiastočne / Zaplatené
- **Member Card** zobrazuje:
  - Status chip (Nezaplatené/Čiastočne/Zaplatené) s farbou
  - Zaplatil: X €
  - Zostáva: Y €
  - Tlačidlo "Zaplatiť" (ak outstanding > 0)
  - Text "Zaplatené" (ak paid > 0 a outstanding == 0)

#### 4. PayMe Flow
- **`_handleFeePayMe`**:
  - Generuje PayMe link s recipientIban, amount=outstanding, note=formatNote(memberName)
  - Otvorí bank app
  - Zobrazí potvrdzovací dialog: "Odoslal/a si platbu?"
  - Ak áno: vytvorí contribution transaction s `feePayment=true`, `payerUserId=currentUserId`, `status=pending`
- Fallback: zobrazenie linku s možnosťou kopírovania

### D) Security Rules (`firestore.rules`)

#### 1. FeeConfig validácia
- `hasValidFeeConfig()` - validuje štruktúru feeConfig
- Len admin môže vytvoriť/upraviť feeConfig

#### 2. Transaction rules
- `isValidFeePayment()` - kontroluje, že ak `feePayment==true`, potom `payerUserId == auth.uid`
- Len člen môže vytvoriť feePayment transaction pre seba
- Len admin môže zmeniť status `pending -> confirmed`

#### 3. Pocket update rules
- FeeConfig môže upraviť len admin
- Validácia štruktúry feeConfig pri create/update

---

## 📁 Zmenené súbory

1. **lib/models/fee_config.dart** (nový)
   - FeeConfig model
   - FeePaymentStatus enum

2. **lib/models/pocket_data.dart**
   - Pridané `feeConfig?: FeeConfig`

3. **lib/models/pocket_transaction.dart**
   - Pridané `feePayment: bool`
   - Pridané `payerUserId?: string`

4. **lib/repositories/pocket_repository.dart**
   - `updateFeeConfig()`
   - `calculateMemberFeeStatus()`
   - `calculateFeeTotals()`
   - Aktualizovaná `addTransaction()` - podporuje feePayment, payerUserId, status

5. **lib/providers/pocket_state.dart**
   - `updateFeeConfig()`
   - `calculateMemberFeeStatus()`
   - `calculateFeeTotals()`
   - `addFeePaymentTransaction()`

6. **lib/screens/fee_config_setup_screen.dart** (nový)
   - Setup screen pre admina

7. **lib/screens/pocket_detail_screen.dart**
   - Aktualizovaná Summary card - fee stats
   - Aktualizovaný Members tab - filtre, status chips, PayMe button
   - `_handleFeePayMe()` - PayMe flow s potvrdením
   - `_showFeePaymentConfirmation()` - potvrdzovací dialog

8. **firestore.rules**
   - `hasValidFeeConfig()` helper
   - `isValidFeePayment()` helper
   - Aktualizované Pocket rules - feeConfig validácia
   - Aktualizované Transaction rules - feePayment validácia, status transitions

---

## ✅ Testovací checklist

### 1. Admin nastaví feeConfig
- [ ] Admin otvorí Pocket detail
- [ ] Klikne "Nastaviť platbu"
- [ ] Vyplní: amountPerMember=400, recipientIban, noteTemplate="{memberName}"
- [ ] Uloží
- [ ] Overiť, že sa feeConfig uložil do Firestore

### 2. Pozvanie členov
- [ ] Admin pozve 2 členov cez invite code
- [ ] Overiť, že sa členovia pridali do members subcollection

### 3. Member1 platí 400€
- [ ] Member1 sa prihlási
- [ ] Otvorí Pocket detail → Members tab
- [ ] Overiť, že vidí status "Nezaplatené", outstanding=400€
- [ ] Klikne "Zaplatiť"
- [ ] Overiť, že sa otvoril PayMe link s správnym IBAN a sumou
- [ ] Potvrdí "Odoslal/a si platbu?" → Áno
- [ ] Overiť, že sa vytvorila transaction s feePayment=true, status=pending
- [ ] Overiť, že status sa zmenil na "Zaplatené"

### 4. Member2 platí 50€ (čiastočne)
- [ ] Member2 sa prihlási
- [ ] Klikne "Zaplatiť" (outstanding=400€)
- [ ] Potvrdí platbu 50€
- [ ] Overiť, že status = "Čiastočne"
- [ ] Overiť, že Zaplatil=50€, Zostáva=350€

### 5. Filtre
- [ ] Admin otvorí Members tab
- [ ] Klikne "Nezaplatené" → overiť, že sa zobrazí len Member2 (ak Member1 už zaplatil)
- [ ] Klikne "Čiastočne" → overiť, že sa zobrazí Member2
- [ ] Klikne "Zaplatené" → overiť, že sa zobrazí Member1
- [ ] Klikne "Všetci" → overiť, že sa zobrazia obaja

### 6. Percent calculation
- [ ] Admin otvorí Pocket detail
- [ ] Overiť Summary card:
  - Cieľ = 400 * 2 = 800€
  - Vyzbierané = 400 + 50 = 450€
  - Zostáva = 350€
  - Percent = 450/800 = 56.25%

### 7. Security rules
- [ ] Member nemôže vytvoriť feePayment pre iného člena (payerUserId != auth.uid)
- [ ] Member nemôže upraviť feeConfig
- [ ] Member nemôže zmeniť status pending->confirmed
- [ ] Admin môže upraviť feeConfig
- [ ] Admin môže zmeniť status pending->confirmed

---

## 🔧 Technické detaily

### Fee Payment Transaction Flow
1. Member klikne "Zaplatiť"
2. `_handleFeePayMe()` generuje PayMe link
3. Otvorí sa bank app
4. Zobrazí sa potvrdzovací dialog
5. Ak áno: `addFeePaymentTransaction()` vytvorí transaction:
   - `type = contribution`
   - `feePayment = true`
   - `payerUserId = currentUserId`
   - `status = pending` (MVP: môže byť changed to confirmed)
   - `amount = outstanding`
   - `description = feeConfig.formatNote(memberName)`

### Calculations
- **Member status**: Vypočítava sa z transakcií v reálnom čase (FutureBuilder)
- **Pocket totals**: Vypočítavajú sa z confirmed transakcií
- **Filtering**: Client-side filtering podľa statusu

### Security
- **Fee payment**: `payerUserId` musí byť `auth.uid` (enforced v rules)
- **Fee config**: Len admin môže create/update
- **Status change**: Len admin môže zmeniť pending->confirmed

---

**Status:** ✅ MVP implementácia dokončená

