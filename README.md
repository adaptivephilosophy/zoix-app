# Zoix (app iOS) / Zoix iOS App

**Français :** Application iOS gratuite de l'Adaptive Philosophy Foundation (Olympia, WA). L'accueil affiche [zoix.ai](https://zoix.ai). L'onglet Nouvelles est une liste native des articles du fil public utilisé par le site. Un mot français du jour est affiché dans l'application. Le bouton Faire un don ouvre la page de don dans Safari, en dehors de l'application.

**English:** A free iOS app from the Adaptive Philosophy Foundation (Olympia, WA). Home shows [zoix.ai](https://zoix.ai). Updates is a native list of articles from the public feed the site uses. A French word of the day is shown in the app. Donate opens the giving page in Safari, outside the app.

## Ce que fait l'application / What the app does

**Français :**

- **Accueil.** [zoix.ai](https://zoix.ai) dans une vue web. Retour, avance, et un bouton Accueil ramènent à zoix.ai. Un balayage depuis le bord gauche revient aussi en arrière. Retoucher l'onglet Accueil déjà choisi rouvre zoix.ai. Une ligne « Mot du jour » est sous la page. Les liens de don, de paiement, PayPal, Stripe et Cash App s'ouvrent dans Safari, pas dans la vue web.
- **Nouvelles.** Liste native du fil `https://ap-notion-articles.vercel.app/api/articles` (le même fil que la page d'accueil, environ 532 pages : titre, étiquettes, dates, lien). Recherche par titre ou étiquette, filtre par étiquette, tri par dernière mise à jour. Une page s'ouvre dans un navigateur intégré. La dernière liste réussie reste sur l'appareil si le réseau manque.
- **Mot du jour.** Mot français et sens anglais. Le fil public de Transparent Language est essayé en premier. Sinon, une liste enregistrée dans l'application est utilisée. Le mot de cette liste change à minuit, heure du Pacifique.
- **Faire un don.** Ouvre `https://www.paypal.com/ncp/payment/7LP669JW6TBYW` dans Safari. L'application ne touche pas aux cartes ni aux paiements.
- **Rappels.** Notifications locales, seulement sur l'appareil. Un rappel quotidien, à 18 h sauf changement, indique le mot français du jour et les nouveaux textes dans Nouvelles. L'application n'a pas d'éditeur d'écriture. Une alerte de série compte les jours d'ouverture consécutifs et ne part pas un jour déjà ouvert. Des encouragements courts, au plus un par jour, sont désactivés par défaut. Si les notifications sont autorisées, la fondation peut aussi envoyer un message de temps en temps. L'engrenage de l'accueil ouvre les réglages.
- **Parrainage.** Dans Réglages, un membre connecté voit son code et peut le partager : `https://zoix.ai/r/CODE`. Le code est créé une fois, côté serveur, au premier appel. Un lien ouvert avant la connexion est gardé sur l'appareil, puis enregistré après la connexion. Il n'y a pas d'abonnement : les décomptes sont gardés, et la feuille de codes d'offre d'Apple n'est pas ouverte.

**English:**

- **Home.** [zoix.ai](https://zoix.ai) in a web view. Back, forward, and a Home button return to zoix.ai. A swipe from the left edge also goes back. Tapping the Home tab when it is already selected opens zoix.ai again. A one-line word of the day sits under the page. Donate, payment, PayPal, Stripe, and Cash App links open in Safari, not in the web view.
- **Updates.** Native list from `https://ap-notion-articles.vercel.app/api/articles` (the same feed as the homepage, about 532 pages: title, tags, dates, link). Search by title or tag, filter by tag, sort by last updated. A page opens in an in-app browser. The last successful list stays on the device when the network fails.
- **Word of the day.** A French word and an English meaning. The public Transparent Language feed is tried first. Otherwise a list saved in the app is used. That saved word changes at midnight Pacific Time.
- **Donate.** Opens `https://www.paypal.com/ncp/payment/7LP669JW6TBYW` in Safari. The app does not handle cards or payments.
- **Reminders.** Local notifications, on the device only. A daily reminder, at 6:00 PM unless the time is changed, points to today's French word and the new writing in Updates. The app has no writing editor. A streak alert counts consecutive days the app is opened and is not sent on a day it was already opened. Short encouragement, at most one a day, is off unless it is turned on. If notifications are allowed, the foundation can also send an occasional message. The gear on Home opens Settings.
- **Referral.** In Settings, a signed-in member sees their code and can share `https://zoix.ai/r/CODE`. The code is created once, on the server, the first time it is asked for. A link opened before sign-in stays on the device, then is recorded after sign-in. There is no subscription: the counts are kept, and Apple's offer-code sheet is not opened.

## Identité / Identity

**Français :**

| | |
| --- | --- |
| Nom affiché | Zoix.ai |
| Identifiant | `ai.zoix.app` |
| Version | 1.0.0 (le numéro de build TestFlight vient du workflow) |
| Appareils | iPhone et iPad |
| Système | iOS 18.0 ou plus récent |
| Compilation | Xcode 26.6 (celui des runners `macos-26`) |
| Icône | Arbre central du logo Adaptive Philosophy (`https://zoix.ai/25341.png`), sur le champ marine `#06182C`, sans texte. Générée par `scripts/generate-app-icon.py`. |

L'identifiant `ai.zoix.app` reprend le domaine public zoix.ai. S'il faut en changer un, il faut changer le même identifiant dans le projet Xcode, dans App Store Connect, et dans ce fichier.

**English:**

| | |
| --- | --- |
| Display name | Zoix.ai |
| Bundle ID | `ai.zoix.app` |
| Version | 1.0.0 (the TestFlight build number comes from the workflow) |
| Devices | iPhone and iPad |
| System | iOS 18.0 or later |
| Build | Xcode 26.6 (the Xcode on the `macos-26` runners) |
| Icon | Central tree from the Adaptive Philosophy logo (`https://zoix.ai/25341.png`), on the navy `#06182C` field, with no text. Generated by `scripts/generate-app-icon.py`. |

The bundle ID `ai.zoix.app` follows the public zoix.ai domain. If it has to change, change the same ID in the Xcode project, in App Store Connect, and in this file.

## Construction / Build

**Français :** Pas besoin d'un Mac. Le dépôt est public : les runners macOS de GitHub Actions sont gratuits.

Chaque pull request et chaque envoi sur `main` lancent [`.github/workflows/ci.yml`](.github/workflows/ci.yml). Ce workflow compile l'application et lance les tests sur un simulateur iPhone 17, sans signature.

La configuration Debug ne signe pas. La configuration Release utilise la signature automatique. C'est celle que le workflow TestFlight archive.

**English:** A Mac is not required. The repository is public, so GitHub Actions macOS runners are free.

Every pull request and every push to `main` runs [`.github/workflows/ci.yml`](.github/workflows/ci.yml). That workflow builds the app and runs the tests on an iPhone 17 simulator, with no signing.

The Debug configuration does not sign. The Release configuration uses automatic signing. The TestFlight workflow archives that configuration.

## TestFlight

**Français :** Le workflow [`.github/workflows/testflight.yml`](.github/workflows/testflight.yml) ne part pas tout seul sur une pull request. Il se lance à la main (Actions → TestFlight → Run workflow), ou quand une étiquette `v*` est poussée (par exemple `v1.0.0`).

Il archive avec `xcodebuild -allowProvisioningUpdates` et la clé d'API App Store Connect. Aucun certificat n'est stocké dans le dépôt. La clé est écrite dans le dossier temporaire du runner, puis effacée. Le journal ne doit pas afficher le contenu de la clé.

Secrets déjà prévus : `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (le texte complet du fichier `.p8`, avec les lignes BEGIN et END).

`APPLE_TEAM_ID` : les 10 caractères de l'équipe Apple, en variable ou en secret du dépôt. Les deux conviennent. Le workflow ne devine pas cette valeur et ne l'écrit pas dans le journal.

Le numéro de build est `numéro d'exécution × 100 + tentative`. Une nouvelle exécution obtient un numéro plus grand. Relancer la même exécution ne réutilise pas un numéro déjà accepté par Apple.

Pour vérifier la signature sans envoyer le fichier, lancer le workflow à la main et décocher **upload**.

**English:** [`.github/workflows/testflight.yml`](.github/workflows/testflight.yml) does not run on a pull request. Run it by hand (Actions → TestFlight → Run workflow), or push a `v*` tag (for example `v1.0.0`).

It archives with `xcodebuild -allowProvisioningUpdates` and the App Store Connect API key. No certificate is stored in the repository. The key is written into the runner's temp directory and then deleted. The log must not show the key text.

Secrets that are already expected: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (the full `.p8` text, including the BEGIN and END lines).

`APPLE_TEAM_ID`: the 10-character Apple Team ID, as a repository variable or a repository secret. Either one works. The workflow does not guess it and does not print it in the log.

The build number is `run number × 100 + attempt`. A new run gets a higher number. Re-running the same run does not reuse a number Apple already accepted.

To check signing without uploading, run the workflow by hand and turn **upload** off.

## App Store

**Français :** Le workflow [`.github/workflows/appstore.yml`](.github/workflows/appstore.yml) se lance à la main. Il ne part pas sur une pull request. Par défaut, il n'envoie pas l'app en revue.

Il prend les captures sur le simulateur : iPhone grand écran (6,9 pouces), iPhone avec Dynamic Island de taille moyenne, et iPad 13 pouces. Les captures utilisent des pages enregistrées dans l'app, pas le réseau. L'app reste universelle. Les fichiers vont dans `screenshots/en-US` et dans les artefacts du workflow. fastlane envoie ensuite les textes, les captures et la classification d'âge, puis joint le dernier build TestFlight déjà traité à la version 1.0.0.

Le nom essayé est **Zoix.ai**. S'il est pris, le workflow enregistre **Zoix.ai - Adaptive Philosophy**. Les textes sont dans `fastlane/metadata`. La catégorie principale est Éducation. La catégorie secondaire est Actualités. L'accès web n'est pas limité à un seul site, donc la classification calculée n'est pas 4+. Le détail est dans [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).

Les pages publiques sont [`docs/privacy.html`](docs/privacy.html) et [`docs/support.html`](docs/support.html). GitHub Pages les sert après activation du site : `https://adaptivephilosophy.github.io/zoix-app/privacy.html` et `https://adaptivephilosophy.github.io/zoix-app/support.html`.

**English:** [`.github/workflows/appstore.yml`](.github/workflows/appstore.yml) is run by hand. It does not run on a pull request. By default it does not submit the app for review.

It captures the simulator: the 6.9-inch iPhone, the medium Dynamic Island iPhone, and the 13-inch iPad. The captures use pages saved in the app, not the network. The app stays universal. The files go to `screenshots/en-US` and to the workflow artifacts. fastlane then uploads the text, the screenshots, and the age rating, and attaches the latest processed TestFlight build to version 1.0.0.

The name tried first is **Zoix.ai**. If that name is taken, the workflow saves **Zoix.ai - Adaptive Philosophy**. The text is in `fastlane/metadata`. The primary category is Education. The secondary category is News. Web access is not limited to one site, so the calculated rating is not 4+. The detail is in [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).

The public pages are [`docs/privacy.html`](docs/privacy.html) and [`docs/support.html`](docs/support.html). GitHub Pages serves them after the site is turned on: `https://adaptivephilosophy.github.io/zoix-app/privacy.html` and `https://adaptivephilosophy.github.io/zoix-app/support.html`.

## Étapes qui restent au propriétaire / Steps only the owner can do

**Français :** Le premier envoi TestFlight échoue tant que ces étapes ne sont pas faites. Le workflow ne les invente pas.

1. Le compte Apple Developer de l'équipe qui publie Zoix est actif. Le Account Holder a accepté le contrat Apple Developer en cours.
2. Dans le dépôt GitHub : Settings → Secrets and variables → Actions. Créer `APPLE_TEAM_ID` avec les 10 caractères indiqués sur [developer.apple.com/account](https://developer.apple.com/account) (Membership details). Une variable ou un secret convient. Le secret déjà ajouté suffit.
3. Vérifier que `ASC_KEY_ID`, `ASC_ISSUER_ID` et `ASC_KEY_P8` sont présents et non expirés. La clé a le rôle **Admin** (accès aux certificats et aux profils). Un rôle App Manager peut envoyer un build, mais ne peut en général pas créer le certificat de distribution. La signature dans le nuage a besoin de ce droit. `ASC_KEY_P8` est le texte PEM du fichier `.p8`, pas une version encodée sans les lignes BEGIN / END.
4. Enregistrer l'App ID explicite `ai.zoix.app`. Activer la capacité **Push Notifications**. Les messages à distance en ont besoin. Les rappels locaux, eux, n'en ont pas besoin. Pas d'achats intégrés. Activer aussi **Associated Domains** avec `applinks:zoix.ai`, pour les liens `https://zoix.ai/r/CODE`. Le site doit servir `apple-app-site-association`. Les codes d'offre App Store attendent un abonnement : ils ne sont pas actifs dans cette version. Après avoir activé Push et Associated Domains, régénérer les profils de signature utilisés par CI et par TestFlight. Cette pull request ne modifie ni les workflows ni les secrets. La première archive peut créer l'identifiant si la clé y est autorisée. Sinon, le créer dans Certificates, Identifiers & Profiles.
5. Dans App Store Connect, la fiche `ai.zoix.app` doit exister (SKU **zoix-ios**, langue principale anglais). Le workflow App Store enregistre le nom public **Zoix.ai**, ou **Zoix.ai - Adaptive Philosophy** si le premier est pris. La création de la fiche, si elle manque, reste manuelle.
6. Accepter le contrat Free Apps (Agreements, Tax, and Banking). Le contrat Paid Apps n'est pas nécessaire : l'app est gratuite et n'a pas d'achat intégré. Ne pas décrire la fondation comme une organisation 501(c)(3) ni comme exonérée d'impôt dans la fiche, les captures ou les notes de revue. La reconnaissance IRS est en attente.
7. Confidentialité de l'app : ne pas répondre **Data Not Collected**. Déclarer l'adresse électronique (connexion Google facultative, liée à l'utilisateur, fonctionnalité de l'app, pas de suivi) et l'identifiant de l'appareil (jeton de notification, même usage). URL de politique : `https://adaptivephilosophy.github.io/zoix-app/privacy.html` ([`docs/privacy.html`](docs/privacy.html)), une fois GitHub Pages activé sur `main` / `docs`. Chiffrement : l'app n'utilise que HTTPS standard et déclare `ITSAppUsesNonExemptEncryption` à faux. Si App Store Connect pose encore la question, répondre que l'app n'utilise pas de chiffrement non exempté. La classification d'âge n'est pas 4+ : voir [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).
8. L'essayeur interne doit être un utilisateur App Store Connect. Installer TestFlight sur l'appareil et accepter l'invitation après le traitement du build. Les essayeurs internes n'ont pas besoin de la revue Beta. Les essayeurs externes, si.
9. Quand les points 1 à 7 sont faits, lancer Actions → TestFlight sur la branche `main`. On peut d'abord décocher upload pour vérifier la signature, puis relancer avec l'envoi. Ne pas relancer la même exécution en espérant un nouveau numéro : lancer une nouvelle exécution.
10. L'icône d'accueil est l'arbre central du logo, sans texte, dans `Zoix/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (1024×1024, sans transparence). `scripts/generate-app-icon.py` la reconstruit à partir de `scripts/brand/adaptive-philosophy-logo.png`.

Contact public, si la fiche en a besoin : DanBoice@adaptivephilosophy.foundation. Ne pas y mettre d'adresse personnelle ni d'information de santé.

**English:** The first TestFlight upload fails until these steps are done. The workflow does not invent them.

1. The Apple Developer account for the team that will ship Zoix is active. The Account Holder has accepted the current Apple Developer Program License Agreement.
2. In the GitHub repository: Settings → Secrets and variables → Actions. Create `APPLE_TEAM_ID` with the 10 characters shown at [developer.apple.com/account](https://developer.apple.com/account) (Membership details). A variable or a secret works. The secret that is already there is enough.
3. Confirm `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8` are present and not expired. The key needs the **Admin** role (access to certificates and profiles). An App Manager key can upload a build, but usually cannot create the distribution certificate. Cloud signing needs that access. `ASC_KEY_P8` is the PEM text of the `.p8` file, not a copy that dropped the BEGIN / END lines.
4. Register the explicit App ID `ai.zoix.app` and turn on the **Push Notifications** capability. Remote messages need it. Local reminders do not. No in-app purchase. Also turn on **Associated Domains** with `applinks:zoix.ai`, for links `https://zoix.ai/r/CODE`. The website must serve `apple-app-site-association`. App Store offer codes wait until a subscription exists; they are not active in this version. After Push and Associated Domains are enabled, regenerate the signing profiles used by CI and by TestFlight. This pull request does not change the workflows or the secrets. The first archive may create the ID if the key is allowed to. Otherwise create it in Certificates, Identifiers & Profiles.
5. In App Store Connect, the `ai.zoix.app` record must exist (SKU **zoix-ios**, primary language English). The App Store workflow saves the public name **Zoix.ai**, or **Zoix.ai - Adaptive Philosophy** if the first name is taken. Creating the record, if it is missing, stays a manual step.
6. Accept the Free Apps agreement (Agreements, Tax, and Banking). The Paid Apps agreement is not required: the app is free and has no in-app purchase. Do not describe the foundation as a 501(c)(3) or as tax-exempt in the listing, screenshots, or review notes. IRS recognition is pending.
7. App Privacy: do not answer **Data Not Collected**. Declare Email Address (optional Google sign-in, linked to the user, app functionality, not used for tracking) and Device ID (the push token, same use). Privacy policy URL: `https://adaptivephilosophy.github.io/zoix-app/privacy.html` ([`docs/privacy.html`](docs/privacy.html)), once GitHub Pages is turned on for `main` / `docs`. Encryption: the app uses only standard HTTPS and sets `ITSAppUsesNonExemptEncryption` to false. If App Store Connect still asks, answer that the app does not use non-exempt encryption. The age rating is not 4+: see [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).
8. The internal tester must be an App Store Connect user. Install TestFlight on the device and accept the invite after the build finishes processing. Internal testers do not need Beta App Review. External testers do.
9. When steps 1 through 7 are done, run Actions → TestFlight on the `main` branch. Turn upload off first if you want to confirm signing, then run again with upload on. Do not re-run the same run and expect a new build number: start a new run.
10. The home-screen icon is the logo's central tree, with no text, in `Zoix/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (1024×1024, no transparency). `scripts/generate-app-icon.py` rebuilds it from `scripts/brand/adaptive-philosophy-logo.png`.

Public contact, if the listing needs one: DanBoice@adaptivephilosophy.foundation. Do not publish a home address or health information.

## Vie privée / Privacy

**Français :** [`docs/privacy.md`](docs/privacy.md) et la page publique [`docs/privacy.html`](docs/privacy.html). Les rappels et le compteur de série restent sur l'appareil. Si les notifications sont autorisées, un jeton est confié à Firebase pour les messages de la fondation. La connexion Google est facultative. Les dons passent par PayPal ou Stripe, dans Safari. Il n'y a pas d'outil de mesure d'audience.

**English:** [`docs/privacy.md`](docs/privacy.md) and the public page [`docs/privacy.html`](docs/privacy.html). Reminders and the streak count stay on the device. If notifications are allowed, a push token is held by Firebase so the foundation can send a message. Google sign-in is optional. Gifts go through PayPal or Stripe, in Safari. There is no analytics kit.

## Mot du jour / Word of the day

**Français :** Le fil public est `https://wotd.transparent.com/rss/fr-widget.xml`. Il n'y a pas de clé. Si la fondation publie plus tard son propre fil public (mot français et sens anglais), il faudra remplacer cette adresse dans `Zoix/Words/WordOfTheDayParser.swift`. Ne pas inventer une API privée. La liste de secours est dans `Zoix/Words/BundledFrenchWords.swift`.

**English:** The public feed is `https://wotd.transparent.com/rss/fr-widget.xml`. There is no key. If the foundation later publishes its own public feed (a French word and an English meaning), replace that address in `Zoix/Words/WordOfTheDayParser.swift`. Do not invent a private API. The fallback list is in `Zoix/Words/BundledFrenchWords.swift`.

## Rappels locaux / Local reminders

**Français :** Ces rappels sont prêts pour la prochaine mise à jour. Le numéro de version affiché reste 1.0.0 tant que cette mise à jour n'est pas publiée.

- Le rappel quotidien s'appelle « daily writing reminder ». Le texte demande de lire le mot du jour et ce qui est nouveau dans Nouvelles. L'application ne contient pas d'éditeur d'écriture.
- L'heure de départ est 18 h, heure de l'appareil. Le sélecteur dans Réglages change cette heure. L'alerte de série et les encouragements utilisent la même heure.
- La série est le nombre de jours consécutifs où l'application a été ouverte. Elle est gardée dans l'appareil. Chaque ouverture déplace l'alerte au jour suivant, donc elle ne part pas un jour déjà ouvert. Le nombre est affiché dans Réglages.
- Les encouragements sont quelques phrases courtes. Ils sont désactivés par défaut. Il y en a au plus un par jour. L'application en prépare quelques-uns d'avance, sur l'appareil.
- Au premier lancement, un écran explique ces rappels avant la demande d'autorisation iOS. « Pas maintenant » ne demande pas l'autorisation. Si iOS refuse, Réglages propose d'ouvrir les réglages du système.
- Couper un interrupteur retire les notifications en attente de ce type. Couper l'interrupteur général les retire toutes.
- Les rappels locaux ne partent pas d'un serveur. Un message de la fondation, lui, passe par Firebase. Le détail est dans la section suivante.
- Pas d'outil de mesure d'audience. `FIREBASE_ANALYTICS_COLLECTION_ENABLED` et `IS_ANALYTICS_ENABLED` sont faux. Le produit Firebase Analytics n'est pas lié.

Les tests sont dans `ZoixTests/NotificationTests.swift` et `ZoixTests/RemotePushTests.swift`. Le workflow CI les lance avec les autres tests.

**English:** These reminders are ready for the next update. The displayed version stays 1.0.0 until that update is released.

- The daily reminder is titled "Daily writing reminder". The text asks the reader to open today's French word and what's new in Updates. The app does not include a writing editor.
- The starting time is 6:00 PM, device local time. The picker in Settings changes it. The streak alert and encouragement use that same time.
- The streak is how many days in a row the app has been opened. It is stored on the device. Each open moves the alert to the next day, so it does not fire on a day the app was already opened. Settings shows the count.
- Encouragement is a short rotating set of gentle lines. It is off by default. At most one is scheduled per day. The app keeps the next few days on the device so the line can change.
- On first launch, a screen explains the reminders before iOS asks for permission. Not now does not ask. If iOS has denied permission, Settings links to the system Settings app.
- Turning a toggle off removes that type's pending notifications. Turning the master toggle off removes all of them.
- Local reminders are not sent from a server. A message from the foundation is. The next section describes that.
- No analytics kit. `FIREBASE_ANALYTICS_COLLECTION_ENABLED` and `IS_ANALYTICS_ENABLED` are false. The Firebase Analytics product is not linked.

The tests are in `ZoixTests/NotificationTests.swift` and `ZoixTests/RemotePushTests.swift`. The CI workflow runs them with the other tests.

## Messages à distance / Remote messages

**Français :** L'application se compile et se lance sans fichier Firebase. `FirebaseApp.configure()` n'est appelé que si `GoogleService-Info.plist` est dans le bundle.

Daniel place le vrai fichier ainsi :

1. Projet Firebase : `apsoftwaredev-291304`.
2. Ajouter une application iOS dont l'identifiant est `ai.zoix.app`, s'il n'y est pas déjà.
3. Télécharger `GoogleService-Info.plist` depuis la console Firebase. Ne pas l'ajouter à git. Il est dans `.gitignore`.
4. Le poser ici : `Zoix/GoogleService-Info.plist` (le même dossier que `ZoixApp.swift`). Xcode l'ajoute au bundle parce que le dossier est synchronisé.
5. Copier la valeur `REVERSED_CLIENT_ID` de ce fichier dans `Config/Info.plist`, à la place de `replace-with-reversed-client-id`. C'est le schéma d'URL de la connexion Google. Un modèle sans clés est dans [`docs/firebase/GoogleService-Info.example.plist`](docs/firebase/GoogleService-Info.example.plist). Ne pas renommer ce modèle pour l'utiliser à la place du fichier réel.
6. Dans Firebase Authentication, activer le fournisseur Google et l'identifiant client iOS.
7. Dans le compte Apple Developer, activer Push Notifications sur l'App ID `ai.zoix.app`, puis régénérer les profils de signature de CI et de TestFlight. Le fichier Debug `Config/Zoix.entitlements` dit `development`. Le fichier Release `Config/ZoixRelease.entitlements` dit `production`. Les workflows et les secrets ne changent pas dans cette pull request.

Après l'autorisation des notifications, l'application appelle `registerForRemoteNotifications`, transmet le jeton APNs à Firebase Messaging, et garde le jeton FCM. Chaque appareil, connecté ou non, s'abonne au sujet `zoix-all`. La connexion Google est dans Réglages. Une fois connecté, l'application appelle la fonction `registerDeviceToken` (région `us-central1`) avec `{token, platform: "ios", appVersion}`. La déconnexion appelle `unregisterDeviceToken` avec `{token}`, pendant que la session Firebase est encore ouverte. Le contrat côté serveur est dans le dépôt `apsoftwaredev/adaptive-philosophy` : les jetons sont à `deviceTokens/{email}/devices/{token}`.

Un message dont les données contiennent `link` (URL https) s'ouvre dans le navigateur intégré. Un lien de don ou de paiement s'ouvre dans Safari, en dehors de l'application. `tab` (`home`, `updates` ou `word`) change d'onglet.

Si la connexion Google est livrée, la règle 4.8 de l'App Store demande en général aussi Sign in with Apple. Ce n'est pas dans ce changement. C'est une suite.

**English:** The app builds and runs with no Firebase file. `FirebaseApp.configure()` runs only when `GoogleService-Info.plist` is in the bundle.

Daniel puts the real file here:

1. Firebase project: `apsoftwaredev-291304`.
2. Add an iOS app whose bundle ID is `ai.zoix.app`, if it is not there yet.
3. Download `GoogleService-Info.plist` from the Firebase console. Do not commit it. It is listed in `.gitignore`.
4. Put it at `Zoix/GoogleService-Info.plist` (the same folder as `ZoixApp.swift`). Xcode copies it into the bundle because that folder is synchronized.
5. Copy that file's `REVERSED_CLIENT_ID` into `Config/Info.plist`, in place of `replace-with-reversed-client-id`. That is the URL scheme Sign in with Google uses. A template with no keys is at [`docs/firebase/GoogleService-Info.example.plist`](docs/firebase/GoogleService-Info.example.plist). Do not rename the template and use it as the real file.
6. In Firebase Authentication, turn on the Google provider and the iOS client ID.
7. In the Apple Developer account, turn on Push Notifications for the App ID `ai.zoix.app`, then regenerate the signing profiles used by CI and TestFlight. Debug uses `development` in `Config/Zoix.entitlements`. Release uses `production` in `Config/ZoixRelease.entitlements`. This pull request does not change the workflows or the secrets.

After notification permission, the app calls `registerForRemoteNotifications`, passes the APNs token to Firebase Messaging, and keeps the FCM token. Every device, signed in or not, subscribes to the topic `zoix-all`. Sign in with Google is in Settings. Once signed in, the app calls the Cloud Function `registerDeviceToken` (region `us-central1`) with `{token, platform: "ios", appVersion}`. Sign-out calls `unregisterDeviceToken` with `{token}` while the Firebase session is still signed in. The server contract lives in `apsoftwaredev/adaptive-philosophy`: tokens are stored at `deviceTokens/{email}/devices/{token}`.

A message whose data contains `link` (an https URL) opens in the in-app browser. A gift or payment link opens in Safari, outside the app. `tab` (`home`, `updates`, or `word`) switches tabs.

If Sign in with Google ships, App Store guideline 4.8 likely also requires Sign in with Apple. That is not in this change. It is a follow-up.

## Parrainage / Referral

**Français :** Le code de parrainage est créé par une Cloud Function, pas par l'application. L'application ne lit pas Firestore et n'y écrit pas.

Les fonctions sont dans `apsoftwaredev/adaptive-philosophy`, codebase `push`, région `us-central1`, le même projet que `registerDeviceToken`. Chaque appel exige un utilisateur Firebase Auth.

- `getOrCreateReferralCode()` crée le code une seule fois pour ce membre, puis le renvoie. Le premier appel a lieu à la connexion, et encore à l'ouverture de l'écran Parrainage.
- `getReferralStats()` renvoie le même objet, sans créer de code. L'écran l'utilise pour rafraîchir les nombres.
- `redeemReferral({ code })` enregistre le membre connecté comme filleul de ce code.

Les deux premières renvoient :

```json
{
  "code": "AB12CD",
  "shareUrl": "https://zoix.ai/r/AB12CD",
  "stats": { "friendsReferred": 0, "rewardsEarned": 0, "pendingRewards": 0 },
  "offerCode": null
}
```

`code` : 4 à 32 lettres ou chiffres ASCII. `shareUrl` doit viser ce même code. Les trois nombres sont des entiers positifs ou nuls. `offerCode` peut manquer, être `null`, ou être un code d'offre App Store. L'application partage toujours `https://zoix.ai/r/CODE`.

`redeemReferral` renvoie `{ "accepted": true, "alreadyRedeemed": false, "offerCode": null }`. Un code inconnu, mal formé, ou le code du membre lui-même : erreur `invalid-argument` ou `not-found`. Un second essai pour le même compte réussit avec `alreadyRedeemed: true`.

Un lien `https://zoix.ai/r/CODE` (ou `www.zoix.ai`) est gardé sur l'appareil jusqu'à la connexion, puis `redeemReferral` est appelé. Le fichier d'entitlements contient `applinks:zoix.ai`. Le site doit servir `https://zoix.ai/.well-known/apple-app-site-association` pour que le lien ouvre l'application. Sans ce fichier, le lien s'ouvre dans le navigateur. L'application accepte quand même l'URL si iOS la lui donne.

`ReferralRewardPolicy.current.subscriptionsEnabled` est `false`. Zoix n'a pas d'abonnement et pas d'achat intégré. Les décomptes (amis, récompenses) fonctionnent. La feuille `.offerCodeRedemption` n'est pas présentée. Elle le sera quand un abonnement existera dans App Store Connect et que ce drapeau passera à `true`. Le détail pour Daniel est dans [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).

**English:** The referral code is created by a Cloud Function, not by the app. The app does not read or write Firestore.

The functions live in `apsoftwaredev/adaptive-philosophy`, codebase `push`, region `us-central1`, the same project as `registerDeviceToken`. Every call requires a Firebase Auth user.

- `getOrCreateReferralCode()` creates the code once for that member, then returns it. The first call runs at sign-in, and again when the Referral screen opens.
- `getReferralStats()` returns the same object and does not create a code. The screen uses it to refresh the counts.
- `redeemReferral({ code })` records the signed-in member as referred by that code.

The first two return:

```json
{
  "code": "AB12CD",
  "shareUrl": "https://zoix.ai/r/AB12CD",
  "stats": { "friendsReferred": 0, "rewardsEarned": 0, "pendingRewards": 0 },
  "offerCode": null
}
```

`code` is 4 to 32 ASCII letters or digits. `shareUrl` must name that same code. The three counts are integers, zero or greater. `offerCode` may be omitted, null, or an App Store offer code. The app always shares `https://zoix.ai/r/CODE`.

`redeemReferral` returns `{ "accepted": true, "alreadyRedeemed": false, "offerCode": null }`. An unknown code, a malformed code, or the member's own code is an `invalid-argument` or `not-found` error. A second attempt for the same account succeeds with `alreadyRedeemed: true`.

An `https://zoix.ai/r/CODE` link (or `www.zoix.ai`) is kept on the device until sign-in, then `redeemReferral` is called. The entitlements include `applinks:zoix.ai`. The website must serve `https://zoix.ai/.well-known/apple-app-site-association` for the link to open the app. Without that file, the link opens in the browser. The app still accepts the URL if iOS delivers it.

`ReferralRewardPolicy.current.subscriptionsEnabled` is `false`. Zoix has no subscription and no in-app purchase. The counts (friends, rewards) still work. The `.offerCodeRedemption` sheet is not presented. It will be presented when a subscription exists in App Store Connect and that flag is turned on. Daniel's steps are in [`docs/app-store-manual-steps.md`](docs/app-store-manual-steps.md).

## Divulgation IA / AI Disclosure

**Français :** Dirigé par un humain, assisté par l'IA (Grok Bot / Cadmus).

**English:** Human-directed, AI-assisted (Grok Bot / Cadmus).
