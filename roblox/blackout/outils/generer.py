# textes.txt + clips.json + identifiants audio -> src/shared/Textes.luau       python generer.py SORTIE_DES_VOIX
import sys, json, os
from voix import lire, LANGUES, ICI
q = lambda t: '"' + t.replace('"', '\\"') + '"'
clips = json.load(open(sys.argv[1] + '/clips.json', encoding='utf8'))
ids = json.load(open(ICI + '/audio.json'))
o = ['-- FICHIER PRODUIT PAR outils/generer.py : modifier outils/textes.txt, pas celui-ci.', 'local Textes = {}', '', '-- Un enregistrement par langue ; chaque réplique y occupe un passage { début, fin } en secondes', 'Textes.Audio = { ' + ', '.join(f'{l} = {ids.get(l, 0)}' for l in LANGUES) + ' }', 'Textes.Clips = {']
for l in LANGUES:
    o.append(f'\t{l} = {{')
    o += [f'\t\t[{q(k)}] = {{ {a}, {b} }},' for k, (a, b) in clips[l].items() if k.split('|', 1)[1] in {p[1] for p in lire()}]
    o.append('\t},')
o += ['}', '', '-- [français] = { anglais, allemand, espagnol }', 'Textes.Mots = {']
o += [f'\t[{q(p[1])}] = {{ {q(p[2])}, {q(p[3])}, {q(p[4])} }},' for p in lire()]
ordre = list(dict.fromkeys(k for k in clips['fr'] if k.split('|', 1)[1] in {p[1] for p in lire()}))
o += ['}', '', "-- Répliques dans l'ordre de l'histoire", 'Textes.Repliques = {'] + [f'\t{q(k)},' for k in ordre]
o += ['}', '', 'return Textes', '']
open(ICI + '/../src/shared/Textes.luau', 'w', encoding='utf8').write('\n'.join(o))
