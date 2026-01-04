# PR4: School Onboarding MVP

## Prehľad

Implementácia School onboarding funkcionality, ktorá umožňuje správcom vytvárať školy a študentom sa pripojiť cez unikátny kód. Táto PR pridáva kompletné UI a data layer pre správu škôl.

## Zmenené súbory

### Upravené súbory

1. **lib/models/school.dart**
   - Pridaný `SchoolStatus` enum (active, archived)
   - Pridané polia: `status`, `domain`, `city`
   - Aktualizované `fromMap()`, `toMap()`, `copyWith()`

2. **lib/repositories/school_repository.dart**
   - Pridaná metóda `_generateSchoolCode()` - generuje 6-znakový unikátny kód
   - Upravená `createSchool()` - automaticky generuje kód s retry logikou pri kolízii
   - Pridaná metóda `findSchoolByCode()` - verejné vyhľadávanie školy podľa kódu

3. **lib/services/firebase_service.dart**
   - Pridaná metóda `connectUserToSchool()` - pripojí používateľa k škole
   - Pridaná metóda `disconnectUserFromSchool()` - odpojí používateľa od školy

4. **lib/screens/account_screen.dart**
   - Pridaná sekcia "Škola" v profile
   - Zobrazuje pripojenú školu alebo CTA tlačidlá
   - Pridaná metóda `_buildSchoolSection()`
   - Aktualizovaná `_getUserDataForDisplay()` - načítava schoolId

5. **lib/screens/pockets_home_screen.dart**
   - Pridaná soft gate kontrola - zobrazí dialóg ak používateľ nemá schoolId
   - Pridaná metóda `_checkSchoolConnection()`

6. **lib/screens/create_pocket_screen.dart**
   - Pridaná soft gate kontrola - zobrazí dialóg ak používateľ nemá schoolId
   - Automaticky používa schoolId z profile ak existuje

7. **firestore.rules**
   - Aktualizované pravidlá pre `users/{userId}` - zabezpečuje, že používateľ môže meniť len svoj vlastný schoolId

### Nové súbory

1. **lib/screens/register_school_screen.dart**
   - Formulár pre vytvorenie školy
   - Automatické generovanie unikátneho kódu
   - Success screen s kódom a možnosťou skopírovať

2. **lib/screens/connect_school_screen.dart**
   - Vyhľadávanie školy cez kód
   - Pripojenie k škole
   - Odpojenie od školy (s potvrdením)
   - Zobrazenie pripojenej školy

3. **PR4_TESTING.md**
   - 8 manuálnych testov pokrývajúcich všetky flows

## Funkcionalita

### A) RegisterSchoolScreen
- ✅ Formulár: názov školy (required), mesto (optional), doména (optional)
- ✅ Automatické generovanie unikátneho 6-znakového kódu
- ✅ Retry logika pri kolízii kódu (max 10 pokusov)
- ✅ Success screen s kódom
- ✅ Copy button pre kód
- ✅ Poznámka: "Zdieľaj tento kód žiakom"

### B) ConnectSchoolScreen
- ✅ Input: schoolCode
- ✅ Validácia: nájde školu podľa kódu
- ✅ Kontrola statusu: archivované školy blokované
- ✅ Pripojenie: nastaví schoolId a schoolCodeVerifiedAt v profile
- ✅ Odpojenie: možnosť odpojiť sa (s potvrdením)
- ✅ Zobrazenie pripojenej školy s dátumom

### C) AccountScreen - School Section
- ✅ Sekcia "Škola" v profile
- ✅ Ak nie je pripojený: CTA "Pripojiť školu" a "Vytvoriť školu"
- ✅ Ak je pripojený: názov školy, mesto, dátum pripojenia, tlačidlo "Spravovať"

### D) Soft Gate v Pockets
- ✅ PocketsHomeScreen: dialóg pri otvorení ak nie je schoolId
- ✅ CreatePocketScreen: dialóg pri vytváraní ak nie je schoolId
- ✅ Soft gate - NEBLOKUJE aplikáciu, len navrhuje pripojenie

## Edge Cases

- ✅ **Neplatný kód**: "Škola s týmto kódom nebola nájdená"
- ✅ **Archivovaná škola**: "Táto škola je archivovaná a nie je možné sa k nej pripojiť"
- ✅ **Už pripojený**: Potvrdzovací dialóg pri zmene školy
- ✅ **Kód kolízia**: Retry logika s max 10 pokusmi

## Access Control

- ✅ Používateľ môže meniť len svoj vlastný schoolId (security rules)
- ✅ schoolCode lookup vracia len verejné polia (name, code, status, city, domain)
- ✅ Len tvorca školy môže editovať školu (už implementované v PR2)

## Integrácia

- ✅ QuickSplit zostáva dostupný pre všetkých (žiadne obmedzenia)
- ✅ Pockets screens navrhujú pripojenie, ale neblokujú
- ✅ CreatePocketScreen automaticky používa schoolId z profile

## Testovanie

Kompletný checklist v `PR4_TESTING.md` s 8 testami:
1. Registrácia školy
2. Pripojenie k škole cez kód
3. Už pripojený používateľ
4. Odpojenie od školy
5. Soft Gate v Pockets
6. Soft Gate pri vytváraní Pocketu
7. Kód kolízie (retry)
8. Zobrazenie školy v profile

## Známé obmedzenia

1. **Email domain verification**: Nie je implementované (MVP)
2. **School admin panel**: Nie je implementované (len základné zobrazenie)
3. **Multiple schools per user**: Podporuje len jednu školu na používateľa
4. **School code format**: Fixný 6-znakový kód (možno rozšíriť v budúcnosti)

## Ďalšie kroky (mimo PR4)

- Email domain verification
- School admin panel
- Multiple schools per user
- School statistics
- Bulk invite generation

