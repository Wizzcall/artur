#!/usr/bin/env python3
"""Importe les fichiers du dossier Sons dans Roblox (Open Cloud, Assets API) et remplit SoundIds.luau.

  python3 tools/upload_sounds.py <numéro du compte Roblox> [--only Effets]

La clé n'est jamais écrite ici : l'environnement l'ajoute à la requête (en-tête x-api-key), ou ROBLOX_API_KEY.
Une ligne déjà remplie n'est jamais renvoyée ; une opération commencée est reprise (le nombre d'imports est limité).
"""
import json, os, re, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IDS = ROOT / "src/ReplicatedStorage/Modules/SoundIds.luau"
SOUNDS = ROOT / "dist/FootballUltimate/Sons"
API = os.environ.get("ROBLOX_API", "https://apis.roblox.com/assets/v1")
KEY = os.environ.get("ROBLOX_API_KEY", "injected-by-proxy")
PENDING = Path(os.environ.get("PENDING", ROOT / "build/sound_operations.json"))
IDS = Path(os.environ.get("SOUND_IDS", IDS))


def call(*args):
    out = subprocess.run(
        ["curl", "-sS", "-m", "90", "-w", "\n%{http_code}", "-H", f"x-api-key: {KEY}", *args],
        capture_output=True, text=True)
    body, _, code = out.stdout.rpartition("\n")
    if out.returncode or not code.startswith("2"):
        sys.exit(f"ARRÊT : Roblox a répondu {code or '-'} {body[:400]} {out.stderr[:300]}")
    return json.loads(body)


def main():
    user = sys.argv[1]
    if not user.isdigit():
        sys.exit("Le numéro du compte est un nombre")
    only = sys.argv[3] if "--only" in sys.argv else None
    pending = json.loads(PENDING.read_text()) if PENDING.exists() else {}
    names = re.findall(r'^\t(\w+) = "",', IDS.read_text(), re.M)
    for name in names:
        if only and name != only:
            continue
        if name not in pending:
            request = {
                "assetType": "Audio", "displayName": f"FU {name}", "description": "Football Ultimate",
                "creationContext": {"creator": {"userId": user}},
            }
            reply = call("-X", "POST", f"{API}/assets", "--form-string", "request=" + json.dumps(request),
                         "-F", f"fileContent=@{SOUNDS / (name + '.ogg')};type=audio/ogg")
            pending[name] = reply["path"]
            PENDING.parent.mkdir(exist_ok=True)
            PENDING.write_text(json.dumps(pending))
        for _ in range(20):
            state = call(f"{API}/{pending[name]}")
            if state.get("done"):
                break
            time.sleep(float(os.environ.get("WAIT", 3)))
        else:
            print(name, "encore en traitement : relancer plus tard")
            continue
        if "response" not in state:
            sys.exit(f"ARRÊT : {name} refusé : {json.dumps(state)[:400]}")
        asset = str(state["response"]["assetId"])
        text = IDS.read_text()
        IDS.write_text(text.replace(f'\t{name} = "",', f'\t{name} = "{asset}",', 1))
        moderation = state["response"].get("moderationResult", {}).get("moderationState", "?")
        print(name, asset, moderation)


main()
