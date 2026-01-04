# PR4: School Onboarding - Testovací Checklist

Tento dokument obsahuje 8 manuálnych testov pre School onboarding funkcionalitu.

## Predpoklady

- Firebase projekt je nastavený a funguje
- Používateľ je prihlásený
- Firestore security rules sú nasadené

---

## Test 1: Registrácia školy

**Kroky:**
1. Otvoriť aplikáciu
2. Prejsť na tab "Účet"
3. V sekcii "Škola" kliknúť "Vytvoriť školu"
4. Vyplniť názov školy (napr. "Test School")
5. Voliteľne: zadať mesto a email doménu
6. Kliknúť "Vytvoriť školu"

**Očakávaný výsledok:**
- ✅ Škola sa vytvorí úspešne
- ✅ Zobrazí sa success screen s unikátnym 6-znakovým kódom
- ✅ Kód je vo formáte veľkých písmen a číslic (napr. "ABC123")
- ✅ Tlačidlo "Skopírovať kód" funguje
- ✅ Kód sa skopíruje do clipboardu

**Edge cases:**
- ❌ Prázdny názov školy → validácia zobrazí chybu
- ❌ Duplicitné kliknutie → tlačidlo je disabled počas vytvárania

---

## Test 2: Pripojenie k škole cez kód

**Kroky:**
1. Použiť iný účet alebo odhlásiť sa
2. Prejsť na "Účet" → "Škola" → "Pripojiť školu"
3. Zadať kód školy z Testu 1
4. Kliknúť "Nájsť školu"
5. Overiť zobrazenie školy
6. Kliknúť "Pripojiť sa"

**Očakávaný výsledok:**
- ✅ Škola sa nájde podľa kódu
- ✅ Zobrazí sa názov školy a mesto (ak bolo zadané)
- ✅ Úspešné pripojenie
- ✅ V "Účet" → "Škola" sa zobrazí pripojená škola
- ✅ Zobrazí sa dátum pripojenia

**Edge cases:**
- ❌ Neplatný kód → "Škola s týmto kódom nebola nájdená"
- ❌ Prázdny kód → validácia formulára
- ❌ Archivovaná škola → "Táto škola je archivovaná a nie je možné sa k nej pripojiť"

---

## Test 3: Už pripojený používateľ

**Kroky:**
1. Používateľ už má pripojenú školu (z Testu 2)
2. Skúsiť sa pripojiť k inej škole cez kód
3. Overiť zobrazenie potvrdzovacieho dialógu

**Očakávaný výsledok:**
- ✅ Zobrazí sa dialóg "Zmeniť školu?"
- ✅ Text: "Už si pripojený k inej škole. Chceš sa odpojiť a pripojiť k tejto škole?"
- ✅ Možnosť zrušiť alebo zmeniť
- ✅ Po zmene sa zobrazí nová škola v profile

---

## Test 4: Odpojenie od školy

**Kroky:**
1. Používateľ má pripojenú školu
2. Prejsť na "Účet" → "Škola" → "Spravovať"
3. Kliknúť "Odpojiť sa od školy"
4. Potvrdiť v dialógu

**Očakávaný výsledok:**
- ✅ Zobrazí sa potvrdzovací dialóg
- ✅ Po potvrdení sa používateľ odpojí
- ✅ V profile sa zobrazí "Nie si pripojený k žiadnej škole"
- ✅ Zobrazí sa success snackbar

---

## Test 5: Soft Gate v Pockets

**Kroky:**
1. Používateľ NEMÁ pripojenú školu
2. Prejsť na tab "Pockets"
3. Overiť zobrazenie dialógu

**Očakávaný výsledok:**
- ✅ Zobrazí sa dialóg "Pripoj sa ku škole"
- ✅ Text: "Na používanie Pockets pre školy sa pripoj ku škole pomocou kódu..."
- ✅ Možnosť "Neskôr" alebo "Pripojiť školu"
- ✅ Po kliknutí "Pripojiť školu" sa otvorí ConnectSchoolScreen
- ✅ Po kliknutí "Neskôr" sa dialóg zatvorí a Pockets sa zobrazia (soft gate, nie hard block)

---

## Test 6: Soft Gate pri vytváraní Pocketu

**Kroky:**
1. Používateľ NEMÁ pripojenú školu
2. Prejsť na "Pockets" → "Vytvoriť Pocket"
3. Vyplniť formulár (bez vytvorenia školy)
4. Kliknúť "Vytvoriť Pocket"

**Očakávaný výsledok:**
- ✅ Zobrazí sa dialóg "Pripoj sa ku škole"
- ✅ Možnosť zrušiť alebo pripojiť školu
- ✅ Po pripojení sa vráti na CreatePocketScreen
- ✅ Pocket sa vytvorí s použitím schoolId z profile

---

## Test 7: Kód kolízie (retry)

**Kroky:**
1. Vytvoriť školu (Test 1)
2. Okamžite vytvoriť ďalšiu školu
3. Overiť, že sa vygeneruje iný kód

**Očakávaný výsledok:**
- ✅ Každá škola má unikátny kód
- ✅ Ak by došlo ku kolízii, systém retry (max 10 pokusov)
- ✅ Kódy sú vždy rôzne

**Poznámka:** Tento test je ťažko testovateľný manuálne, ale kód obsahuje retry logiku.

---

## Test 8: Zobrazenie školy v profile

**Kroky:**
1. Používateľ má pripojenú školu
2. Prejsť na "Účet"
3. Overiť sekciu "Škola"

**Očakávaný výsledok:**
- ✅ Zobrazí sa názov školy
- ✅ Zobrazí sa mesto (ak bolo zadané)
- ✅ Zobrazí sa dátum pripojenia
- ✅ Tlačidlo "Spravovať" funguje
- ✅ Po kliknutí sa otvorí ConnectSchoolScreen

---

## Kritické Chyby (Must Fix)

Ak sa vyskytne niektorá z týchto chýb, aplikácia NEMÔŽE byť použité na demo:

- ❌ Crash pri vytváraní školy
- ❌ Crash pri pripojení cez kód
- ❌ Kód školy nie je unikátny
- ❌ Používateľ môže zmeniť schoolId iného používateľa
- ❌ Archivovaná škola umožňuje pripojenie
- ❌ setState after dispose errors

---

## Poznámky

- Všetky testy by mali prebehnúť bez crashov
- Error messages musia byť v slovenčine
- Soft gate NESMIE blokovať aplikáciu úplne
- QuickSplit musí zostať dostupný pre všetkých

---

**Dátum testovania:** _______________
**Tester:** _______________
**Výsledok:** ✅ Pass / ❌ Fail
**Poznámky:** _______________

