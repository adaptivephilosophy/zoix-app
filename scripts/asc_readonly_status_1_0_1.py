#!/usr/bin/env python3
"""READ-ONLY status check of Zoix.ai App Store version 1.0.1.
Only HTTP GET requests to the App Store Connect API. Never writes anything.
Never prints key material."""
import os, sys, time
from pathlib import Path
import jwt, requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "ai.zoix.app"
S = requests.Session()

def token():
    key = Path(os.environ["ASC_KEY_PATH"]).read_text()
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now - 30, "exp": now + 900, "aud": "appstoreconnect-v1"},
                      key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})

def get(path, params=None):
    url = path if path.startswith("http") else API + path
    for attempt in range(5):
        try:
            r = S.get(url, params=params, headers={"Authorization": "Bearer " + token()}, timeout=120)
        except requests.exceptions.RequestException as e:
            print(f"  retry GET after {type(e).__name__}"); time.sleep(10); continue
        if r.status_code >= 500: time.sleep(10); continue
        break
    if r.status_code != 200:
        try: msg = "; ".join(f"{e.get('code')} {e.get('title')} {e.get('detail')}" for e in r.json().get("errors", []))
        except Exception: msg = r.text[:300]
        return None, f"HTTP {r.status_code}: {msg}"
    return r.json(), None

def rel_id(obj, name):
    d = ((obj.get("relationships") or {}).get(name) or {}).get("data")
    return d.get("id") if isinstance(d, dict) else None

def val(v, limit=None):
    if v is None or v == "": return "(empty)"
    s = str(v).replace("\n", "\\n")
    return s if limit is None or len(s) <= limit else s[:limit] + f"... [{len(str(v))} chars]"

apps, err = get("/v1/apps", {"filter[bundleId]": BUNDLE_ID})
app = apps["data"][0]
aid = app["id"]
print(f"APP {app['attributes'].get('name')} | Apple ID {aid} | primaryLocale {app['attributes'].get('primaryLocale')}")

vs, _ = get(f"/v1/apps/{aid}/appStoreVersions", {"filter[platform]": "IOS", "limit": 50})
print("VERSIONS:")
target = None
for v in vs["data"]:
    a = v["attributes"]
    print(f"  {a['versionString']}: appStoreState={a.get('appStoreState')} appVersionState={a.get('appVersionState')} releaseType={a.get('releaseType')} copyright={val(a.get('copyright'))} created={a.get('createdDate')}")
    if a["versionString"] == "1.0.1": target = v
if not target: sys.exit("Version 1.0.1 not found")
vid = target["id"]
print(f"1.0.1 review contact attributes: usesIdfa={target['attributes'].get('usesIdfa')}")

b, err = get(f"/v1/appStoreVersions/{vid}/build")
if b and b.get("data"):
    ba = b["data"]["attributes"]
    print(f"BUILD attached to 1.0.1: yes, build {ba.get('version')} (processingState {ba.get('processingState')}, uploaded {ba.get('uploadedDate')}, expired {ba.get('expired')})")
else:
    print(f"BUILD attached to 1.0.1: no {('('+err+')') if err else ''}")

locs, _ = get(f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations", {"limit": 50})
print("VERSION LOCALIZATIONS:", ", ".join(l["attributes"]["locale"] for l in locs["data"]))
for l in locs["data"]:
    a = l["attributes"]
    if a["locale"] != "en-US": continue
    print("EN-US VERSION LOCALIZATION FIELDS:")
    for k in ["description", "keywords", "promotionalText", "supportUrl", "marketingUrl", "whatsNew"]:
        v = a.get(k)
        n = len(v) if v else 0
        print(f"  {k}: {'present' if v else 'MISSING'} (length {n})")
        if v: print(f"     value: {val(v, 220 if k == 'description' else None)}")

    ssets, err = get(f"/v1/appStoreVersionLocalizations/{l['id']}/appScreenshotSets", {"limit": 50})
    print("SCREENSHOT SETS on en-US:")
    if err: print("  error", err)
    for s in (ssets or {}).get("data", []):
        shots, err = get(f"/v1/appScreenshotSets/{s['id']}/appScreenshots", {"limit": 50})
        items = (shots or {}).get("data", [])
        print(f"  {s['attributes']['screenshotDisplayType']}: {'populated' if items else 'EMPTY'} ({len(items)})")
        for i, x in enumerate(items, 1):
            xa = x["attributes"]
            st = (xa.get("assetDeliveryState") or {}).get("state")
            chk = xa.get("imageAsset") or {}
            dims = f"{chk.get('width')}x{chk.get('height')}" if chk else "?"
            print(f"     slot {i}: {xa.get('fileName')} [{st}] {dims}")
    psets, err = get(f"/v1/appStoreVersionLocalizations/{l['id']}/appPreviewSets", {"limit": 50})
    print("APP PREVIEW (video) SETS on en-US:")
    if err: print("  error", err)
    if not (psets or {}).get("data"): print("  none exist (all empty)")
    for p in (psets or {}).get("data", []):
        pv, err = get(f"/v1/appPreviewSets/{p['id']}/appPreviews", {"limit": 50})
        items = (pv or {}).get("data", [])
        print(f"  {p['attributes'].get('previewType')}: {'populated' if items else 'EMPTY'} ({len(items)}) {[x['attributes'].get('fileName') for x in items]}")

rs, err = get(f"/v1/appStoreVersions/{vid}/appStoreReviewDetail")
if rs and rs.get("data"):
    a = rs["data"]["attributes"]
    print("REVIEW DETAIL (1.0.1):")
    print(f"  contactFirstName: {'present' if a.get('contactFirstName') else 'MISSING'} | contactLastName: {'present' if a.get('contactLastName') else 'MISSING'}")
    print(f"  contactPhone: {'present' if a.get('contactPhone') else 'MISSING'} | contactEmail: {'present' if a.get('contactEmail') else 'MISSING'}")
    print(f"  demoAccountRequired: {a.get('demoAccountRequired')} | demoAccountName: {'present' if a.get('demoAccountName') else 'empty'} | notes: {'present (' + str(len(a['notes'])) + ' chars)' if a.get('notes') else 'empty'}")
else:
    print(f"REVIEW DETAIL (1.0.1): none {('('+err+')') if err else ''}")

infos, err = get(f"/v1/apps/{aid}/appInfos", {"limit": 20})
for info in (infos or {}).get("data", []):
    ia = info["attributes"]
    print(f"APP INFO {info['id']}: appStoreState={ia.get('appStoreState')} state={ia.get('state') or ia.get('appStoreState')} ageRating={ia.get('appStoreAgeRating')}")
    for k in ["brazilAgeRatingV2", "kidsAgeBand"]:
        if k in ia: print(f"  {k}: {ia.get(k)}")
    il, err = get(f"/v1/appInfos/{info['id']}/appInfoLocalizations", {"limit": 50})
    for x in (il or {}).get("data", []):
        xa = x["attributes"]
        if xa.get("locale") == "en-US":
            print(f"  en-US app info: name={xa.get('name')} | subtitle={xa.get('subtitle')} | privacyPolicyUrl={val(xa.get('privacyPolicyUrl'))} | privacyChoicesUrl={val(xa.get('privacyChoicesUrl'))}")
    for cat in ["primaryCategory", "secondaryCategory"]:
        c, err = get(f"/v1/appInfos/{info['id']}/{cat}")
        print(f"  {cat}: {c['data']['id'] if c and c.get('data') else 'none'}")

decl, err = get(f"/v1/appStoreVersions/{vid}")
print("READ-ONLY check complete. Only GET requests were made.")
