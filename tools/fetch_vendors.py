"""Downloads the ForeverDB vendor list into tools/raw/vendors/, then the details
(what each vendor sells) of the supply vendors. Key from tools/foreverdb_key.txt.
    python3 tools/fetch_vendors.py
    python3 tools/build_vendors.py tools/raw/vendors VendorData.lua
"""
import json, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
KEY = open(os.path.join(HERE, "foreverdb_key.txt")).read().strip()
OUT = os.path.join(HERE, "raw", "vendors")
os.makedirs(OUT, exist_ok=True)

def get(url):
    for _ in range(4):
        r = subprocess.run(["curl", "-s", "-m", "60", "-w", "\n%{http_code}", "-H", "X-API-Key: " + KEY,
                            "-H", "User-Agent: Fieldkit-build (Andreaswagner-ux)", url],
                           capture_output=True, text=True)
        body, code = r.stdout.rsplit("\n", 1)
        if code == "200":
            return json.loads(body)
        print("retry", code, url, file=sys.stderr)
        time.sleep(10)
    raise SystemExit("failed " + url)

lst = os.path.join(OUT, "list.json")
if os.path.exists(lst):
    vendors = json.load(open(lst))
else:
    vendors, off = [], 0
    while True:
        d = get("https://foreverdb.net/api/v1/vendors?limit=100&offset=%d" % off)
        vendors += d["data"]
        if not d["meta"].get("next"):
            break
        off += 100
        time.sleep(2.2)
    json.dump(vendors, open(lst, "w"), ensure_ascii=False)
print("vendors", len(vendors))

# Only vendors that can sell crafting supplies (vials, spices, thread, flux, dyes, ...)
WORDS = ("suppl", "goods", "trade", "reagent", "innkeeper", "food", "drink", "baker", "cook",
         "butcher", "fish", "bartender", "barmaid", "provision", "junior", "alchem", "herb")
pick = [v for v in vendors if not v.get("title") or
        any(w in v["title"].lower() for w in WORDS)]
print("details to fetch", len(pick))
for i, v in enumerate(pick):
    path = os.path.join(OUT, "%d.json" % v["id"])
    if os.path.exists(path):
        continue
    d = get("https://foreverdb.net/api/v1/vendors/%d" % v["id"])
    json.dump(d["data"], open(path, "w"), ensure_ascii=False)
    if i % 50 == 0:
        print(i, v["name"], flush=True)
    time.sleep(2.1)
print("done")
