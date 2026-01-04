ima# Oprava chyby "Access blocked: project-321578774200's request is invalid"

Táto chyba sa zvyčajne vyskytuje, keď OAuth consent screen nie je správne nakonfigurovaný v Google Cloud Console.

## Riešenie:

### 1. OAuth Consent Screen

1. **Choď do Google Cloud Console**
   - Otvor: https://console.cloud.google.com/
   - Uisti sa, že si v projekte **grouppocket-402df** (alebo projekt s ID `321578774200`)

2. **OAuth consent screen**
   - V ľavom menu: **APIs & Services** → **OAuth consent screen**
   - Skontroluj, že je vyplnené:
     - **User Type**: External (alebo Internal ak máš Google Workspace)
     - **App name**: GroupPocket (alebo akýkoľvek názov)
     - **User support email**: Tvoj email
     - **Developer contact information**: Tvoj email
   - Klikni **SAVE AND CONTINUE**

3. **Scopes** (ak sa zobrazí)
   - Klikni **SAVE AND CONTINUE** (môžeš pridať scopes neskôr)

4. **Test users** (ak je OAuth consent screen v testovacom režime)
   - Ak je **Publishing status** = "Testing"
   - Pridaj svoj email do **Test users**
   - Alebo publikuj aplikáciu: klikni **PUBLISH APP**

5. **Summary**
   - Klikni **BACK TO DASHBOARD**

### 2. OAuth 2.0 Client ID - Authorized redirect URIs

1. **Choď do Credentials**
   - V ľavom menu: **APIs & Services** → **Credentials**

2. **Nájdi Web client (Auto created by Google Service)**
   - Klikni na OAuth 2.0 Client ID, ktorý má názov "Web client (Auto created by Google Service)"
   - Alebo ten, ktorý má Client ID: `321578774200-eicitt5ja3h9ie93rocf3lm09t92l772.apps.googleusercontent.com`

3. **Pridaj Authorized JavaScript origins**
   - V sekcii **Authorized JavaScript origins** pridaj:
     - `http://localhost`
     - `http://localhost:8080`
     - `http://localhost:3000`
     - `http://127.0.0.1:8080`
     - Ak máš produkčnú doménu, pridaj aj: `https://tvoja-domena.com`

4. **Pridaj Authorized redirect URIs**
   - V sekcii **Authorized redirect URIs** pridaj:
     - `http://localhost`
     - `http://localhost:8080`
     - `http://localhost:3000`
     - `http://127.0.0.1:8080`
     - `https://grouppocket-402df.firebaseapp.com`
     - `https://grouppocket-402df.web.app`
     - Ak máš produkčnú doménu, pridaj aj: `https://tvoja-domena.com`

5. **Ulož zmeny**
   - Klikni **SAVE**

### 3. Firebase Authentication - Authorized domains

1. **Choď do Firebase Console**
   - Otvor: https://console.firebase.google.com/
   - Vyber projekt **grouppocket-402df**

2. **Authentication → Settings**
   - V ľavom menu: **Authentication** → **Settings** (ikona ⚙️)
   - Karta **Authorized domains**

3. **Pridaj domény**
   - Skontroluj, že sú pridané:
     - `localhost`
     - `grouppocket-402df.firebaseapp.com`
     - `grouppocket-402df.web.app`
   - Ak chýbajú, klikni **ADD DOMAIN** a pridaj ich

### 4. Overenie

1. **Počkaj 5-10 minút** (zmeny môžu trvať chvíľu)

2. **Vymaž cache prehliadača**
   - Stlač `Ctrl+Shift+Delete` (Windows) alebo `Cmd+Shift+Delete` (Mac)
   - Vymaž cache a cookies

3. **Skús znova prihlásenie cez Google**

## Časté problémy:

### Problém: OAuth consent screen je v "Testing" režime
**Riešenie**: Buď pridaj svoj email do Test users, alebo publikuj aplikáciu (PUBLISH APP)

### Problém: Chýbajú Authorized redirect URIs
**Riešenie**: Pridaj všetky domény, kde beží aplikácia (localhost, Firebase hosting, atď.)

### Problém: Nesprávny Client ID
**Riešenie**: Skontroluj, že Client ID v `web/index.html` a `lib/services/auth_service.dart` je rovnaký ako v Google Cloud Console

### Problém: Zmeny sa neprejavili
**Riešenie**: 
- Počkaj 5-10 minút
- Vymaž cache prehliadača
- Skús v inkognito režime

## Kontrola konfigurácie:

Skontroluj, že v tvojom kóde je správny Client ID:

1. **web/index.html** (riadok 33):
   ```html
   <meta name="google-signin-client_id" content="321578774200-eicitt5ja3h9ie93rocf3lm09t92l772.apps.googleusercontent.com">
   ```

2. **lib/services/auth_service.dart** (riadok 55):
   ```dart
   clientId: '321578774200-eicitt5ja3h9ie93rocf3lm09t92l772.apps.googleusercontent.com',
   ```

Oba by mali mať rovnaký Client ID, ktorý nájdeš v Google Cloud Console → Credentials → OAuth 2.0 Client IDs.

