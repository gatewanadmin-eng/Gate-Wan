#!/usr/bin/env python3
"""Builds assets/languages.json for Gate Wan.

Sources:
- Official languages per country: curated table below (national constitutions
  and official government lists). Needs owner review before "supported" claims.
- Native names, default script and text direction: Unicode CLDR JSON
  (https://github.com/unicode-org/cldr-json).
- OPUS-MT (Marian) model coverage: directory list of Helsinki-NLP/OPUS-MT-train
  (models/<source>-<target>), fetched with a sparse git clone when available.
- ML Kit is intentionally not used (proprietary; replaced by pair models).

Usage:
  python3 tools/build_languages.py [--opus-mt-train <path-to-clone>] [--out assets/languages.json]
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor

CLDR_BASE = "https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json"
EXPECTED_OPUS_MT_LICENSE = "CC-BY-4.0"

# Official languages per country (ISO 3166-1 alpha-2 -> BCP-47 language tags).
# Primary official languages; regional/secondary official languages are included
# where the constitution or national law names them.
COUNTRY_LANGUAGES: dict[str, list[str]] = {
    "AF": ["fa", "ps"], "AL": ["sq"], "DZ": ["ar", "kab"], "AD": ["ca"], "AO": ["pt"],
    "AG": ["en"], "AR": ["es"], "AM": ["hy"], "AU": ["en"], "AT": ["de"], "AZ": ["az"],
    "BS": ["en"], "BH": ["ar"], "BD": ["bn"], "BB": ["en"], "BY": ["be", "ru"],
    "BE": ["nl", "fr", "de"], "BZ": ["en", "es"], "BJ": ["fr"], "BT": ["dz"],
    "BO": ["es", "ay", "qu", "gn"], "BA": ["bs", "hr", "sr"], "BW": ["en", "tn"],
    "BR": ["pt"], "BN": ["ms"], "BG": ["bg"], "BF": ["fr"], "BI": ["fr", "rn"],
    "CV": ["pt"], "KH": ["km"], "CM": ["fr", "en"], "CA": ["en", "fr"], "CF": ["fr", "sg"],
    "TD": ["fr", "ar"], "CL": ["es"], "CN": ["zh"], "CO": ["es"], "KM": ["ar", "fr"],
    "CG": ["fr", "ln"], "CD": ["fr", "ln", "kg", "lu", "sw"], "CR": ["es"], "CI": ["fr"],
    "HR": ["hr"], "CU": ["es"], "CY": ["el", "tr"], "CZ": ["cs"], "DK": ["da"],
    "DJ": ["fr", "ar"], "DM": ["en"], "DO": ["es"], "EC": ["es"], "EG": ["ar"],
    "SV": ["es"], "GQ": ["es", "fr", "pt"], "ER": ["ti", "ar", "en"], "EE": ["et"],
    "SZ": ["en", "ss"], "ET": ["am", "om", "so", "ti"], "FJ": ["en", "fj", "hi"],
    "FI": ["fi", "sv"], "FR": ["fr"], "GA": ["fr"], "GM": ["en"], "GE": ["ka"],
    "DE": ["de"], "GH": ["en"], "GR": ["el"], "GD": ["en"], "GT": ["es"], "GN": ["fr"],
    "GW": ["pt"], "GY": ["en"], "HT": ["fr", "ht"], "HN": ["es"], "HU": ["hu"],
    "IS": ["is"], "IN": ["hi", "en"], "ID": ["id"], "IR": ["fa"], "IQ": ["ar", "ku"],
    "IE": ["en", "ga"], "IL": ["he", "ar"], "IT": ["it"], "JM": ["en"], "JP": ["ja"],
    "JO": ["ar"], "KZ": ["kk", "ru"], "KE": ["en", "sw"], "KI": ["en", "gil"],
    "KP": ["ko"], "KR": ["ko"], "KW": ["ar"], "KG": ["ky", "ru"], "LA": ["lo"],
    "LV": ["lv"], "LB": ["ar"], "LS": ["en", "st"], "LR": ["en"], "LY": ["ar"],
    "LI": ["de"], "LT": ["lt"], "LU": ["fr", "de", "lb"], "MG": ["mg", "fr"],
    "MW": ["en", "ny"], "MY": ["ms"], "MV": ["dv"], "ML": ["fr"], "MT": ["mt", "en"],
    "MH": ["en", "mh"], "MR": ["ar"], "MU": ["en", "fr"], "MX": ["es"], "FM": ["en"],
    "MD": ["ro"], "MC": ["fr"], "MN": ["mn"], "ME": ["sr"], "MA": ["ar", "zgh"],
    "MZ": ["pt"], "MM": ["my"], "NA": ["en"], "NR": ["en", "na"], "NP": ["ne"],
    "NL": ["nl"], "NZ": ["en", "mi"], "NI": ["es"], "NE": ["fr"], "NG": ["en"],
    "MK": ["mk"], "NO": ["nb", "nn"], "OM": ["ar"], "PK": ["ur", "en"], "PW": ["en"],
    "PS": ["ar"], "PA": ["es"], "PG": ["en", "tpi"], "PY": ["es", "gn"],
    "PE": ["es", "qu", "ay"], "PH": ["fil", "en"], "PL": ["pl"], "PT": ["pt"],
    "QA": ["ar"], "RO": ["ro"], "RU": ["ru"], "RW": ["rw", "en", "fr"], "KN": ["en"],
    "LC": ["en"], "VC": ["en"], "WS": ["sm", "en"], "SM": ["it"], "ST": ["pt"],
    "SA": ["ar"], "SN": ["fr", "wo"], "RS": ["sr"], "SC": ["en", "fr"], "SL": ["en"],
    "SG": ["en", "ms", "zh", "ta"], "SK": ["sk"], "SI": ["sl"], "SB": ["en"],
    "SO": ["so", "ar"], "ZA": ["en", "af", "zu", "xh", "nso", "tn", "st", "ts", "ss", "ve", "nr"],
    "SS": ["en"], "ES": ["es"], "LK": ["si", "ta"], "SD": ["ar", "en"], "SR": ["nl"],
    "SE": ["sv"], "CH": ["de", "fr", "it", "rm"], "SY": ["ar"], "TJ": ["tg", "ru"],
    "TZ": ["sw", "en"], "TH": ["th"], "TL": ["tet", "pt"], "TG": ["fr"], "TO": ["to", "en"],
    "TT": ["en"], "TN": ["ar"], "TR": ["tr"], "TM": ["tk"], "TV": ["en"], "UG": ["en", "sw"],
    "UA": ["uk"], "AE": ["ar"], "GB": ["en"], "US": ["en"], "UY": ["es"], "UZ": ["uz"],
    "VU": ["bi", "en", "fr"], "VA": ["it", "la"], "VE": ["es"], "VN": ["vi"], "YE": ["ar"],
    "ZM": ["en"], "ZW": ["en", "sn", "nd", "seh", "ny", "ve", "tn", "st", "ts", "xh", "nr"],
    # Territories with their own official languages:
    "HK": ["zh", "en"], "MO": ["zh", "pt"], "PR": ["es", "en"], "GL": ["kl"], "FO": ["fo"],
    "GI": ["en"], "BM": ["en"], "KY": ["en"], "TW": ["zh"], "EH": ["ar", "es"], "XK": ["sq", "sr"],
}

RTL_SCRIPTS = {"Arab", "Hebr", "Syrc", "Thaa", "Nkoo", "Adlm", "Mend", "Rohg", "Yezi", "Samr", "Mand", "Merc", "Mero", "Sarb", "Narb", "Phnx", "Armi", "Palm", "Hatr", "Lydi", "Sogd", "Sogo", "Elym", "Chrs", "Ougr", "Khar"}


def fetch_json(url: str, timeout: int = 30):
    req = urllib.request.Request(url, headers={"User-Agent": "gatewan-build-languages/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))


def cldr_locale_file(locale: str, name: str, cache_dir: str):
    safe = locale.replace("/", "_")
    path = os.path.join(cache_dir, f"{safe}.{name}.json")
    if os.path.exists(path):
        try:
            with open(path, encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            pass
    url = f"{CLDR_BASE}/cldr-localenames-full/main/{locale}/{name}.json"
    try:
        data = fetch_json(url)
    except Exception:
        return None
    os.makedirs(cache_dir, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f)
    return data


def load_opus_mt_pairs(clone_dir: str | None) -> set[str]:
    """Returns pair dirs like 'en-fr' from Helsinki-NLP/OPUS-MT-train/models."""
    if clone_dir and os.path.isdir(clone_dir):
        import subprocess
        out = subprocess.run(
            ["git", "-C", clone_dir, "ls-tree", "--name-only", "HEAD:models"],
            capture_output=True, text=True, check=False,
        )
        pairs = {line.strip().removeprefix("models/").rstrip("/") for line in out.stdout.splitlines() if line.strip()}
        return pairs
    return set()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--opus-mt-train", default=None, help="Path to Helsinki-NLP/OPUS-MT-train clone")
    ap.add_argument("--out", default="assets/languages.json")
    ap.add_argument("--cache", default="/tmp/gw_cldr_cache")
    args = ap.parse_args()

    pairs_raw = load_opus_mt_pairs(args.opus_mt_train)
    # Pair directory names look like "en-fr" or "en-mul" (multilingual target).
    direct_pairs: set[tuple[str, str]] = set()
    for p in pairs_raw:
        parts = p.split("-")
        if len(parts) == 2 and all(re.fullmatch(r"[a-z]{2,3}", x) for x in parts):
            direct_pairs.add((parts[0], parts[1]))

    languages = sorted({lang for langs in COUNTRY_LANGUAGES.values() for lang in langs})
    script_meta = fetch_json(f"{CLDR_BASE}/cldr-core/scriptMetadata.json")
    likely = fetch_json(f"{CLDR_BASE}/cldr-core/supplemental/likelySubtags.json")
    scripts = script_meta["scriptMetadata"]
    likely_map = likely["supplemental"]["likelySubtags"]
    en_names = None
    en_file = cldr_locale_file("en", "languages", args.cache)
    if en_file:
        en_names = en_file["main"]["en"]["localeDisplayNames"]["languages"]

    def native_name(lang: str) -> str | None:
        data = cldr_locale_file(lang, "languages", args.cache)
        if not data:
            return None
        try:
            names = data["main"][lang]["localeDisplayNames"]["languages"]
            return names.get(lang)
        except Exception:
            return None

    with ThreadPoolExecutor(max_workers=8) as ex:
        native_names = dict(zip(languages, ex.map(native_name, languages)))

    entries = []
    for lang in languages:
        tag = likely_map.get(lang)
        if tag is None:
            # Match by language prefix (e.g. "nb" -> "nb_Latn_NO").
            candidates = [v for k, v in likely_map.items() if k == lang]
            tag = candidates[0] if candidates else None
        script = tag.split("_")[1] if tag and len(tag.split("_")) > 1 else None
        rtl = bool(script and (script in RTL_SCRIPTS or scripts.get(script, {}).get("rtl")))
        name = native_names.get(lang) or (en_names or {}).get(lang) or lang
        countries = sorted([c for c, ls in COUNTRY_LANGUAGES.items() if lang in ls])
        entries.append({
            "bcp47": lang,
            "name_native": name,
            "name_en": (en_names or {}).get(lang, lang),
            "direction": "rtl" if rtl else "ltr",
            "script": script,
            "countries": countries,
            "engines": {
                "opus_mt": {
                    "to_lang": lang == "en" or ("en", lang) in direct_pairs,
                    "from_lang": lang == "en" or (lang, "en") in direct_pairs,
                    "pivot": "en",
                }
            },
        })

    covered_both = [e["bcp47"] for e in entries if e["bcp47"] == "en" or (e["engines"]["opus_mt"]["to_lang"] and e["engines"]["opus_mt"]["from_lang"])]
    covered_one = [e["bcp47"] for e in entries if e["bcp47"] != "en" and (e["engines"]["opus_mt"]["to_lang"] or e["engines"]["opus_mt"]["from_lang"]) and e["bcp47"] not in covered_both]
    uncovered = [e["bcp47"] for e in entries if e["bcp47"] != "en" and not e["engines"]["opus_mt"]["to_lang"] and not e["engines"]["opus_mt"]["from_lang"]]

    out = {
        "schema": 1,
        "ui": {
            "supported": ["en", "fa"],
            "fallback": "en",
            "note": "Only languages with a complete reviewed ARB file are UI-supported. Others fall back to English.",
        },
        "engines": {
            "opus_mt": {
                "name": "OPUS-MT (Marian, candle, CPU)",
                "license": EXPECTED_OPUS_MT_LICENSE,
                "note": "Coverage is computed from Helsinki-NLP/OPUS-MT-train model directory pairs that directly involve English. Pair weights are hosted separately in GitHub Releases.",
            }
        },
        "countries": COUNTRY_LANGUAGES,
        "languages": entries,
        "coverage": {
            "total_languages": len(entries),
            "opus_mt": {
                "both_directions": covered_both,
                "one_direction": covered_one,
                "uncovered": uncovered,
            },
        },
        "sources": [
            "Unicode CLDR JSON: native names, likely subtags, script direction",
            "Helsinki-NLP/OPUS-MT-train model directory: direct pair availability",
            "Official language table: curated from national constitutions and official lists (needs review)",
        ],
    }
    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"languages: {len(entries)}; countries: {len(COUNTRY_LANGUAGES)}; opus pairs: {len(direct_pairs)}")
    print(f"opus_mt both: {len(covered_both)}; one-way: {len(covered_one)}; uncovered: {len(uncovered)}")
    print("uncovered:", ", ".join(uncovered))
    return 0


if __name__ == "__main__":
    sys.exit(main())
