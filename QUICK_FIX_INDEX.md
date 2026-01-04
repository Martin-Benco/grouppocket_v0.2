# Rýchle riešenie: Chyba "failed-precondition" (chýbajúci index)

## ✅ Riešenie BEZ Firebase CLI (najjednoduchšie)

### Krok 1: Otvorte Pockets tab v aplikácii
- Zobrazí sa error: "Chyba pri načítaní pocketov"
- Kliknite na "Detaily (debug)" pre rozbalenie

### Krok 2: Skopírujte Firebase Console link
- V "Detaily (debug)" sekcii nájdite riadok začínajúci sa `Link: https://console.firebase.google.com/...`
- Skopírujte celý link (celý riadok)

### Krok 3: Otvorte link v prehliadači
- Vložte link do prehliadača a stlačte Enter
- Firebase Console sa otvorí s predvyplneným indexom

### Krok 4: Vytvorte index
- Kliknite na tlačidlo **"Create Index"** (alebo podobné)
- Počkajte 2-5 minút, kým sa index vytvorí

### Krok 5: Refresh aplikácie
- Obnovte aplikáciu (F5 alebo reload)
- Otvorte Pockets tab znova
- Mala by sa načítať prázdna stránka alebo zoznam pocketov

---

## 📋 Čo sa deje?

**Problém:** Query `pockets` where `createdBy == userId` order by `createdAt desc` potrebuje Firestore index.

**Riešenie:** Index je už definovaný v `firestore.indexes.json`, ale nie je nasadený v Firebase. Link z error message automaticky vytvorí správny index.

**Po vytvorení:** Index sa vytvorí za 2-5 minút a query začne fungovať.

---

## 🔍 Kontrola

Po vytvorení indexu môžete skontrolovať v Firebase Console:
1. Otvorte: https://console.firebase.google.com/project/grouppocket-402df/firestore/indexes
2. Nájdite index pre collection `pockets` s poliami:
   - `createdBy` (ASCENDING)
   - `createdAt` (DESCENDING)
3. Status by mal byť "Enabled" (zelený)

---

**Poznámka:** Firebase CLI nie je potrebný. Všetko sa dá urobiť cez Firebase Console link.

