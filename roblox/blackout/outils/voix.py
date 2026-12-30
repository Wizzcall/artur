# Enregistre toutes les répliques de textes.txt, dans les quatre langues, et range chaque langue dans un seul fichier audio.
#   python voix.py MODELES SORTIE [langue]     puis     python voix.py --assembler SORTIE
# Voix : Kokoro (Apache 2.0 ; voix française : données SIWIS, CC-BY) ; allemand : Piper kerstin et thorsten (CC0).
import sys, os, json, re, unicodedata
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, resample, fftconvolve
SR = 32000
LANGUES = ['fr', 'en', 'de', 'es']
ICI = os.path.dirname(os.path.abspath(__file__))
def lire():
    L = []
    for l in open(ICI + '/textes.txt', encoding='utf8'):
        l = l.rstrip('\n')
        if l and l[0] != '#':
            L.append(l.split('|'))
    return L
def repliques():
    R = []
    for p in lire():
        for q in p[0].split(',') if p[0] else []:
            tel = q.startswith('Tel:')
            R.append((q.replace('Tel:', ''), tel, p[1:]))
    return R
# qui : { langue : (voix, vitesse, hauteur) }
VOIX = {
    'Toi': {'fr': ('siwis_h', .95, .82), 'en': ('am_michael', .92, 1), 'de': ('thorsten-high', 1.0, 1), 'es': ('em_alex', .95, 1)},
    'Emma': {'fr': ('ff_siwis', .92, 1.22), 'en': ('af_bella', .9, 1.16), 'de': ('kerstin-low', .95, 1.2), 'es': ('ef_dora', .92, 1.2)},
    'Maissan': {'fr': ('siwis_m', .86, 1.13), 'en': ('af_sky', .88, 1.12), 'de': ('kerstin-low', .88, 1.1), 'es': ('dora_m', .86, 1.12)},
    'Mamie': {'fr': ('ff_siwis', .74, .92), 'en': ('bf_isabella', .78, .92), 'de': ('kerstin-low', .8, .9), 'es': ('ef_dora', .76, .92)},
    'La Veilleuse': {'fr': ('ff_siwis', .84, .84), 'en': ('bf_isabella', .74, .8), 'de': ('kerstin-low', .78, .78), 'es': ('ef_dora', .74, .8)},
}
ESPEAK = {'fr': 'fr-fr', 'en': 'en-us', 'de': 'de', 'es': 'es'}
MELANGES = {'siwis_h': ('ff_siwis', 'am_michael', .7), 'siwis_m': ('ff_siwis', 'af_sky', .75), 'dora_m': ('ef_dora', 'af_sky', .75)}
PRONONCE = {'fr': 'Maïssane', 'en': 'Mysahn', 'de': 'Maissan', 'es': 'Maisán'}
def dit(t, l):
    t = t.replace('\\n', ' ').replace('Maissan', PRONONCE[l])
    t = re.sub(r'^\s*\.\.\.\s*', '', t)
    t = re.sub(r'\s*\.\.\.\s*', '... ', t).replace(' ...', '...')
    t = re.sub('[«»"„“]', '', t)
    if l == 'fr': t = t.replace('23 h 47', 'vingt-trois heures quarante-sept')
    if l == 'en': t = t.replace('11:47 PM', 'eleven forty-seven P.M.').replace('PM..', 'PM.')
    if l == 'de': t = t.replace('23:47 Uhr', 'dreiundzwanzig Uhr siebenundvierzig')
    if l == 'es': t = t.replace('23:47', 'veintitrés cuarenta y siete')
    if t.isupper() or re.search('[A-ZÉÈ]{3}', t): t = re.sub('[A-ZÉÈÀÑ]{3,}', lambda m: m.group(0).lower(), t)
    return t.strip()

class Synthese:
    def __init__(s, d):
        import onnxruntime as ort
        s.ort, s.d, s.p = ort, d, {}
        from kokoro_onnx import Kokoro
        s.k = Kokoro(d + '/voix/kokoro-v1.0.onnx', d + '/voix/voices-v1.0.bin')
    def piper(s, nom, t, v):
        if nom not in s.p:
            f = f'{s.d}/dlvoix/de_DE-{nom}.onnx'
            s.p[nom] = (s.ort.InferenceSession(f, providers=['CPUExecutionProvider']), json.load(open(f + '.json')))
        m, c = s.p[nom]
        from phonemizer.backend import EspeakBackend
        if not hasattr(s, 'e'):
            s.k.tokenizer.phonemize('a', 'de')
            s.e = EspeakBackend('de', preserve_punctuation=True, with_stress=True)
        ph = s.e.phonemize([t.replace('...', ',')])[0].strip()
        M = c['phoneme_id_map']; ids = [1, 0]
        ph = unicodedata.normalize('NFD', ph) # Piper apprend « ç » en deux signes
        i = 0
        while i < len(ph):
            ch = ph[i:i + 2] if ph[i:i + 2] in M else ph[i]
            if ch in M: ids += M[ch] + [0]
            i += len(ch)
        ids.append(2)
        a = {'input': np.array([ids], np.int64), 'input_lengths': np.array([len(ids)], np.int64), 'scales': np.array([c['inference']['noise_scale'], 1 / v, c['inference']['noise_w']], np.float32)}
        return m.run(None, a)[0].squeeze(), c['audio']['sample_rate']
    def dire(s, voix, t, v, l):
        if voix.split('-')[0] in ('kerstin', 'thorsten'):
            return s.piper(voix, t, v)
        if voix in MELANGES:
            a, b, q = MELANGES[voix]
            voix = s.k.get_voice_style(a) * q + s.k.get_voice_style(b) * (1 - q)
        return s.k.create(t, voice=voix, speed=v, lang=ESPEAK[l])

def bande(x, a, b, o=2): return sosfilt(butter(o, [a, b], 'band', fs=SR, output='sos'), x)
def rogner(x):
    e = np.where(np.abs(x) > .012 * np.abs(x).max())[0]
    return x[max(0, e[0] - 500):e[-1] + 1800]
def salle(x, d, mouille, rng):
    n = int(d * SR); q = np.arange(n) / SR
    h = bande(rng.normal(0, 1, n) * np.exp(-6.9 * q / d), 250, 5200); h /= np.sqrt((h ** 2).sum())
    y = np.concatenate([x, np.zeros(int(n * .6))]); return y + mouille * fftconvolve(y, h)[:len(y)]
def niveau(x, cible):
    x = x / np.abs(x).max(); e = x[np.abs(x) > .02]
    x = x * cible / np.sqrt((e ** 2).mean())
    return np.tanh(x * 1.05) * .93
def habiller(x, qui, tel, rng):
    q = np.arange(len(x)) / SR
    env = np.sqrt(np.convolve(x ** 2, np.ones(700) / 700, 'same'))
    if tel:
        x = np.tanh(3.2 * bande(x, 350, 3300, 3) / np.abs(x).max()) * .6
        return niveau(x + bande(rng.normal(0, 1, len(x)), 500, 3000) * .012, .24)
    if qui == 'Toi':
        return niveau(x, .22)
    if qui in ('Emma', 'Maissan'): # voix d'enfant un peu lointaine
        x = x + bande(rng.normal(0, 1, len(x)), 2500, 9000) * env * .25
        return niveau(salle(x, 1.1, .32, rng), .21)
    if qui == 'Mamie': # vieille femme : tremblement et souffle
        x = x * (1 + .15 * np.sin(2 * np.pi * 5.4 * q + np.sin(q * 3))) + bande(rng.normal(0, 1, len(x)), 1400, 6500) * env * .4
        return niveau(salle(x, .9, .25, rng), .21)
    # La Veilleuse : la voix de Mamie, doublée une quinte et une octave plus bas, éraillée, qui respire
    n = len(x)
    def bas(r):
        y = resample(etirer(x, r), n) if r != 1 else x
        return y
    g = bas(.67) * .5 + bas(.5) * .5
    rale = np.maximum(0, np.sin(2 * np.pi * 31 * q + 2 * np.sin(q * 11))) ** 2
    y = x * 1.15 + g * (.4 + .7 * rale)
    y = np.tanh(2.2 * y / np.abs(y).max()) + bande(rng.normal(0, 1, n), 900, 6000) * env / env.max() * .16
    return niveau(salle(y, 1.2, .24, rng), .27)
def etirer(x, r): # raccourcit la durée d'un facteur r sans changer la hauteur (recouvrement calé), le rééchantillonnage qui suit la baisse
    t, pas = 1024, 256
    w = np.hanning(t); sortie = np.zeros(int((len(x) + 3 * t) * r) + 4 * t); poids = np.zeros_like(sortie)
    x = np.concatenate([x, np.zeros(3 * t)]); prec = 0
    for i in range(0, int(len(x) * r) - t, pas):
        a = int(i / r)
        if a + t + 320 >= len(x): break
        if i:
            ref = x[prec + pas:prec + pas + t]; b0 = max(0, a - 300)
            c = np.correlate(x[b0:a + 300 + t], ref, 'valid'); a = b0 + int(np.argmax(c))
        sortie[i:i + t] += x[a:a + t] * w; poids[i:i + t] += w; prec = a
        if prec + pas + t >= len(x): break
    return (sortie / np.maximum(poids, .1))[:max(1, int((len(x) - 3 * t) * r))]

if __name__ == '__main__':
    if sys.argv[1] == '--assembler':
        D = sys.argv[2]; clips = {}
        for l in LANGUES:
            morceaux, t, C = [np.zeros(int(.3 * SR))], .3, {}
            for i, (qui, tel, T) in enumerate(repliques()):
                x = sf.read(f'{D}/{l}/{i:03}.wav')[0]
                C[qui + '|' + T[0]] = (round(t, 3), round(t + len(x) / SR, 3))
                z = np.zeros(int(.35 * SR)); morceaux += [x, z]; t += (len(x) + len(z)) / SR
            sf.write(f'{D}/voix_{l}.wav', np.concatenate(morceaux), SR); clips[l] = C
            print(l, round(t, 1), 's')
        json.dump(clips, open(D + '/clips.json', 'w'), ensure_ascii=False)
    else:
        S = Synthese(sys.argv[1]); D = sys.argv[2]
        for l in sys.argv[3:] or LANGUES:
            os.makedirs(f'{D}/{l}', exist_ok=True)
            for i, (qui, tel, T) in enumerate(repliques()):
                f = f'{D}/{l}/{i:03}.wav'
                if os.path.exists(f): continue
                voix, v, h = VOIX[qui][l]
                x, sr = S.dire(voix, dit(T[LANGUES.index(l)], l), v, l)
                x = resample(np.asarray(x, float), int(len(x) * SR / sr))
                if h != 1: x = resample(etirer(x, h), int(len(x))) # change la hauteur sans toucher au débit
                x = habiller(rogner(x), qui, tel, np.random.default_rng(i))
                sf.write(f, x, SR)
        print('fini', sys.argv[3:])
