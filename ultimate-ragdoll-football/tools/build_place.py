#!/usr/bin/env python3
"""
Construit la livraison complète du jeu, entièrement automatiquement :

  1. contrôles du code      : StyLua (syntaxe Luau) + tests automatiques (si les outils sont présents)
  2. fichier de jeu         : Rojo (outil officiel) → dist/FootballUltimate.rbxl (+ .rbxlx de secours)
  3. vérification           : Lune relit les deux fichiers générés (tools/verify_place.luau)
  4. dossier de livraison   : dist/FootballUltimate/ + dist/FootballUltimate.zip
       FootballUltimate.rbxl    → à ouvrir dans Roblox Studio (double-clic)
       FootballUltimate.rbxlx   → même jeu au format texte (secours)
       Scripts/                        → tous les scripts lisibles, rangés comme dans Studio
       INSTALLATION.md, Publication/   → guides

Prérequis (déjà installés dans l'environnement de développement) :
  rojo 7.8.1 et lune 0.11.2 (cargo install rojo --version 7.8.1 --locked ; cargo install lune --version 0.11.2 --locked)
Facultatifs : stylua (contrôle de format), luau-test-runner (tools/luau-test-runner).

Usage : python3 tools/build_place.py
"""

import json
import os
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DIST = ROOT / "dist"
PACKAGE = DIST / "FootballUltimate"
PLACE_BINARY = DIST / "FootballUltimate.rbxl"
PLACE_XML = DIST / "FootballUltimate.rbxlx"

CARGO_BIN = Path.home() / ".cargo" / "bin"


def find_tool(name, extra=()):
    """Cherche un outil dans le PATH, ~/.cargo/bin ou des emplacements supplémentaires."""
    found = shutil.which(name)
    if found:
        return found
    for candidate in [CARGO_BIN / name, *map(Path, extra)]:
        if candidate.exists():
            return str(candidate)
    return None


def run(step, command):
    print(f"\n== {step}\n$ {' '.join(command)}")
    result = subprocess.run(command, cwd=ROOT, text=True, capture_output=True)
    output = (result.stdout + result.stderr).strip()
    if output:
        print(output)
    if result.returncode != 0:
        sys.exit(f"ÉCHEC : {step}")
    return output


def check_code():
    stylua = os.environ.get("STYLUA") or find_tool("stylua")
    if stylua:
        run("Syntaxe Luau (StyLua)", [stylua, "--check", "src"])
    else:
        print("\n(StyLua absent : contrôle de format ignoré)")
    runner = os.environ.get("LUAU_TEST_RUNNER") or find_tool("luau-test-runner")
    if runner:
        run("Tests automatiques", [runner, "tests/run_tests.luau"])
    else:
        print("(luau-test-runner absent : tests ignorés)")


def build_places():
    rojo = find_tool("rojo")
    lune = find_tool("lune")
    if not rojo or not lune:
        sys.exit("Rojo et Lune sont nécessaires : cargo install rojo --version 7.8.1 --locked ; cargo install lune --version 0.11.2 --locked")
    DIST.mkdir(exist_ok=True)
    run("Noms Roblox utilisés (Lune)", [lune, "run", "tools/check_api.luau"])
    run("Version de Rojo", [rojo, "--version"])
    run("Fichier de jeu binaire (.rbxl)", [rojo, "build", "default.project.json", "--output", str(PLACE_BINARY)])
    run("Fichier de jeu texte (.rbxlx)", [rojo, "build", "default.project.json", "--output", str(PLACE_XML)])
    run("Vérification du .rbxl (Lune)", [lune, "run", "tools/verify_place.luau", str(PLACE_BINARY)])
    run("Vérification du .rbxlx (Lune)", [lune, "run", "tools/verify_place.luau", str(PLACE_XML)])


SCRIPT_TYPES = [(".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")]

# Dossier src → emplacement dans l'Explorer de Studio (comme default.project.json)
ROOTS = [
    ("ReplicatedStorage/Modules", "ReplicatedStorage/Modules (Folder)"),
    ("ServerScriptService", "ServerScriptService"),
    ("StarterPlayer/StarterPlayerScripts", "StarterPlayer/StarterPlayerScripts"),
    ("StarterPlayer/StarterCharacterScripts", "StarterPlayer/StarterCharacterScripts"),
    ("StarterGui", "StarterGui"),
]


def export_scripts(source_dir, target_dir):
    """Copie lisible des scripts : 'Main (Script).lua', dossiers ScreenGui annotés."""
    count = 0
    for entry in sorted(source_dir.iterdir()):
        if entry.is_dir():
            meta = entry / "init.meta.json"
            label = entry.name
            if meta.exists():
                label = f"{entry.name} ({json.loads(meta.read_text(encoding='utf-8'))['className']})"
            count += export_scripts(entry, target_dir / label)
            continue
        for suffix, class_name in SCRIPT_TYPES:
            if entry.name.endswith(suffix):
                target = target_dir / f"{entry.name[: -len(suffix)]} ({class_name}).lua"
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(entry, target)
                count += 1
                break
    return count


def package():
    if PACKAGE.exists():
        shutil.rmtree(PACKAGE)
    PACKAGE.mkdir(parents=True)
    shutil.copy(PLACE_BINARY, PACKAGE / PLACE_BINARY.name)
    shutil.copy(PLACE_XML, PACKAGE / PLACE_XML.name)
    count = 0
    for source, label in ROOTS:
        count += export_scripts(SRC / source, PACKAGE / "Scripts" / label)
    shutil.copy(ROOT / "INSTALLATION.md", PACKAGE / "INSTALLATION.md")
    shutil.copytree(ROOT / "publication", PACKAGE / "Publication", ignore=shutil.ignore_patterns("*.mp4"))
    shutil.copytree(ROOT / "audio", PACKAGE / "Sons")

    zip_path = DIST / "FootballUltimate.zip"
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as archive:
        for file in sorted(PACKAGE.rglob("*")):
            if file.is_file():
                archive.write(file, file.relative_to(DIST))
    print(f"\n== Livraison\n{count} scripts exportés\nOK : {PACKAGE}\nOK : {zip_path}")


def main():
    check_code()
    build_places()
    package()


if __name__ == "__main__":
    main()
