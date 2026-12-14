# App Store steps the API cannot finish

**Français :** Cette liste est la liste de contrôle pour Daniel. Le workflow [App Store metadata](../.github/workflows/appstore.yml) envoie les textes, les captures, la classification d'âge, et joint le build traité. Il ne soumet pas la revue tant que `submit` n'est pas coché. Les points ci-dessous restent dans le site App Store Connect, ou dans les réglages GitHub.

**English:** The [App Store metadata](../.github/workflows/appstore.yml) workflow uploads the listing text, the screenshots, and the age-rating answers, and it attaches the latest processed build. It does not submit for review unless `submit` is turned on. The steps below stay in the App Store Connect website, or in the GitHub repository settings.

Checked 18 November 2026 against the app source, https://zoix.ai, and the public article feed. The 1.0.3 scope check below was added 14 December 2026.

## 1.0.3 scope

These items were reviewed against the app source. Marketing version stays 1.0.2 until a release is cut. This note does not submit the app.

- **Issues #10 and #11 are not Zoix bugs.** A search of this repository finds no session recording, no MP3 export, no "Share MP3" control, no intervention model, and no break timer. Those features are in PsyTrack (`apsoftwaredev/psytrack`): `PsyTrack/PsyTrack/Views/SessionRecordingSection.swift` (Export MP3 and Share MP3) and `PsyTrack/PsyTrack/Models/Intervention.swift` with `BreakInterval.swift`. They were not added here. They should come off the Zoix 1.0.3 milestone.
- **Referrals (#12).** Counts, the share link `https://zoix.ai/r/CODE`, and redeem-after-sign-in are in the app. Apple's offer-code sheet stays off: `ReferralRewardPolicy.current.subscriptionsEnabled` is false because there is no subscription. Daniel still serves the Apple App Site Association file and turns on Associated Domains (section 5b).
- **Remote messages (#9).** After notification permission, a configured build registers for remote notifications, subscribes to `zoix-all`, and calls `registerDeviceToken` / `unregisterDeviceToken` while signed in. The real `GoogleService-Info.plist` is still not in git.
- **In-app copy.** SwiftUI strings in `Zoix/` do not say the app is free. The store description and promotional text still say that, because the listing price is Free. That listing text was left as it is.
- **Privacy manifest.** `Zoix/PrivacyInfo.xcprivacy` declares email, device ID (the push token), and user ID (the referral code). Each is linked to the user, for app functionality, and not used to track.
- **Open TODO.** `Zoix/Words/WordOfTheDayParser.swift` still waits for a public foundation feed. The Transparent Language feed stays. No private API was added.
- **Sign in with Apple** is still not in the app. If Sign in with Google ships, guideline 4.8 is a separate follow-up.

## What the workflow already sends

- Store name `Zoix.ai`. If Apple says that name is taken, the lane saves `Zoix.ai - Adaptive Philosophy` (29 characters).
- Subtitle, promotional text, description, keywords, What's New, support URL, marketing URL `https://zoix.ai`, privacy URL, and copyright `2026 Adaptive Philosophy Foundation`.
- Primary category Education. Secondary category News.
- Age-rating answers in `fastlane/metadata/age_rating.json`. Unrestricted web access is true, so the calculated rating is 16+ on the current scale and 17+ on the older one.
- Screenshots for the 6.9-inch iPhone, the medium Dynamic Island iPhone, and the 13-inch iPad. The capture uses bundled sample pages, not the live network. If capture fails, the upload uses screenshots already committed under `screenshots/en-US` when those files match the required sizes.
- The latest processed build whose train is 1.0.0, when one exists. That build is marked `usesNonExemptEncryption` false. The app already sets `ITSAppUsesNonExemptEncryption` to false.
- Content rights set to third-party content, because Mot du jour reads Transparent Language's public widget feed.
- Price Free, with the USA price as the base, and availability in every territory the API returns.
- Review contact Daniel Boice, DanBoice@adaptivephilosophy.foundation. The phone number is not known, so the lane does not write one and does not clear one that is already there.
- When `submit` is on, a preflight lists anything still missing and stops before review if price, availability, a processed build, screenshots, App Privacy, or the review phone are not in place. The failure text is the App Store Connect reason.

`ITSAppUsesNonExemptEncryption` is already `NO` on both the Debug and Release app configurations. The app uses only standard HTTPS. Xcode still generates that key. `Config/Info.plist` adds the remote-notification background mode, turns Firebase analytics collection off, and holds the Google sign-in URL scheme.

## 1. Turn on GitHub Pages

The privacy and support pages are `docs/privacy.html` and `docs/support.html`. They are not public until Pages is on. The repository is public, so the support page links to GitHub issues.

Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main`, folder: `/docs` → Save.

The URLs are then:

- https://adaptivephilosophy.github.io/zoix-app/privacy.html
- https://adaptivephilosophy.github.io/zoix-app/support.html

Open both before submit. The in-app Privacy policy button uses the first URL. The workflow tries to enable Pages and records the HTTP status. A 403 means this token cannot change the setting.

## 2. Confirm the app record

TestFlight uploads already use bundle ID `ai.zoix.app`, so the record should exist. If the upload lane stops because it cannot find that bundle ID, create the record: bundle ID `ai.zoix.app`, SKU `zoix-ios`, primary language English (U.S.). The public name is set by the lane, not by that form.

The public iTunes Search API, checked 18 November 2026, shows no published app with the exact name Zoix.ai, Zoix, or Zoix.ai - Adaptive Philosophy, and no published app with this bundle ID. An unpublished record can still reserve a name. The lane learns that when it saves the name.

## 3. Agreements

Accept the Free Apps agreement under Agreements, Tax, and Banking if it is not already accepted. The Paid Apps agreement is not required: the app is free and has no in-app purchase.

Do not describe the foundation as a 501(c)(3) or as tax-exempt. The listing calls it a Washington nonprofit corporation.

## 4. Pricing and availability

The lane sets the price to Free from the USA price point and turns on every territory the API returns, including territories added later. If that call fails, the preflight names the error and, when `submit` is on, stops before review. Confirm the price and the country list in App Store Connect if the summary says they were not changed.

## 5. App Privacy

Do not publish **Data Not Collected**. Remote messages, optional Google sign-in, and referral codes collect the data types below. The privacy manifest in the app declares them. With `submit` on, an unpublished privacy label stops the workflow before review. The App Store lane does not publish an empty "not collected" label.

| Question | Answer |
| --- | --- |
| Do you or your third-party partners collect data from this app? | Yes. |
| Tracking | No. There is no advertising identifier, no tracking domain, and no analytics kit. Firebase Analytics is not linked. |
| Email Address | Collected. Linked to the user. App functionality. Not used to track. Optional Sign in with Google. |
| Device ID | Collected. The push token. Linked to the user when someone is signed in. App functionality. Not used to track. Firebase Cloud Messaging (Google) holds the token so a message can be delivered. |
| User ID | Collected when someone signs in. The referral code stored with the account in Firestore. Linked to the user. App functionality. Not used to track. |
| Contact info other than email, health, financial info, location, contacts, user content, browsing history, search history, purchases, usage data, diagnostics | Do not declare these. |

What the app actually does:

- Sign in with Google is optional. Without it, the app still runs. A broadcast can still arrive after notification permission, without an email.
- No analytics, advertising, or crash SDK.
- Home loads https://zoix.ai in a web view. The app adds no identifier. On 18 November 2026 the homepage HTML had no analytics or tag-manager script, and the response set no cookie.
- Updates requests https://ap-notion-articles.vercel.app/api/articles with the shared URL session and no auth header. That response set no cookie.
- Mot du jour requests https://wotd.transparent.com/rss/fr-widget.xml and sends only the User-Agent `Zoix/1.0 (iOS)`.
- The last article list and the last word are stored in the app's cache directory on the device. They are not uploaded.
- Donate, the privacy link, and mailto open in Safari, outside the app. Card numbers and payments never enter Zoix.
- Reminder settings and the streak count stay on the device. A referral code from a link stays on the device until sign-in, then the app sends that code to the referral function. The member's own code and the referral counts are stored with the account in Firestore.

Those servers still see the device's IP address as part of ordinary HTTPS. Apple does not treat that as collected data when the developer does not store it as an identifier. If zoix.ai, the article host, or Transparent Language later adds analytics, or if the foundation starts logging identifiers beyond the push token, the optional email, and the referral code, these answers have to change before the next release. The web view loads the foundation's own site, so analytics added to zoix.ai would count.

## 5a. Push and signing profiles

`Config/Zoix.entitlements` sets `aps-environment` to `development` for Debug. `Config/ZoixRelease.entitlements` sets it to `production` for Release, which is what TestFlight and the App Store archive. Turn on Push Notifications for the App ID `ai.zoix.app`, then regenerate the profiles CI and TestFlight use. This repository does not change GitHub workflows or secrets. A TestFlight archive fails until that capability is on the App ID.

The real `GoogleService-Info.plist` is not in git. Put it at `Zoix/GoogleService-Info.plist` for Firebase project `apsoftwaredev-291304` and bundle ID `ai.zoix.app`. Copy `REVERSED_CLIENT_ID` into `Config/Info.plist`. The steps are in the README.

## 5b. Referral links and offer codes

The app tracks referrals now. It does not sell a subscription, and it does not present Apple's offer-code sheet.

1. In Certificates, Identifiers & Profiles, turn on **Associated Domains** for the App ID `ai.zoix.app`. The entitlements already list `applinks:zoix.ai` (`Config/Zoix.entitlements` for Debug, `Config/ZoixRelease.entitlements` for Release). Regenerate the signing profiles CI and TestFlight use. This repository does not change GitHub workflows or secrets. A signed archive fails until that capability is on the App ID.
2. Serve an Apple App Site Association file at `https://zoix.ai/.well-known/apple-app-site-association` (HTTPS, no redirect, `application/json`). It must name `TEAMID.ai.zoix.app` and the path `/r/*`. `TEAMID` is the 10-character Apple Team ID. Without this file, `https://zoix.ai/r/CODE` opens in the browser instead of the app. `www.zoix.ai` is accepted if iOS delivers that URL; the entitlement in this change is `applinks:zoix.ai` only.
3. Do not create App Store offer codes, and do not accept the Paid Apps agreement, for this version. `ReferralRewardPolicy.current.subscriptionsEnabled` is `false` in `Zoix/Referral/ReferralContracts.swift`. When a subscription product exists, create the offer codes in App Store Connect, return `offerCode` from `getOrCreateReferralCode`, `getReferralStats`, and `redeemReferral`, and turn that flag on. The sheet is SwiftUI `.offerCodeRedemption`. On iOS 18 it does not prefill the code; the screen shows the code so it can be entered in Apple's sheet.
4. In App Privacy, declare the referral code as User ID (linked, app functionality, not used to track), matching `Zoix/PrivacyInfo.xcprivacy`.

## 6. Age rating

The lane uploads `fastlane/metadata/age_rating.json`. Review the answers before submit. The calculated rating is **not 4+**.

Apple's current definitions (checked 18 November 2026) put unrestricted web access at 16+. Devices on the older scale show that capability as 17+.

| Question | Answer | Why |
| --- | --- | --- |
| Cartoon or fantasy violence | None | |
| Realistic violence | None | |
| Prolonged graphic or sadistic realistic violence | None | |
| Profanity or crude humor | None | |
| Horror or fear themes | None | |
| Mature or suggestive themes | Infrequent / Mild | The public reading list includes academic titles about trauma, abuse, and sexual topics. They are citations, not depictions. |
| Medical or treatment information | Infrequent / Mild | Some reading-list titles name psychotherapy, hypnosis, and clinical subjects. The app does not diagnose or give treatment advice. |
| Health or wellness topics | No | The app does not give diet, exercise, or self-care instructions. |
| Alcohol, tobacco, or drug use or references | Infrequent / Mild | At least one reading-list title refers to drugs. The app does not depict use. |
| Sexual content or nudity | None | Titles are not depictions. |
| Graphic sexual content and nudity | None | |
| Guns or other weapons | None | |
| Gambling, simulated gambling, contests, loot boxes | None / No | |
| Unrestricted web access | Yes | Home follows any https link that is not a payment link, including Notion, X, Facebook, GitHub, and the Washington corporations site. There is no address bar, and there is no host allowlist. |
| User-generated content | No | Readers do not post into the app. |
| Social media | No | The app is not a social feed. Links to X and Facebook do not make it one. |
| Messaging and chat | No | |
| Advertising | No | |
| Parental controls, age assurance | No | |
| Made for Kids | No | Leave the kids age band empty. |
| Age rating override | None | Let Apple calculate it. |

A scan of the 532 public article titles on 18 November 2026 is what the Infrequent answers are based on. The homepage itself is the foundation's notes and a reading list. It is not a general-audience children's reader, and it is not a medical product.

If the goal is a 4+ rating, two things have to change first: the Home web view needs a host allowlist, and the age-rating answers for web access, medical information, drug references, and mature themes need to be reviewed against whatever content remains visible. This repository does not make that product change.

## 7. Phone number for App Review

The lane writes the review contact as Daniel Boice, DanBoice@adaptivephilosophy.foundation. It does not invent a phone number, and it does not clear a phone number that is already stored. Before submit, add a phone number on the App Review Information page if the preflight says it is missing. It is not shown on the public product page. With `submit` on, a missing phone stops the workflow before review.

## 8. Encryption banner

If App Store Connect still asks, answer that the app does not use non-exempt encryption. Standard HTTPS is exempt. The generated Info.plist already says so.

## 9. Release after approval

Automatic release is off. After Apple approves version 1.0.0, release it from App Store Connect when you want it on the store.

## 10. Submit

When steps 1 through 8 are done, run Actions → App Store metadata and turn **submit** on. Leave it off until then. The default run uploads the listing and stops before review.
