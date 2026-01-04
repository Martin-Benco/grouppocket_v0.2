# School Pocket Fee - Testovací návod

## ✅ Implementácia dokončená

Všetky požadované funkcie sú implementované. Nasleduje testovací checklist podľa požiadaviek.

---

## 📋 Testovací checklist

### 1. Admin nastaví feeConfig (400€)

**Kroky:**
1. Prihlásiť sa ako admin
2. Otvoriť Pocket detail
3. V Summary card kliknúť "Nastaviť platbu"
4. Vyplniť formulár:
   - **Suma na člena:** 400
   - **IBAN príjemcu:** napr. `SK12 3456 7890 1234 5678 9012`
   - **Šablóna poznámky:** `Stužková 4.SC – {memberName}`
5. Kliknúť "Uložiť"

**Očakávaný výsledok:**
- ✅ Zobrazí sa success message "Nastavenie platby uložené"
- ✅ V Summary card sa zobrazí sekcia "Platby" s:
  - Cieľ: 0€ (0 členov)
  - Vyzbierané: 0€
  - Zostáva: 0€
  - Progress bar na 0%

---

### 2. Pozvanie a pripojenie 2 členov

**Kroky:**
1. Admin klikne "Pozvať členov" v Summary card
2. Zobrazí sa invite code (napr. `ABC12345`)
3. Admin zdieľa kód s 2 členmi
4. **Member1:** Otvorí JoinPocketScreen, zadá invite code, meno, email, pripojí sa
5. **Member2:** Rovnako sa pripojí

**Očakávaný výsledok:**
- ✅ Oba členovia sa pridali do members subcollection
- ✅ V Summary card sa zobrazí:
  - Cieľ: 800€ (400 * 2)
  - Vyzbierané: 0€
  - Zostáva: 800€
  - Progress: 0%

---

### 3. Member1 platí 400€ → PAID

**Kroky:**
1. Member1 sa prihlási
2. Otvorí Pocket detail → tab "Členovia"
3. Overiť svoj status:
   - Status chip: "Nezaplatené" (červená)
   - Zaplatil: 0€
   - Zostáva: 400€
   - Tlačidlo "Zaplatiť"
4. Klikne "Zaplatiť"
5. Otvorí sa PayMe link v bank app
6. Zobrazí sa dialog "Odoslal/a si platbu?"
7. Klikne "Áno"

**Očakávaný výsledok:**
- ✅ Zobrazí sa success message "Platba zaznamenaná"
- ✅ Status sa zmení na "Zaplatené" (zelená)
- ✅ Zaplatil: 400€
- ✅ Zostáva: 0€
- ✅ Tlačidlo "Zaplatiť" zmizne, zobrazí sa "Zaplatené"
- ✅ V Summary card:
  - Vyzbierané: 400€
  - Zostáva: 400€
  - Progress: 50%

---

### 4. Member2 platí 50€ → PARTIAL, outstanding 350€

**Kroky:**
1. Member2 sa prihlási
2. Otvorí Pocket detail → tab "Členovia"
3. Overiť svoj status:
   - Status chip: "Nezaplatené" (červená)
   - Zostáva: 400€
4. Klikne "Zaplatiť"
5. Potvrdí platbu 50€

**Očakávaný výsledok:**
- ✅ Status sa zmení na "Čiastočne" (oranžová)
- ✅ Zaplatil: 50€
- ✅ Zostáva: 350€
- ✅ Tlačidlo "Zaplatiť" zostáva (outstanding > 0)
- ✅ V Summary card:
  - Vyzbierané: 450€ (400 + 50)
  - Zostáva: 350€
  - Progress: 56.25% (450/800)

---

### 5. Filtre v Members tab

**Kroky:**
1. Admin otvorí Pocket detail → tab "Členovia"
2. Overiť, že sú zobrazené filter chips:
   - Všetci
   - Nezaplatené
   - Čiastočne
   - Zaplatené
3. Klikne "Nezaplatené"

**Očakávaný výsledok:**
- ✅ Zobrazí sa len Member2 (ak Member1 už zaplatil)
- ✅ Member1 sa nezobrazí

**Kroky:**
4. Klikne "Čiastočne"

**Očakávaný výsledok:**
- ✅ Zobrazí sa len Member2

**Kroky:**
5. Klikne "Zaplatené"

**Očakávaný výsledok:**
- ✅ Zobrazí sa len Member1

**Kroky:**
6. Klikne "Všetci"

**Očakávaný výsledok:**
- ✅ Zobrazia sa obaja členovia

---

### 6. Percent calculation

**Kroky:**
1. Admin otvorí Pocket detail
2. Overiť Summary card sekciu "Platby"

**Očakávaný výsledok:**
- ✅ **Cieľ:** 800€ (400 * 2 členovia)
- ✅ **Vyzbierané:** 450€ (400 + 50)
- ✅ **Zostáva:** 350€ (800 - 450)
- ✅ **Progress:** 56.25% (450/800 = 0.5625)
- ✅ Progress bar zobrazuje správne percento

---

### 7. Security rules

**Test 1: Member nemôže vytvoriť feePayment pre iného člena**
- [ ] Member1 sa pokúsi vytvoriť feePayment transaction s `payerUserId = Member2.userId`
- [ ] Overiť, že Firestore rules odmietnu požiadavku

**Test 2: Member nemôže upraviť feeConfig**
- [ ] Member1 sa pokúsi upraviť feeConfig v Pocket dokumente
- [ ] Overiť, že Firestore rules odmietnu požiadavku

**Test 3: Member nemôže zmeniť status pending->confirmed**
- [ ] Member1 vytvorí feePayment transaction (status=pending)
- [ ] Member1 sa pokúsi zmeniť status na confirmed
- [ ] Overiť, že Firestore rules odmietnu požiadavku

**Test 4: Admin môže upraviť feeConfig**
- [ ] Admin upraví feeConfig (zmení amountPerMember)
- [ ] Overiť, že sa zmena uložila

**Test 5: Admin môže zmeniť status pending->confirmed**
- [ ] Admin otvorí transaction s status=pending
- [ ] Admin zmení status na confirmed
- [ ] Overiť, že sa zmena uložila a totalCollected sa aktualizoval

---

## 🔍 Edge cases na testovanie

1. **Member platí viac ako je potrebné:**
   - Member zaplatí 500€ namiesto 400€
   - Overiť, že status = "paid", outstanding = 0€

2. **Member platí po častiach:**
   - Member zaplatí 200€, potom 200€
   - Overiť, že status = "paid" po druhej platbe

3. **Filter s prázdnym výsledkom:**
   - Ak všetci členovia zaplatili, filter "Nezaplatené" by mal zobraziť "Žiadni členovia pre vybraný filter"

4. **Fee config disabled:**
   - Admin vypne feeConfig (enabled=false)
   - Overiť, že sa filtre a fee stats nezobrazujú
   - Overiť, že sa zobrazuje legacy balance display

---

## 📝 Poznámky

- **Status transactions:** MVP používa `status=pending` po vytvorení. Admin môže neskôr zmeniť na `confirmed`.
- **Percent calculation:** Používa len `confirmed` transakcie pre totalCollected.
- **Filtering:** Client-side filtering pomocou `_getFilteredMembers()` metódy.
- **PayMe flow:** Po otvorení PayMe linku sa zobrazí potvrdzovací dialog s 500ms delay.

---

**Status:** ✅ Všetky funkcie implementované a pripravené na testovanie

