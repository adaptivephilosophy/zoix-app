#!/usr/bin/env python3
"""Prepare App Store version 1.0.1 for Zoix.ai (ai.zoix.app) without submitting it.

Changes only:
  1. creates the iOS App Store version 1.0.1 if it does not exist,
  2. sets the en-US keywords on that version,
  3. replaces the en-US APP_IPHONE_67 and APP_IPHONE_55 screenshot sets.
Never submits for review, never touches builds, other sets, or other metadata.
Reads ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH from the environment and never prints them.
"""
import hashlib, json, os, sys, time
from pathlib import Path
import jwt, requests

BUNDLE_ID = "ai.zoix.app"
VERSION = "1.0.1"
LOCALE = "en-US"
ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "store-assets" / "v1.0.1"
KEYWORDS = (ASSETS / "keywords.txt").read_text(encoding="utf-8").strip()
SETS = {"APP_IPHONE_67": ASSETS / "iphone-6.7", "APP_IPHONE_55": ASSETS / "iphone-5.5"}
API = "https://api.appstoreconnect.apple.com"
MODE = sys.argv[1] if len(sys.argv) > 1 else "apply"

def token():
    key = Path(os.environ["ASC_KEY_PATH"]).read_text()
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now - 30, "exp": now + 900, "aud": "appstoreconnect-v1"},
                      key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})

S = requests.Session()
def call(method, path, body=None, ok=(200, 201, 204)):
    url = path if path.startswith("http") else API + path
    for attempt in range(6):
        try:
            r = S.request(method, url, json=body, headers={"Authorization": "Bearer " + token()}, timeout=120)
        except requests.exceptions.RequestException as exc:
            if attempt < 5:
                print(f"  retrying {method} after {type(exc).__name__}"); time.sleep(10 * (attempt + 1)); continue
            raise
        if r.status_code in (429, 500, 502, 503, 504) and attempt < 5:
            time.sleep(10 * (attempt + 1)); continue
        break
    if r.status_code not in ok:
        print(f"ERROR {method} {path} -> HTTP {r.status_code}")
        try:
            for e in r.json().get("errors", []):
                print("  ", e.get("code"), "|", e.get("title"), "|", e.get("detail"))
        except Exception:
            print(r.text[:2000])
        sys.exit(1)
    return r.json() if r.content else {}

def app_id():
    d = call("GET", f"/v1/apps?filter[bundleId]={BUNDLE_ID}")["data"]
    if not d: sys.exit(f"No app with bundle id {BUNDLE_ID}")
    print("App:", d[0]["attributes"]["name"], "| Apple ID", d[0]["id"])
    return d[0]["id"]

def versions(aid):
    return call("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=50")["data"]

def show_versions(vs):
    for v in vs:
        a = v["attributes"]
        print(f"  version {a['versionString']}: appStoreState={a.get('appStoreState')} appVersionState={a.get('appVersionState')} releaseType={a.get('releaseType')}")

def localization(vid, create=False):
    locs = call("GET", f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations?limit=50")["data"]
    for l in locs:
        if l["attributes"]["locale"] == LOCALE: return l
    if not create: return None
    print("Creating en-US localization on", VERSION)
    return call("POST", "/v1/appStoreVersionLocalizations", {"data": {"type": "appStoreVersionLocalizations",
        "attributes": {"locale": LOCALE, "keywords": KEYWORDS},
        "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}})["data"]

def sets_of(lid):
    return call("GET", f"/v1/appStoreVersionLocalizations/{lid}/appScreenshotSets?limit=50")["data"]

def shots(set_id):
    return call("GET", f"/v1/appScreenshotSets/{set_id}/appScreenshots?limit=50")["data"]

def report(vid):
    v = call("GET", f"/v1/appStoreVersions/{vid}")["data"]["attributes"]
    print(f"READBACK version {v['versionString']}: appStoreState={v.get('appStoreState')} appVersionState={v.get('appVersionState')} releaseType={v.get('releaseType')}")
    loc = localization(vid)
    if not loc: print("READBACK no en-US localization"); return
    kw = loc["attributes"].get("keywords") or ""
    print(f"READBACK keywords ({len(kw)} chars): {kw}")
    print(f"READBACK keywords match: {kw == KEYWORDS}")
    for s in sets_of(loc["id"]):
        items = shots(s["id"])
        names = [f"{i['attributes'].get('fileName')}[{(i['attributes'].get('assetDeliveryState') or {}).get('state')}]" for i in items]
        print(f"READBACK set {s['attributes']['screenshotDisplayType']}: {len(items)} screenshots: {', '.join(names)}")

def upload_set(lid, display, folder):
    files = sorted(folder.glob("*.png"))
    if len(files) != 6: sys.exit(f"{folder} has {len(files)} PNGs, expected 6")
    existing = {s["attributes"]["screenshotDisplayType"]: s for s in sets_of(lid)}
    ids = []
    if display in existing:
        sid = existing[display]["id"]
        old = shots(sid)
        have = sorted(o["attributes"].get("fileName") for o in old)
        bad = [o for o in old if (o["attributes"].get("assetDeliveryState") or {}).get("state") == "FAILED"]
        if have == [f.name for f in files] and not bad:
            print(f"{display}: already holds these 6 files; only checking processing and order")
            byname = {o["attributes"]["fileName"]: o["id"] for o in old}
            ids = [byname[f.name] for f in files]
            files = []
        else:
            print(f"{display}: deleting {len(old)} existing screenshots from this set only")
            for o in old: call("DELETE", f"/v1/appScreenshots/{o['id']}")
    else:
        print(f"{display}: creating set")
        sid = call("POST", "/v1/appScreenshotSets", {"data": {"type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": display},
            "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": lid}}}}})["data"]["id"]
    for f in files:
        data = f.read_bytes()
        res = call("POST", "/v1/appScreenshots", {"data": {"type": "appScreenshots",
            "attributes": {"fileName": f.name, "fileSize": len(data)},
            "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": sid}}}}})["data"]
        for op in res["attributes"]["uploadOperations"]:
            hdrs = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
            chunk = data[op["offset"]: op["offset"] + op["length"]]
            r = requests.request(op["method"], op["url"], data=chunk, headers=hdrs, timeout=180)
            if r.status_code >= 300: sys.exit(f"Upload of {f.name} failed: HTTP {r.status_code}")
        call("PATCH", f"/v1/appScreenshots/{res['id']}", {"data": {"type": "appScreenshots", "id": res["id"],
            "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
        ids.append(res["id"]); print(f"{display}: uploaded {f.name}")
    for _ in range(60):
        states = [(call("GET", f"/v1/appScreenshots/{i}")["data"]["attributes"].get("assetDeliveryState") or {}) for i in ids]
        if any(s.get("state") == "FAILED" for s in states):
            print(json.dumps(states, indent=1)); sys.exit(f"{display}: Apple rejected a screenshot")
        if all(s.get("state") == "COMPLETE" for s in states): break
        time.sleep(5)
    else:
        print(f"{display}: still processing after 5 minutes; continuing")
    call("PATCH", f"/v1/appScreenshotSets/{sid}/relationships/appScreenshots",
         {"data": [{"type": "appScreenshots", "id": i} for i in ids]})
    print(f"{display}: order set ({len(ids)} screenshots)")

def main():
    if len(KEYWORDS) > 100: sys.exit(f"Keywords are {len(KEYWORDS)} chars")
    print(f"Keywords to set ({len(KEYWORDS)} chars): {KEYWORDS}")
    aid = app_id()
    vs = versions(aid)
    print("Versions before:"); show_versions(vs)
    target = next((v for v in vs if v["attributes"]["versionString"] == VERSION), None)
    if MODE == "read":
        if target: report(target["id"])
        return
    if target is None:
        print(f"Creating iOS version {VERSION} (manual release)")
        target = call("POST", "/v1/appStoreVersions", {"data": {"type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": VERSION, "releaseType": "MANUAL"},
            "relationships": {"app": {"data": {"type": "apps", "id": aid}}}}})["data"]
        time.sleep(10)
    else:
        print(f"Version {VERSION} already exists; reusing it")
    state = target["attributes"].get("appVersionState") or target["attributes"].get("appStoreState")
    if state not in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", None):
        sys.exit(f"Version {VERSION} is in state {state}; not editing it")
    vid = target["id"]
    loc = localization(vid, create=True)
    call("PATCH", f"/v1/appStoreVersionLocalizations/{loc['id']}", {"data": {"type": "appStoreVersionLocalizations",
        "id": loc["id"], "attributes": {"keywords": KEYWORDS}}})
    print("Keywords set on", VERSION)
    for display, folder in SETS.items():
        upload_set(loc["id"], display, folder)
    print("Versions after:"); show_versions(versions(aid))
    report(vid)
    print("Not submitted for review.")

main()
