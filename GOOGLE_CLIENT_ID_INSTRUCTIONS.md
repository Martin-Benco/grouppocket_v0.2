# Ako získať Google Sign-In Client ID pre Firebase

## Metóda 1: Firebase Console (najjednoduchšie)

1. **Otvori Firebase Console**
   - Choď na: https://console.firebase.google.com/
   - Prihlás sa so svojím Google účtom

2. **Vyber projekt**
   - Klikni na projekt: **grouppocket-402df**

3. **Choď do Authentication**
   - V ľavom menu klikni na **Authentication**
   - Klikni na kartu **Sign-in method**

4. **Zapni Google Sign-In**
   - Nájdi **Google** v zozname poskytovateľov
   - Klikni na **Google**
   - Ak nie je zapnuté, klikni na **Enable** (zapnúť)
   - **Dôležité:** Vyplň:
     - **Project support email:** Tvoj email
     - **Project public-facing name:** GroupPocket (alebo čo chceš)
   - Klikni **Save** (uložiť)

5. **Získaj Web Client ID**
   - Po zapnutí Google Sign-In sa zobrazí sekcia **Web SDK configuration**
   - Skopíruj hodnotu z poľa **Web client ID**
   - Formát: `XXXXXXXXX-XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX.apps.googleusercontent.com`

---

## Metóda 2: Google Cloud Console (alternatíva)

1. **Otvori Google Cloud Console**
   - Choď na: https://console.cloud.google.com/
   - Uisti sa, že si v projekte **grouppocket-402df**

2. **Choď do APIs & Services**
   - V ľavom menu: **APIs & Services** → **Credentials**

3. **Nájdi OAuth 2.0 Client IDs**
   - V sekcii **OAuth 2.0 Client IDs** nájdi záznam pre **Web client**
   - Klikni naň a skopíruj **Client ID**

---

## Metóda 3: Firebase Project Settings

1. **Firebase Console** → **Project Settings** (⚙️ ikona)
2. Karta **General**
3. Zrolovať dole na **Your apps**
4. Nájdi webovú aplikáciu: `1:321578774200:web:a62b3a2ad2e0355e21ce4d`
5. Klikni na **Config** (alebo podobné)
6. Hľadaj **OAuth 2.0 Client IDs** alebo **Web Client ID**

---

## Čo robiť s Client ID

Keď máš Client ID, otvor súbor **web/index.html** a na riadku 33 nahraď:

```html
<meta name="google-signin-client_id" content="ZADAJ_TU_GOOGLE_CLIENT_ID">
```

skutočným Client ID, napríklad:

```html
<meta name="google-signin-client_id" content="321578774200-abc123xyz789.apps.googleusercontent.com">
```

**Poznámka:** Client ID zvykne začínať na `321578774200-` (toto je tvoj Project Number), potom nasleduje náhodný reťazec a končí na `.apps.googleusercontent.com`

---

## Problémy?

Ak sa Client ID nezobrazuje:
1. Uisti sa, že Google Sign-In je **zapnutý** v Authentication → Sign-in method
2. Skús pridať webovú aplikáciu v Project Settings → Your apps
3. Počkaj pár minút - niekedy to chvíľu trvá, než sa Client ID vygeneruje

---

## Bezpečnosť

⚠️ **Client ID nie je tajné!** Môžeš ho zdieľať, ale uisti sa, že:
- Je to správny Client ID pre tvoj Firebase projekt
- Nie je to Client Secret (toto je tajné a nikdy ho nedávať do kódu!)

