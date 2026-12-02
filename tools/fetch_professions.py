"""Downloads the profession data from the ForeverDB API into tools/raw/.
The Plugin key is read from tools/foreverdb_key.txt, which is never committed
(see .gitignore). Then run:
    python3 tools/fetch_professions.py
    python3 tools/build_trainers.py tools/raw TrainerData.lua
"""
import json, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
KEY = open(os.path.join(HERE, "foreverdb_key.txt")).read().strip()
RAW = os.path.join(HERE, "raw")
SLUGS = ["alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
         "herbalism", "mining", "skinning", "cooking", "first-aid", "fishing"]
os.makedirs(RAW, exist_ok=True)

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

for slug in SLUGS:
    off, recipes, head = 0, [], None
    while True:
        d = get("https://foreverdb.net/api/v1/professions/%s?limit=100&offset=%d" % (slug, off))
        if head is None:
            head = {k: v for k, v in d["data"].items() if k != "recipes"}
            head["meta"] = d["meta"]
        recipes += d["data"]["recipes"]
        if not d["meta"].get("next"):
            break
        off += 100
        time.sleep(2.2)  # free tier: 30 requests a minute
    head["recipes"] = recipes
    json.dump(head, open(os.path.join(RAW, slug + ".json"), "w"), ensure_ascii=False)
    print(slug, len(recipes))
    time.sleep(2.2)
