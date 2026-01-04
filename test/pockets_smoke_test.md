# Pockets Smoke Test Checklist

Tento dokument obsahuje základný smoke test pre Pockets funkcionalitu pred školskou demonštráciou.

## Predpoklady

- Firebase projekt je nastavený a funguje
- Používateľ je prihlásený
- Firestore security rules sú nasadené
- Firestore indexy sú vytvorené

---

## Test 1: Vytvorenie Pocketu

**Kroky:**
1. Otvoriť aplikáciu
2. Prejsť na tab "Pockets"
3. Kliknúť "Vytvoriť Pocket"
4. Vyplniť názov školy (napr. "Test School")
5. Kliknúť "Vytvoriť školu"
6. Vyplniť názov pocketu (napr. "Test Pocket")
7. Voliteľne: zadať popis a cieľovú sumu
8. Kliknúť "Vytvoriť Pocket"

**Očakávaný výsledok:**
- ✅ Škola sa vytvorí úspešne
- ✅ Pocket sa vytvorí úspešne
- ✅ Automatická navigácia na detail pocketu
- ✅ V detaili sa zobrazí názov pocketu
- ✅ Tvorca je automaticky pridaný ako admin člen

**Edge cases:**
- ❌ Prázdny názov pocketu → zobrazí sa chybová správa
- ❌ Neplatná cieľová suma (≤ 0) → zobrazí sa chybová správa
- ❌ Duplicitné kliknutie → tlačidlo je disabled počas vytvárania

---

## Test 2: Pripojenie cez Pozvánkový Kód

**Kroky:**
1. Vytvoriť pocket (ako v Test 1)
2. V detaili pocketu kliknúť FAB (len pre adminov)
3. Vytvoriť pozvánku (ak je funkcia dostupná)
4. Získať pozvánkový kód
5. Odhlásiť sa alebo použiť iný účet
6. Prejsť na "Pockets" → "Pripojiť sa cez kód"
7. Zadať pozvánkový kód
8. Zadať meno
9. Kliknúť "Pripojiť sa"

**Očakávaný výsledok:**
- ✅ Úspešné pripojenie
- ✅ Navigácia na detail pocketu
- ✅ Nový člen sa zobrazí v zozname členov
- ✅ Zobrazí sa success snackbar

**Edge cases:**
- ❌ Neplatný kód → "Neplatný alebo expirovaný kód"
- ❌ Ešte raz sa pripojiť s rovnakým kódom → "Už si členom tohto pocketu"
- ❌ Prázdny kód → validácia formulára
- ❌ Prázdne meno → validácia formulára

---

## Test 3: Pridanie Záväzku

**Kroky:**
1. Otvoriť existujúci pocket (ako admin)
2. Kliknúť FAB (+)
3. Vybrať typ "Záväzok"
4. Vybrať člena
5. Zadať sumu (napr. 50.00)
6. Voliteľne: zadať poznámku
7. Kliknúť "Pridať transakciu"

**Očakávaný výsledok:**
- ✅ Transakcia sa pridá
- ✅ Balance člena sa zníži (zobrazí sa červenou)
- ✅ Transakcia sa zobrazí v histórii
- ✅ Zobrazí sa success snackbar

**Edge cases:**
- ❌ Suma ≤ 0 → validácia
- ❌ Nevybraný člen → validácia
- ❌ Duplicitné kliknutie → tlačidlo je disabled

---

## Test 4: Pridanie Príspevku

**Kroky:**
1. Otvoriť existujúci pocket (ako admin)
2. Kliknúť FAB (+)
3. Vybrať typ "Príspevok"
4. Vybrať člena
5. Zadať sumu (napr. 30.00)
6. Kliknúť "Pridať transakciu"

**Očakávaný výsledok:**
- ✅ Transakcia sa pridá
- ✅ Balance člena sa zvýši (zobrazí sa zelenou)
- ✅ Transakcia sa zobrazí v histórii

---

## Test 5: PayMe Link Generovanie

**Kroky:**
1. Otvoriť pocket s členom, ktorý má negatívny balance
2. V karte "Členovia" nájsť člena s negatívnym balance
3. Kliknúť ikonu platby (💳)
4. Overiť otvorenie PayMe linku

**Očakávaný výsledok:**
- ✅ PayMe link sa otvorí v novom okne
- ✅ Link obsahuje správnu sumu
- ✅ Link obsahuje IBAN príjemcu
- ✅ Link obsahuje poznámku s názvom pocketu

**Edge cases:**
- ❌ Člen bez IBAN → "Člen nemá nastavený IBAN"
- ❌ Zlyhanie otvorenia → zobrazí sa dialog s možnosťou skopírovať link

---

## Test 6: Filtrovanie Transakcií

**Kroky:**
1. Otvoriť pocket s transakciami
2. Prejsť na kartu "História"
3. Kliknúť "Záväzky"
4. Kliknúť "Príspevky"
5. Kliknúť "Všetko"

**Očakávaný výsledok:**
- ✅ Filtre fungujú správne
- ✅ Zobrazujú sa len relevantné transakcie
- ✅ UI je responzívne

---

## Test 7: Empty States

**Kroky:**
1. Vytvoriť nový pocket
2. Overiť empty state pre členov
3. Overiť empty state pre transakcie
4. Overiť empty state pre zoznam pocketov

**Očakávaný výsledok:**
- ✅ Empty states sú zrozumiteľné
- ✅ Empty state pre členov má tlačidlo "Obnoviť"
- ✅ Empty state pre transakcie je čistý

---

## Test 8: Error Handling

**Kroky:**
1. Odpojiť internet
2. Skúsiť vytvoriť pocket
3. Skúsiť pridať transakciu
4. Skúsiť načítať zoznam pocketov

**Očakávaný výsledok:**
- ✅ Zobrazí sa "Skontroluj pripojenie k internetu"
- ✅ Error messages sú v slovenčine
- ✅ Retry tlačidlá fungujú

---

## Test 9: Real-time Aktualizácie

**Kroky:**
1. Otvoriť pocket v dvoch oknách/prehliadačoch
2. V jednom okne pridať transakciu
3. Overiť aktualizáciu v druhom okne

**Očakávaný výsledok:**
- ✅ Zmeny sa zobrazia v druhom okne automaticky
- ✅ Balance sa aktualizuje
- ✅ Nové transakcie sa zobrazia

---

## Test 10: Loading States

**Kroky:**
1. Vytvoriť pocket (sledovať loading)
2. Pridať transakciu (sledovať loading)
3. Pripojiť sa cez kód (sledovať loading)

**Očakávaný výsledok:**
- ✅ Loading indikátory sú viditeľné
- ✅ Tlačidlá sú disabled počas loading
- ✅ Duplicitné kliknutia nie sú možné

---

## Kritické Chyby (Must Fix)

Ak sa vyskytne niektorá z týchto chýb, aplikácia NEMÔŽE byť použité na demo:

- ❌ Crash pri vytváraní pocketu
- ❌ Crash pri pripojení cez kód
- ❌ Crash pri pridávaní transakcie
- ❌ PayMe link nefunguje
- ❌ Real-time aktualizácie nefungujú
- ❌ setState after dispose errors v konzole
- ❌ Memory leaks (stream subscriptions)

---

## Poznámky

- Všetky testy by mali prebehnúť bez crashov
- Error messages musia byť v slovenčine
- UI musí byť responzívne a konzistentné
- Loading states musia byť jasné

---

**Dátum testovania:** _______________
**Tester:** _______________
**Výsledok:** ✅ Pass / ❌ Fail
**Poznámky:** _______________

