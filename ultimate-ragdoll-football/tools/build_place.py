#!/usr/bin/env python3
"""
Construit le dossier de livraison Roblox Studio à partir de src/ :

  dist/UltimateRagdollFootball/
    UltimateRagdollFootball.rbxlx   → place complète à ouvrir dans Studio (Fichier > Ouvrir)
    Scripts/                        → tous les scripts, rangés comme dans l'Explorer de Studio
    INSTALLATION.md                 → guide pas à pas
    Publication/                    → kit de publication (guide, icône, vignette)
  dist/UltimateRagdollFootball.zip

Conventions (identiques à Rojo) :
  Nom.server.luau → Script      Nom.client.luau → LocalScript      Nom.luau → ModuleScript
  dossier + init.meta.json {"className": ...} → instance de cette classe, sinon Folder

Usage : python3 tools/build_place.py
"""

import json
import shutil
import uuid
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
DIST = ROOT / "dist"
PACKAGE = DIST / "UltimateRagdollFootball"

# Valeurs numériques des enums utilisées dans les propriétés
# Propriétés enum passées directement en valeur numérique
TOKEN_PROPS = {"Technology"}

ENUM_TOKENS = {
    "ZIndexBehavior": {"Global": 0, "Sibling": 1},
}


def ref():
    return "RBX" + uuid.uuid4().hex.upper()


def cdata(text):
    if "]]>" in text:
        raise ValueError("Le code source contient ']]>' : incompatible CDATA")
    return "<![CDATA[" + text + "]]>"


def prop_xml(name, value):
    if isinstance(value, bool):
        return f'<bool name="{name}">{"true" if value else "false"}</bool>'
    if isinstance(value, str) and name in ENUM_TOKENS:
        return f'<token name="{name}">{ENUM_TOKENS[name][value]}</token>'
    if isinstance(value, int) and name in TOKEN_PROPS:
        return f'<token name="{name}">{value}</token>'
    if isinstance(value, int):
        return f'<int name="{name}">{value}</int>'
    if isinstance(value, str):
        return f'<string name="{name}">{escape(value)}</string>'
    raise TypeError(f"Propriété non gérée : {name}={value!r}")


class Item:
    def __init__(self, class_name, name, props=None, source=None):
        self.class_name = class_name
        self.name = name
        self.props = props or {}
        self.source = source
        self.children = []

    def add(self, child):
        self.children.append(child)
        return child

    def to_xml(self, indent=1):
        pad = "\t" * indent
        lines = [f'{pad}<Item class="{self.class_name}" referent="{ref()}">', f"{pad}\t<Properties>"]
        lines.append(f'{pad}\t\t<string name="Name">{escape(self.name)}</string>')
        for key, value in self.props.items():
            lines.append(f"{pad}\t\t{prop_xml(key, value)}")
        if self.source is not None:
            lines.append(f'{pad}\t\t<ProtectedString name="Source">{cdata(self.source)}</ProtectedString>')
        lines.append(f"{pad}\t</Properties>")
        for child in self.children:
            lines.append(child.to_xml(indent + 1))
        lines.append(f"{pad}</Item>")
        return "\n".join(lines)


def script_item(path):
    name = path.name
    source = path.read_text(encoding="utf-8")
    if name.endswith(".server.luau"):
        return Item("Script", name[: -len(".server.luau")], source=source)
    if name.endswith(".client.luau"):
        return Item("LocalScript", name[: -len(".client.luau")], source=source)
    return Item("ModuleScript", name[: -len(".luau")], source=source)


def fill_from_dir(parent, directory):
    for entry in sorted(directory.iterdir()):
        if entry.is_dir():
            meta_file = entry / "init.meta.json"
            if meta_file.exists():
                meta = json.loads(meta_file.read_text(encoding="utf-8"))
                child = Item(meta.get("className", "Folder"), entry.name, meta.get("properties", {}))
            else:
                child = Item("Folder", entry.name)
            parent.add(child)
            fill_from_dir(child, entry)
        elif entry.suffix == ".luau":
            parent.add(script_item(entry))


def build_tree():
    services = []

    workspace = Item("Workspace", "Workspace")
    services.append(workspace)

    lighting = Item("Lighting", "Lighting", {"Technology": 4})  # 4 = Future
    services.append(lighting)

    replicated = Item("ReplicatedStorage", "ReplicatedStorage")
    fill_from_dir(replicated, SRC / "ReplicatedStorage")
    services.append(replicated)

    server = Item("ServerScriptService", "ServerScriptService")
    fill_from_dir(server, SRC / "ServerScriptService")
    services.append(server)

    starter_player = Item("StarterPlayer", "StarterPlayer", {"EnableMouseLockOption": False})
    player_scripts = starter_player.add(Item("StarterPlayerScripts", "StarterPlayerScripts"))
    fill_from_dir(player_scripts, SRC / "StarterPlayer" / "StarterPlayerScripts")
    starter_player.add(Item("StarterCharacterScripts", "StarterCharacterScripts"))
    services.append(starter_player)

    starter_gui = Item("StarterGui", "StarterGui")
    fill_from_dir(starter_gui, SRC / "StarterGui")
    services.append(starter_gui)

    services.append(Item("Teams", "Teams"))
    return services


def write_place(path):
    services = build_tree()
    body = "\n".join(s.to_xml() for s in services)
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        '\t<Meta name="ExplicitAutoJoints">true</Meta>\n'
        f"{body}\n"
        "</roblox>\n"
    )
    path.write_text(xml, encoding="utf-8")
    return services


TYPE_LABEL = {"Script": "Script", "LocalScript": "LocalScript", "ModuleScript": "ModuleScript"}


def export_scripts(items, folder):
    """Copie chaque script avec son type dans le nom : 'Main (Script).lua'."""
    for item in items:
        if item.source is not None:
            target = folder / f"{item.name} ({TYPE_LABEL[item.class_name]}).lua"
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(item.source, encoding="utf-8")
        elif item.children:
            sub = folder / item.name
            if item.class_name not in ("Folder",) and item.class_name not in (
                "ReplicatedStorage",
                "ServerScriptService",
                "StarterPlayer",
                "StarterPlayerScripts",
                "StarterGui",
            ):
                sub = folder / f"{item.name} ({item.class_name})"
            export_scripts(item.children, sub)


def main():
    if PACKAGE.exists():
        shutil.rmtree(PACKAGE)
    PACKAGE.mkdir(parents=True)

    services = write_place(PACKAGE / "UltimateRagdollFootball.rbxlx")
    export_scripts(services, PACKAGE / "Scripts")
    shutil.copy(ROOT / "INSTALLATION.md", PACKAGE / "INSTALLATION.md")
    # Kit de publication (guide + icône + vignette)
    shutil.copytree(ROOT / "publication", PACKAGE / "Publication")

    zip_path = DIST / "UltimateRagdollFootball.zip"
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as archive:
        for file in sorted(PACKAGE.rglob("*")):
            if file.is_file():
                archive.write(file, file.relative_to(DIST))
    print(f"OK : {PACKAGE}\nOK : {zip_path}")


if __name__ == "__main__":
    main()
