# Politique de confidentialité / Privacy policy

Zoix · Adaptive Philosophy Foundation · Olympia, Washington

Date / Date : 14 décembre 2026 / 14 December 2026

Page publique / Public page : <https://adaptivephilosophy.github.io/zoix-app/privacy.html>

## Français

Zoix est une application iOS gratuite de l'Adaptive Philosophy Foundation, à Olympia, dans l'État de Washington. Cette politique concerne l'application Zoix (identifiant `ai.zoix.app`).

### Données personnelles

Zoix ne vend pas de données personnelles. L'application n'affiche pas de publicité, n'utilise pas d'identifiant publicitaire, et n'inclut pas d'outil de mesure d'audience.

Sur l'appareil seulement, l'application garde :

- la dernière liste d'articles publics (titre, étiquettes, dates, lien) pour pouvoir l'afficher sans réseau ;
- le mot français du jour déjà reçu, pour le réafficher le même jour ;
- les choix de rappels (activés ou non, et l'heure choisie) et le nombre de jours d'affilée où l'application a été ouverte ;
- un code de parrainage ouvert depuis un lien, jusqu'à la connexion.

Les réglages de rappel et le compteur de série restent dans l'appareil. L'application ne les envoie pas à la fondation.

Si vous autorisez les notifications, Zoix inscrit cet appareil auprès de Firebase Cloud Messaging, un service de Google, pour que la fondation puisse envoyer un message de temps en temps. Le jeton de notification est conservé par Firebase. L'application s'abonne à un canal commun, afin qu'un message envoyé à tout le monde puisse arriver. Cet abonnement ne contient ni votre nom ni votre adresse électronique.

La connexion avec Google est facultative, dans Réglages. Si vous vous connectez, Firebase Authentication reçoit l'adresse électronique du compte Google, et l'application envoie le jeton au projet Firebase `apsoftwaredev-291304`, pour qu'un message puisse être adressé à cette adresse. Le jeton est gardé avec l'adresse. La déconnexion retire ce jeton. L'adresse n'est pas utilisée pour la publicité et n'est pas vendue.

Si vous vous connectez, l'application demande aussi un code de parrainage. Il est créé une seule fois et gardé avec votre profil dans Firestore, dans le même projet Firebase. Le nombre d'amis parrainés et les récompenses comptées sont gardés au même endroit. Un lien `https://zoix.ai/r/CODE` ouvert avant la connexion reste sur l'appareil, puis est envoyé pour être enregistré. Ce code n'est pas utilisé pour la publicité et n'est pas vendu.

Les rappels locaux restent programmés par iOS sur l'appareil. Si vous refusez les notifications, l'application n'inscrit pas de jeton.

### Pages ouvertes par l'application

- L'onglet Accueil affiche [zoix.ai](https://zoix.ai). Ce site peut déposer ses propres cookies. Zoix n'ajoute pas de suivi.
- L'onglet Nouvelles télécharge la liste publique d'articles utilisée par zoix.ai, puis ouvre la page choisie dans un navigateur intégré.
- Le mot du jour vient du fil public de Transparent Language (mot français et sens en anglais). Si le fil ne répond pas, l'application affiche un mot de la liste enregistrée dans l'application.
- Le bouton Faire un don ouvre la page de don PayPal dans Safari, en dehors de l'application. Les liens PayPal, Stripe, Cash App et les autres pages de don ou de paiement ouverts depuis l'accueil s'ouvrent aussi dans Safari. L'application ne voit ni numéro de carte ni paiement. PayPal et Stripe traitent ces dons selon leurs propres règles.

L'application ne délivre pas de reçu fiscal.

### Contact

Adaptive Philosophy Foundation, Olympia, Washington

[DanBoice@adaptivephilosophy.foundation](mailto:DanBoice@adaptivephilosophy.foundation)

### Divulgation IA

Dirigé par un humain, assisté par l'IA (Grok Bot / Cadmus).

## English

Zoix is a free iOS app from the Adaptive Philosophy Foundation in Olympia, Washington. This policy covers the Zoix app (bundle ID `ai.zoix.app`).

### Personal data

Zoix does not sell personal data. It does not show ads, it does not use an advertising identifier, and it does not include an analytics kit.

On the device only, the app keeps:

- the last list of public articles (title, tags, dates, and link) so the list can open offline;
- the French word of the day it already received, so it can show that word again on the same day;
- notification choices (on or off, and the chosen time) and how many days in a row the app has been opened;
- a referral code from a link you opened, until you sign in.

The reminder settings and the streak count stay on the device. The app does not send them to the foundation.

If you allow notifications, Zoix registers this device with Firebase Cloud Messaging, which is operated by Google, so the foundation can send an occasional message. The push token is held by Firebase. The app subscribes to one broadcast channel so a message sent to everyone can arrive. That subscription does not include your name or email.

Sign in with Google is optional, from Settings. If you sign in, Firebase Authentication receives the email address of the Google account, and the app sends the push token to the Firebase project `apsoftwaredev-291304` so a message can be addressed to that email. The token is stored with the email. Signing out removes that token. The email is not used for advertising and is not sold.

If you sign in, the app also asks for a referral code. The code is created once and stored with your profile in Firestore, in the same Firebase project. The count of friends referred and the counted rewards are stored there too. A link `https://zoix.ai/r/CODE` opened before sign-in stays on the device, then is sent so it can be recorded. The code is not used for advertising and is not sold.

Local reminders are still scheduled by iOS on the device. If you decline notifications, the app does not register a push token.

### Pages the app opens

- The Home tab shows [zoix.ai](https://zoix.ai). That site may set its own cookies. Zoix does not add tracking.
- The Updates tab downloads the public article list that zoix.ai uses, then opens a chosen page in an in-app browser.
- The word of the day comes from Transparent Language's public feed (a French word and an English meaning). If the feed does not answer, the app shows a word from the list saved in the app.
- The Donate button opens the PayPal giving page in Safari, outside the app. PayPal, Stripe, Cash App, and other donation or payment links tapped on the home page also open in Safari. The app never sees card numbers or payments. PayPal and Stripe handle those gifts under their own rules.

The app does not issue tax receipts.

### Contact

Adaptive Philosophy Foundation, Olympia, Washington

[DanBoice@adaptivephilosophy.foundation](mailto:DanBoice@adaptivephilosophy.foundation)

### AI disclosure

Human-directed, AI-assisted (Grok Bot / Cadmus).
