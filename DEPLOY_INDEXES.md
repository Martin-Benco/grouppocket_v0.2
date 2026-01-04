# Nasadenie Firestore Indexov

## Problém
Chyba: `failed-precondition: The query requires an index`

## Riešenie
Indexy sú definované v `firestore.indexes.json`, ale nie sú nasadené v Firebase.

## Nasadenie indexov

### Možnosť 1: Firebase CLI
```bash
firebase deploy --only firestore:indexes
```

### Možnosť 2: Firebase Console
1. Otvoriť link z error message v aplikácii
2. Alebo ísť na: https://console.firebase.google.com/project/grouppocket-402df/firestore/indexes
3. Kliknúť na "Create Index" (ak sa zobrazí)

### Po nasadení
- Indexy sa vytvoria za ~2-5 minút
- Po vytvorení by query mal fungovať
- Refresh aplikácie

## Kontrola
Po nasadení skontrolovať v Firebase Console, že index existuje:
- Collection: `pockets`
- Fields: `createdBy` (ASC), `createdAt` (DESC)

