#!/usr/bin/env python3
"""Generates bundled CLDR language/country data for Gate Wan.

Sources (Unicode CLDR JSON, Unicode License v3):
- cldr-core/supplemental/territoryInfo.json
- cldr-core/supplemental/likelySubtags.json
- cldr-localenames-full/main/{en,fa}/languages.json
- cldr-localenames-full/main/{lang}/languages.json (native names)

The app only uses these generated files, so it works offline.
"""
import json
import os
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "data")
BASE = "https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json"
CACHE = "/tmp/gatewan_cldr_cache"
RTL_SCRIPTS = {"Arab", "Hebr", "Thaa", "Syrc", "Nkoo", "Adlm", "Mand", "Samr", "Mend", "Rohg", "Yezi"}
ALIASES = {
    "nb": "no", "nn": "no", "iw": "he", "in": "id", "ji": "yi", "jw": "jv",
    "mo": "ro", "sh": "sr", "fil": "tl", "zh_hant": "zh", "zh_hans": "zh",
    "pt_br": "pt", "pt_pt": "pt", "sr_latn": "sr", "az_arab": "az",
}


def fetch(url):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, url.replace("https://", "").replace("/", "__"))
    if not os.path.exists(path):
        req = urllib.request.Request(url, headers={"User-Agent": "gatewan-data-generator"})
        with urllib.request.urlopen(req, timeout=30) as r:
            data = r.read()
        with open(path, "wb") as f:
            f.write(data)
    with open(path, "rb") as f:
        return json.loads(f.read().decode("utf-8"))


def base_code(code):
    c = code.replace("-", "_")
    low = c.lower()
    if low in ALIASES:
        return ALIASES[low]
    return low.split("_")[0]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    territory = fetch(f"{BASE}/cldr-core/supplemental/territoryInfo.json")["supplemental"]["territoryInfo"]
    likely = fetch(f"{BASE}/cldr-core/supplemental/likelySubtags.json")["supplemental"]["likelySubtags"]
    en_names = fetch(f"{BASE}/cldr-localenames-full/main/en/languages.json")["main"]["en"]["localeDisplayNames"]["languages"]
    fa_names = fetch(f"{BASE}/cldr-localenames-full/main/fa/languages.json")["main"]["fa"]["localeDisplayNames"]["languages"]

    codes = sorted({k for k in en_names if k.isalpha() and 2 <= len(k) <= 3 and k.islower()})

    def native_name(code):
        try:
            d = fetch(f"{BASE}/cldr-localenames-full/main/{code}/languages.json")
            return d["main"][code]["localeDisplayNames"]["languages"].get(code)
        except Exception:
            return None

    with ThreadPoolExecutor(max_workers=12) as ex:
        natives = list(ex.map(native_name, codes))

    languages = {}
    for code, native in zip(codes, natives):
        likely_tag = likely.get(code) or likely.get(code.split("_")[0])
        script = likely_tag.split("-")[1] if likely_tag and "-" in likely_tag else "Latn"
        rtl = script in RTL_SCRIPTS
        languages[code] = {
            "code": code,
            "en": en_names[code],
            "fa": fa_names.get(code, en_names[code]),
            "native": native or en_names[code],
            "script": script,
            "rtl": rtl,
        }

    job = json.load(open(os.path.join(ROOT, "Gate Wan", "gatewan_job.json"), encoding="utf-8"))
    countries = []
    for c in job.get("countries", []):
        iso2 = c["iso2"]
        info = territory.get(iso2, {})
        lang_pop = info.get("languagePopulation", {})
        official = [k for k, v in lang_pop.items() if v.get("_officialStatus") == "official"]
        rule = "official"
        if not official:
            official = [k for k, v in lang_pop.items() if v.get("_officialStatus") == "de_facto_official"]
            rule = "de_facto_official"
        if not official:
            official = [k for k, v in lang_pop.items() if v.get("_officialStatus") == "official_regional"]
            rule = "official_regional"
        official_bases = []
        for code in official:
            b = base_code(code)
            if b not in official_bases:
                official_bases.append(b)
        i18n = c.get("i18n", {})
        countries.append({
            "iso2": iso2,
            "en": i18n.get("en", {}).get("name") or iso2,
            "fa": i18n.get("fa", {}).get("name") or iso2,
            "flag": "".join(chr(0x1F1E6 + ord(ch) - ord("A")) for ch in iso2) if len(iso2) == 2 else "",
            "officialLanguages": official_bases,
            "officialRule": rule,
        })

    with open(os.path.join(OUT_DIR, "languages.json"), "w", encoding="utf-8") as f:
        json.dump({"source": "Unicode CLDR (Unicode License v3)", "languages": list(languages.values())}, f, ensure_ascii=False, separators=(",", ":"))
    with open(os.path.join(OUT_DIR, "countries_languages.json"), "w", encoding="utf-8") as f:
        json.dump({
            "source": "Unicode CLDR territoryInfo/likelySubtags + Gate Wan country dataset",
            "note": "Official languages: CLDR official; if none, de_facto_official; if none, official_regional. Regional-only languages are excluded when a national official/de-facto language exists.",
            "languages": languages,
            "countries": countries,
        }, f, ensure_ascii=False, separators=(",", ":"))
    print("languages:", len(languages), "countries:", len(countries))
    for iso in ["IR", "US", "GB", "DE", "CN", "IN", "AF", "CH", "SA"]:
        c = next(x for x in countries if x["iso2"] == iso)
        print(iso, c["officialLanguages"], c["officialRule"])
    print("sizes:", os.path.getsize(os.path.join(OUT_DIR, "languages.json")), os.path.getsize(os.path.join(OUT_DIR, "countries_languages.json")))


if __name__ == "__main__":
    main()
