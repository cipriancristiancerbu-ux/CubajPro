# CubajPro - Cubaj Lemn

Aplicație Android și iOS (Flutter) pentru cubaj bușteni, cherestea și lemn de foc, cu liste salvate, greutate după umiditate, export PDF/CSV, reclame AdMob și abonament Pro prin Google Play și App Store.

## Ce face

- **Liste**: liste salvate cu filtre pe lună și secțiune, totaluri (m³, greutate, valoare), raport PDF.
- **Bușteni**: Huber (diametru la mijloc), Smalian (Pro), scădere coajă (Pro), lungimi rapide 2–8 m.
- **Cherestea**: tivită/netivită, L (m) × l (cm) × g (cm) × buc, preț pe poziție (Pro), grosimi rapide.
- **Lemn de foc**: steri × coeficient pe sortiment (cu interval), sau direct din dimensiunile stivei.
- **Umiditate și greutate** pe specie, modificabile pe fiecare poziție.
- Poziții modificabile (atingi rândul), ștergere cu „Anulează”.
- Trimitere pe WhatsApp a rezumatului listei (gratuit, cu „Trimis cu CubajPro” la final); PDF-ul se poate trimite și el pe WhatsApp din meniul de partajare.
- Finalizare listă cu nume și preț; cerere de notă în Google Play după a 3-a listă finalizată.
- Setări: limbă (RO/EN), monedă (RON/EUR/USD), restaurare abonament, opțiuni confidențialitate reclame.
- Gratuit: liste și rânduri nelimitate, banner; PDF după o reclamă cu recompensă (opțională).
- Pro: fără reclame, PDF direct și CSV, Smalian, coajă, preț pe poziție, totaluri pe specii.

## Monetizare (lansare)

Totul se reglează din `lib/config.dart`:

| Setare | Valoare la lansare | Ce face |
|---|---|---|
| `freeRows` | `0` | rânduri nelimitate în varianta gratuită |
| `interstitialOnFinish` | `false` | reclama pe tot ecranul la finalizare e OPRITĂ |
| `interDelayDays` / `interEveryN` | `7` / `3` | când o pornești: nu în primele 7 zile, la fiecare a 3-a listă, max. 1/zi |
| `interstitialFirewood` | `true` | reclamă pe tot ecranul la salvarea listelor de **lemn de foc** (gratuit) |
| `firewoodSkipFirst` | `1` | prima listă de lemn de foc se salvează fără reclamă |
| `reviewAfterLists` | `3` | cererea de notă apare după a 3-a listă finalizată |

Reclamele active la lansare: **banner** (jos) și **reclamă cu recompensă** când un utilizator gratuit apasă PDF („Vezi reclama” sau „Treci la Pro”).

## Structura

```
lib/
  main.dart          pornire, temă
  config.dart        ID-uri AdMob (Android + iOS), abonamente, limite, linkuri legale  ← DE COMPLETAT
  data.dart          specii, densități, umidități, coeficienți foc
  models.dart        poziții și liste, calcule de volum
  state.dart         stare, salvare locală, formate, texte export
  i18n.dart          texte RO/EN
  ads.dart           AdMob + consimțământ GDPR (UMP) + ATT pe iOS
  billing.dart       abonament: Google Play Billing (Android), StoreKit 2 (iOS)
  export.dart        PDF și CSV
  dialogs.dart       ferestre: listă nouă, finalizare, editare, detalii, setări
  screens/           Liste, Bușteni, Cherestea, Foc, Pro
android/             proiectul Android (semnare în app/build.gradle.kts, AdMob în AndroidManifest.xml)
ios/                 proiectul iOS (AdMob, ATT, SKAdNetwork în Runner/Info.plist; doar iPhone)
docs/                paginile publice: politică, termeni, app-ads.txt (GitHub Pages)
.github/workflows/   build Android automat + verificare iOS
codemagic.yaml       build iOS semnat → TestFlight
```

Versiuni testate: Flutter 3.50.1, Google Play Billing 9.1, Google Mobile Ads SDK 25.5, Android minim 7.0 (API 24), țintă API 36, iOS minim 15.

## Înainte de publicare – ce completezi

| Ce | Unde |
|---|---|
| ID-urile unităților AdMob (Android și iOS) | `lib/config.dart` → `_bannerAndroid`, `_interAndroid`, `_rewardedAndroid`, `_bannerIos`, `_interIos`, `_rewardedIos` |
| ID-ul aplicației AdMob Android (cu `~`) | `android/app/src/main/AndroidManifest.xml` → `APPLICATION_ID` |
| ID-ul aplicației AdMob iOS (cu `~`) | `ios/Runner/Info.plist` → `GADApplicationIdentifier` |
| Firma, CUI, adresa, e-mailul, data | `POLITICA_CONFIDENTIALITATE.md`, `TERMENI.md`, `docs/index.html`, apoi `python3 tool/md2html.py ...` (comenzile mai jos) |
| Linkurile publice ale politicii și termenilor | `lib/config.dart` → `privacyUrl`, `termsUrl` |
| ID-ul de editor AdMob | `docs/app-ads.txt` |

În modul debug aplicația folosește automat reclamele de test Google, orice ai pus în `config.dart`.

Regenerarea paginilor web după ce completezi datele:
```bash
python3 tool/md2html.py POLITICA_CONFIDENTIALITATE.md docs/privacy.html "Politica de confidențialitate"
python3 tool/md2html.py TERMENI.md docs/terms.html "Termeni de utilizare"
```
Publicare gratuită: GitHub → depozit → Settings → Pages → Branch `main`, folder `/docs`.
Adresele devin `https://UTILIZATOR.github.io/DEPOZIT/privacy.html` și `.../terms.html`.

## 1. Construire Android

### Varianta A – pe GitHub, fără instalări (recomandat)
1. Creează un depozit (repository) privat și încarcă tot conținutul acestui folder.
2. Fiecare încărcare pornește „Build Android”. După ~10 minute, la **Actions → build → Artifacts**:
   - `app-release.apk` – se instalează direct pe telefon (permite „surse necunoscute”);
   - `app-release.aab` – pentru Google Play (doar dacă ai configurat cheia, pasul 4).

### Varianta B – pe calculator
```bash
flutter pub get
flutter run                  # pe telefon conectat prin USB (depanare USB pornită)
flutter build apk --release  # APK de test
flutter build appbundle      # .aab pentru Google Play (cu cheia din pasul 4)
```

## 2. AdMob (reclame)

1. Cont pe admob.google.com; adaugi **două aplicații**: „CubajPro - Cubaj Lemn” Android și iOS.
2. Pentru fiecare: unități **Banner**, **Recompensă (Rewarded)** și **Interstițial**.
3. Completezi ID-urile (tabelul „Înainte de publicare”).
4. AdMob > Confidențialitate și mesaje: mesajul **GDPR** pentru ambele aplicații; pentru iOS și mesajul explicativ **IDFA** (apare înaintea dialogului Apple de urmărire).
5. După publicare, `app-ads.txt` pe site-ul trecut în magazine.

**Nu da click pe propriile reclame.** Pentru teste folosește build-uri debug sau adaugă telefonul ca dispozitiv de test în AdMob.

## 3. Abonamentul Pro

ID-urile sunt **aceleași pe ambele platforme**: `cubajpro_lunar` și `cubajpro_anual` (în `lib/config.dart`).

**Google Play Console**
1. Încarci întâi un build pe pista de test intern, altfel nu poți crea abonamente.
2. **Monetizare > Produse > Abonamente**: `cubajpro_lunar` (plan de bază lunar, ex. 14,99 lei) și `cubajpro_anual` (anual, ex. 99 lei), reînnoire automată.
3. Ofertă „7 zile gratuit” (opțional): la planul de bază > Adaugă ofertă > Achiziție nouă > Perioadă de probă 7 zile. Aplicația o detectează singură.
4. Teste: **Setări > Testarea licențelor** – adaugi Gmail-ul tău.

**App Store Connect**
1. Aplicații > CubajPro > **Abonamente** > grup „CubajPro Pro” cu `cubajpro_lunar` (1 lună) și `cubajpro_anual` (1 an), prețuri, nume afișat și captură pentru review.
2. Ofertă introductivă „7 zile gratuit” (opțional): dacă o creezi, pune `iosTrialOffered = true` în `lib/config.dart`.
3. **Acorduri, taxe și bancă**: semnezi „Paid Apps Agreement” (fără el abonamentele nu funcționează).
4. Teste: Utilizatori și acces > **Sandbox** > tester nou.

## 4. Semnarea Android (obligatorie pentru Google Play)

O singură dată, pe orice calculator cu Java:
```bash
keytool -genkey -v -keystore cubajpro-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
**Păstrează fișierul .jks și parolele în siguranță** (fără ele nu mai poți publica actualizări). În Play Console activează „Play App Signing”.

- **Pe GitHub:** Settings > Secrets and variables > Actions > New secret:
  - `UPLOAD_KEYSTORE_BASE64` – conținutul fișierului codat: `base64 -w0 cubajpro-upload.jks` (Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("cubajpro-upload.jks"))`)
  - `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS` (`upload`), `UPLOAD_KEY_PASSWORD`
- **Pe calculator:** fișierul `android/key.properties` (nu se urcă pe GitHub):
  ```
  storePassword=PAROLA
  keyPassword=PAROLA
  keyAlias=upload
  storeFile=/cale/catre/cubajpro-upload.jks
  ```

Numărul de versiune crește automat la fiecare build GitHub (Play Console refuză două încărcări cu același număr).

## 5. iOS cu Codemagic (fără Mac)

Ai nevoie de **Apple Developer Program** (99 $/an).
1. App Store Connect > Aplicații > **+** > iOS, nume „CubajPro - Cubaj Lemn”, limba română, bundle ID **ro.cubajpro.cubajpro** (îl creezi în developer.apple.com > Identifiers, cu „In-App Purchase” bifat), SKU `cubajpro`.
2. App Store Connect > Utilizatori și acces > **Integrări > Chei API** > cheie nouă cu rol „App Manager”. Descarci fișierul `.p8` (o singură dată!) și notezi Issuer ID și Key ID.
3. **codemagic.io** (cont gratuit, 500 minute macOS/lună) > conectezi depozitul GitHub.
4. Codemagic > Team settings > Integrations > **App Store Connect** > adaugi cheia cu numele exact `CubajPro App Store Connect`.
5. În `codemagic.yaml` pui la `APP_STORE_APPLE_ID` numărul aplicației (App Store Connect > Informații despre aplicație > Apple ID).
6. Pornești workflow-ul **iOS → TestFlight**. Codemagic creează certificatele, construiește și trimite build-ul în TestFlight.
7. Instalezi **TestFlight** pe iPhone și testezi; apoi trimiți versiunea la review din App Store Connect.

Verificare rapidă fără cont Apple: GitHub > Actions > **Verificare iOS** > Run workflow (compilează iOS fără semnare).

## 6. Publicare

**Google Play**
1. Cont Google Play Console (25 $). Cont de firmă: fără testul închis de 14 zile; cont personal nou: test închis cu 12 testeri, 14 zile.
2. Creezi aplicația „CubajPro - Cubaj Lemn”, limba implicită română.
3. Texte din `MAGAZIN.md`, capturi (minim 2), iconița 512×512, imagine 1024×500.
4. Conținutul aplicației: politica de confidențialitate (URL), reclame: DA, clasificare conținut, public țintă 18+, Siguranța datelor (mai jos).
5. Încarci `.aab` pe pista **Producție**.

**App Store**
1. Texte și formularul App Privacy din `MAGAZIN.md`, capturi iPhone 6,9" (1320×2868).
2. Clasificare vârstă 4+, categorie Business, URL politică și URL suport (`docs/index.html`).
3. Atașezi abonamentele la prima versiune și trimiți la review.

### Siguranța datelor (Google Play)
- Datele introduse de utilizator (liste, măsurători) rămân **doar pe telefon**; aplicația nu are server.
- **AdMob** colectează: identificator de publicitate, date despre dispozitiv, interacțiuni cu reclamele, locație aproximativă (IP) – scop: publicitate, statistici, prevenirea fraudei.
- **Google Play Billing** procesează plata (aplicația nu vede datele cardului).
- Date criptate în tranzit: DA. Ștergere: datele locale se șterg odată cu aplicația.

## Calcule folosite

- Buștean Huber: V = π/4 · d² · L (d la mijloc, rotunjit în jos la cm); Smalian: V = L · (A₁ + A₂)/2.
- Cherestea: V = L · l · g · buc (l și g în cm).
- Lemn de foc: m³ masă = steri × coeficient. Implicit: foioase rotund <24 cm 0,62 (0,55–0,68); rășinoase rotund <24 cm 0,70 (0,66–0,75); despicat paletat 0,62 (0,55–0,68); despicat vrac 0,55; resturi/laturoaie 0,53 (0,48–0,58).
- Greutate: densitate bazală × (1 + umiditate); sub 30% umiditate se ține cont de contragere. Valori orientative.
