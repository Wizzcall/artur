#!/usr/bin/env python3
"""Bande-annonce (16:9) et Short (9:16) de Don't Trust The Copy.

  python3 trailer/make.py --rushes DOSSIER --out DOSSIER [--stills DOSSIER] [--only long|short] [--lang fr|en]

Chaque plan cherche ses images dans rushes/plans.json : { "couloir": ["prologue.mp4", 3.5] } (fichier, seconde de départ),
ou, avec un troisième élément, le volume du son du jeu : ["poursuite.mp4", 0, 0.8]. Sans rush, une image provisoire le remplace.
La musique et les chocs sont fabriqués ici, à partir de rien : aucun droit à payer, aucune réclamation possible sur eux.
"""
import argparse, json, os, subprocess, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FPS, SR = 60, 48000
INTER = "/usr/share/fonts"

# plan, durée, image provisoire, son, texte (fr, en), style : card = écran noir, big = au centre, low = bas de l'image
LONG = [
    ("reveil", 1.9, "f_win1", "hit", ("Tu te réveilles.", "You wake up."), "low"),
    ("couloir", 4.0, "f_win1", "tick", ("Il y a quelqu'un au bout du couloir.", "There is someone down the hall."), "low"),
    ("visage", 2.3, "f_lose1", "hit", ("Il a ton visage.", "It has your face."), "low"),
    ("carte1", 1.5, None, "boom", ("12 joueurs.", "12 players."), "card"),
    ("chalet", 1.5, "rv1", "", None, ""),
    ("ecole", 1.3, "rm3", "tick", None, ""),
    ("hopital", 1.3, "rm4", "tick", None, ""),
    ("carte2", 1.4, None, "boom", ("Une coupure.", "One blackout."), "card"),
    ("coupure", 2.0, "a_cab2", "off", None, ""),
    ("carte3", 2.3, None, "boom", ("Et l'un de vous n'est plus humain.", "And one of you is no longer human."), "card"),
    ("transfo1", 1.5, "v_mirror2", "riser", None, ""),
    ("transfo2", 1.5, "v_mirror4", "hit", None, ""),
    ("rode", 1.8, "f_prowl_look", "steps", None, ""),
    ("poursuite", 1.6, "f_prowl_chase", "run", None, ""),
    ("fuite", 1.4, "a_hos2", "run", None, ""),
    ("armoire", 3.4, "v_door1", "breath", ("NE BOUGE PLUS", "DON'T MOVE"), "big"),
    ("souffle", 2.2, "v_door2", "breath", None, ""),
    ("carte4", 1.9, None, "boom", ("Ton partenaire peut mentir.", "Your partner can lie."), "card"),
    ("duo", 2.2, "ui_duoread", "tick", None, ""),
    ("proces", 3.0, "trial", "riser", ("Lequel est le vrai ?", "Which one is real?"), "low"),
    ("question", 1.7, "trial", "tick", None, ""),
    ("vote", 1.5, "trial", "tick", None, ""),
    ("silence", 1.2, None, "mute", None, "card"),
    ("cri1", 1.1, "v_crawl6", "scream", None, "shake"),
    ("cri2", 0.6, "v_ceiling6", "", None, "shake"),
    ("titre", 3.6, None, "title", ("DON'T TRUST\nTHE COPY", "DON'T TRUST\nTHE COPY"), "title"),
    ("fin", 2.6, None, "", ("Trouve laquelle.\nBientôt sur Roblox", "Find which one.\nComing soon to Roblox"), "card"),
]
SHORT = [
    ("proces", 2.6, "trial", "hit", ("Un de ces deux joueurs est FAUX.", "One of these two players is FAKE."), "duel"),
    ("question", 2.2, "trial", "tick", ("On lui pose une question.", "We ask one question."), "duel"),
    ("reponse", 1.8, "trial", "riser", ("Seul le vrai connaît la réponse.", "Only the real one knows."), "duel"),
    ("coupure", 1.2, "a_cab2", "off", None, ""),
    ("rode", 1.2, "f_prowl_look", "steps", None, ""),
    ("poursuite", 1.3, "f_prowl_chase", "run", None, ""),
    ("armoire", 2.2, "v_door1", "breath", ("NE BOUGE PLUS", "DON'T MOVE"), "big"),
    ("souffle", 1.5, "v_door2", "breath", None, ""),
    ("vote", 1.9, "trial", "riser", ("Alors… A ou B ?", "So… A or B?"), "duel"),
    ("silence", 0.7, None, "mute", None, "card"),
    ("cri1", 0.9, "v_crawl6", "scream", None, "shake"),
    ("titre", 2.8, None, "title", ("Tu aurais voté\nA ou B ?", "Would you have\nvoted A or B?"), "title"),
]


def font(size, black=False):
    for name in (["Inter-Black", "InterDisplay-Black"] if black else ["Inter-Bold", "InterDisplay-Bold", "Inter-Black"]):
        found = subprocess.run(["fc-match", "-f", "%{file}|%{index}", f"Inter:style={'Black' if black else 'Bold'}"], capture_output=True, text=True).stdout.split("|")
        if found[0]:
            return ImageFont.truetype(found[0], size, index=int(found[1]) & 0xFFFF)
    return ImageFont.load_default(size)


def wrap(draw, text, face, width):
    lines = []
    for part in text.split("\n"):
        line = ""
        for word in part.split(" "):
            trial = (line + " " + word).strip()
            if line and draw.textlength(trial, font=face) > width:
                lines.append(line)
                line = word
            else:
                line = trial
        lines.append(line)
    return lines


def words(path, size, text, style):
    """Le texte d'un plan, en image transparente. Dans le Short, tout reste hors des boutons de YouTube."""
    W, H = size
    tall = H > W
    layer = Image.new("RGBA", size)
    draw = ImageDraw.Draw(layer)
    big = {"card": 0.064, "low": 0.05, "duel": 0.056, "big": 0.12, "title": 0.075 if tall else 0.13}[style] * (W * 1.45 if tall else H * 1.12)
    face = font(int(big), style in ("big", "title"))
    lines = wrap(draw, text, face, W * (0.8 if tall else 0.84))
    step = big * 1.16
    y = {"card": 0.5, "title": 0.46, "big": 0.5, "duel": 0.5, "low": 0.66 if tall else 0.84}[style] * H - step * len(lines) / 2
    color = (214, 34, 40) if style in ("big", "title") else (240, 235, 226)
    shadow = Image.new("RGBA", size)
    sd = ImageDraw.Draw(shadow)
    for i, line in enumerate(lines):
        x = (W - draw.textlength(line, font=face)) / 2
        sd.text((x, y + i * step), line, font=face, fill=(0, 0, 0, 255), stroke_width=int(big * 0.07), stroke_fill=(0, 0, 0, 255))
        draw.text((x, y + i * step), line, font=face, fill=color + (255,))
    Image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(big * 0.07)), layer).save(path)


def tag(path, size, name):
    layer = Image.new("RGBA", size)
    draw = ImageDraw.Draw(layer)
    face = font(int(min(size) * 0.026))
    text = f"IMAGE PROVISOIRE · plan « {name} »"
    x, y = size[0] * 0.04, size[1] * (0.1 if size[1] > size[0] else 0.04)
    draw.rectangle((x - 12, y - 8, x + draw.textlength(text, font=face) + 12, y + min(size) * 0.026 * 1.4), fill=(0, 0, 0, 170))
    draw.text((x, y), text, font=face, fill=(236, 190, 84, 255))
    layer.save(path)


def shot(job):
    i, plan, size, tmp, args, plans = job
    name, seconds, still, _, text, style = plan
    W, H = size
    frames = round(seconds * FPS)
    out = f"{tmp}/{i:02}.mp4"
    inputs, chain = [], ""
    fit = f"scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H}"
    rush = plans.get(name)
    provisional = False
    if rush:
        inputs += ["-ss", str(rush[1]), "-t", str(seconds + 0.5), "-i", os.path.join(args.rushes, rush[0])]
        chain = f"[0:v]fps={FPS},{fit},eq=contrast=1.06:saturation=0.94,vignette=PI/5,tpad=stop_mode=clone:stop_duration=2"
    elif still and args.stills and os.path.exists(f"{args.stills}/{still}.png"):
        provisional = True
        inputs += ["-i", f"{args.stills}/{still}.png"]
        chain = (f"[0:v]scale={W * 2}:{H * 2}:force_original_aspect_ratio=increase,crop={W * 2}:{H * 2},"
                 f"zoompan=z='1+0.10*on/{frames}':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d={frames}:s={W}x{H}:fps={FPS},vignette=PI/5")
    else:
        inputs += ["-f", "lavfi", "-i", f"color=black:s={W}x{H}:r={FPS}:d={seconds + 0.5}"]
        chain = "[0:v]null"
        provisional = still is not None
    if style == "duel":  # Short : le suspect de gauche en haut, celui de droite en bas
        half = f"scale={W}:-2,crop={W}:{H // 2}"
        source = "[0:v]fps=%d,eq=contrast=1.06:saturation=0.94,tpad=stop_mode=clone:stop_duration=2" % FPS if rush else f"[0:v]loop=-1:1,fps={FPS},trim=duration={seconds + 0.5}"
        if rush or provisional and still:
            chain = (f"{source},split[l][r];[l]crop=iw/2:ih:0:0,{half}[a];[r]crop=iw/2:ih:iw/2:0,{half}[b];"
                     f"[a][b]vstack,drawbox=y=ih/2-3:h=6:color=0xD62228:t=fill")
    if style == "shake":
        chain += f",scale={int(W * 1.06) // 2 * 2}:-2,crop={W}:{H}:x='(iw-ow)/2+(iw-ow)/2*sin(n*2.7)':y='(ih-oh)/2+(ih-oh)/2*cos(n*3.1)'"
    chain += ",setsar=1,format=yuv420p[v0]"
    last, count = "v0", 1
    if text:
        words(f"{tmp}/{i}t.png", size, text[args.lang == "en"], style)
        inputs += ["-loop", "1", "-framerate", str(FPS), "-t", str(seconds + 0.5), "-i", f"{tmp}/{i}t.png"]
        start = 0.0 if style in ("low", "duel") and i == 0 else 0.25 if style != "big" else 0.05
        fade = f"fade=in:st={start}:d={0.12 if style == 'big' or i == 0 else 0.35}:alpha=1"
        if style != "big" and seconds > 1.4:
            fade += f",fade=out:st={seconds - 0.3}:d=0.28:alpha=1"
        chain += f";[{count}:v]format=rgba,{fade}[t];[{last}][t]overlay=0:0:format=auto[v{count}]"
        last, count = f"v{count}", count + 1
    if provisional:
        tag(f"{tmp}/{i}p.png", size, name)
        inputs += ["-i", f"{tmp}/{i}p.png"]
        chain += f";[{last}][{count}:v]overlay=0:0[v{count}]"
        last = f"v{count}"
    subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", chain, "-map", f"[{last}]", "-frames:v", str(frames),
                    "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p", "-r", str(FPS), out], check=True)
    return out


# ===== Bande-son originale =====
rng = np.random.default_rng(13)


def low(x, cut):
    """Passe-bas doux, par convolution dans le domaine des fréquences."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / cut) ** 4), len(x))


def high(x, cut):
    return x - low(x, cut)


def T(seconds):
    return np.arange(int(seconds * SR)) / SR


def boom(power=1.0):
    t = T(2.6)
    sweep = np.sin(2 * np.pi * (38 * t + 26 * (1 - np.exp(-t * 9))))
    return power * (np.tanh(2.2 * sweep) * np.exp(-t * 2.1) + 0.5 * low(rng.normal(size=len(t)), 500) * np.exp(-t * 14) * 4)


def hit():
    t = T(2.4)
    metal = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * d) for f, d in [(187, 2), (263, 2.6), (371, 3), (529, 4), (743, 5), (1127, 7)])
    return 0.28 * np.tanh(metal) + np.pad(boom(0.9), (0, len(t)))[: len(t)]


def tick():
    t = T(0.25)
    return 0.34 * (np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 90) + 0.6 * np.sin(2 * np.pi * 240 * t) * np.exp(-t * 40))


def riser(seconds):
    t = T(seconds)
    k = t / seconds
    strings = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.5 * k**2)) / SR + p) for p, f in enumerate([220, 233, 311, 329, 466]))
    noise = high(rng.normal(size=len(t)), 1800)
    return (0.10 * np.tanh(strings) + 0.09 * noise * k) * k**2 * np.minimum(1, (seconds - t) / 0.02)


def breath(seconds):
    t = T(seconds)
    shape = np.maximum(0, np.sin(2 * np.pi * t / 1.5)) ** 1.5
    air = low(high(rng.normal(size=len(t)), 260), 1300)
    growl = np.sin(2 * np.pi * 46 * t + 5 * np.sin(2 * np.pi * 23 * t))
    return shape * (0.5 * air + 0.16 * growl)


def steps(seconds, gap):
    out = np.zeros(int(seconds * SR))
    for at in np.arange(0.05, seconds - 0.2, gap):
        t = T(0.3)
        thud = np.sin(2 * np.pi * (70 * t - 60 * t * t)) * np.exp(-t * 16) * 0.9 + low(rng.normal(size=len(t)), 900) * np.exp(-t * 40) * 0.8
        a = int(at * SR)
        out[a:a + len(t)] += thud[: len(out) - a]
    return out


def scream(seconds):
    """Le mur de son sous le cri du jeu : il tient aussi tout seul."""
    t = T(seconds)
    f = 520 * (1 + 0.35 * np.exp(-t * 2)) * (1 + 0.05 * np.sin(2 * np.pi * 31 * t) + 0.03 * low(rng.normal(size=len(t)), 40) * 20)
    phase = np.cumsum(f) / SR
    voice = sum(((phase * m) % 1 - 0.5) for m in (1, 1.498, 2.01, 0.5))
    body = np.tanh(3 * (voice + 0.5 * high(rng.normal(size=len(t)), 1200)))
    sub = np.tanh(3 * np.sin(2 * np.pi * 44 * t))
    return (0.55 * low(body, 5200) + 0.6 * sub) * np.minimum(1, t / 0.008) * np.minimum(1, (seconds - t) / 0.25)


def score(plans):
    total = sum(p[1] for p in plans)
    n = int((total + 0.5) * SR)
    t = np.arange(n) / SR
    bed = sum(np.sin(2 * np.pi * f * t + 0.7 * np.sin(2 * np.pi * s * t)) for f, s in [(41.2, 0.07), (41.7, 0.05), (61.7, 0.11), (82.9, 0.09)])
    bed = 0.10 * bed + 1.1 * low(high(rng.normal(size=n), 90), 240) * (0.10 + 0.05 * np.sin(2 * np.pi * 0.13 * t))
    level = np.ones(n)
    fx = np.zeros(n + 6 * SR)
    at = 0.0
    for k, (name, seconds, _, sound, _, _) in enumerate(plans):
        a = int(at * SR)
        after = seconds + (plans[k + 1][1] if k + 1 < len(plans) else 0)
        made = {
            "boom": lambda: boom(), "hit": hit, "tick": tick, "riser": lambda: riser(seconds), "breath": lambda: breath(seconds),
            "steps": lambda: steps(seconds, 0.62), "run": lambda: steps(seconds, 0.2), "title": lambda: boom(1.3) + 0,
            "scream": lambda: scream(after if plans[k + 1][3] == "" else seconds), "off": lambda: np.concatenate([tick() * 1.6, np.zeros(SR // 10)]),
        }.get(sound)
        if made:
            wave_ = made()
            fx[a:a + len(wave_)] += wave_[: len(fx) - a]
        b = int((at + seconds) * SR)
        if sound == "mute":
            level[a:b] = 0  # le vide avant le cri
            fx[a:b] = 0
        elif sound == "off":
            level[a:b] = 0.25
        elif sound in ("run", "riser"):
            level[a:b] = 1.5
        at += seconds
    smooth = np.convolve(level, np.ones(960) / 960, "same")
    end = np.minimum(1, np.maximum(0, (total - t) / 1.2))
    return (bed * smooth + fx[:n]) * end


def save(path, mono):
    late = np.concatenate([np.zeros(430), mono[:-430]])  # une largeur stéréo, sans rien perdre en mono
    wet = high(late, 180) * 0.3
    pair = np.stack([mono + wet, mono - wet], 1)
    pair = np.tanh(pair * 0.9)
    with wave.open(path, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes((pair / max(1, np.abs(pair).max()) * 32000).astype("<i2").tobytes())


def build(kind, plans_list, size, args, plans):
    with tempfile.TemporaryDirectory() as tmp:
        with ThreadPoolExecutor(3) as pool:
            clips = list(pool.map(shot, [(i, p, size, tmp, args, plans) for i, p in enumerate(plans_list)]))
        with open(f"{tmp}/list.txt", "w") as f:
            f.writelines(f"file '{c}'\n" for c in clips)
        save(f"{tmp}/score.wav", score(plans_list))
        inputs, mix, count, at = ["-i", f"{tmp}/score.wav"], "", 1, 0.0
        for name, seconds, *_ in plans_list:
            rush = plans.get(name)
            if rush and len(rush) > 2 and rush[2] > 0:
                inputs += ["-ss", str(rush[1]), "-t", str(seconds), "-i", os.path.join(args.rushes, rush[0])]
                mix += f"[{count}:a]aresample={SR},volume={rush[2]},afade=out:st={max(0, seconds - 0.08)}:d=0.08,adelay={int(at * 1000)}:all=1[a{count}];"
                count += 1
            at += seconds
        chain = mix + "[0:a]" + "".join(f"[a{i}]" for i in range(1, count)) + f"amix=inputs={count}:normalize=0,alimiter=limit=0.9,loudnorm=I=-14:TP=-1.5:LRA=14,aresample={SR}[a]"
        subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", chain, "-map", "[a]", "-t", str(at), f"{tmp}/mix.wav"], check=True)
        out = f"{args.out}/{kind}_{args.lang}.mp4"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", f"{tmp}/list.txt", "-i", f"{tmp}/mix.wav", "-c:v", "libx264",
                        "-preset", "fast", "-crf", "18", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", out], check=True)
        return out


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--rushes", default="rushes")
    cli.add_argument("--stills", default="")
    cli.add_argument("--out", default=".")
    cli.add_argument("--only", choices=["long", "short"])
    cli.add_argument("--lang", choices=["fr", "en"], default="fr")
    args = cli.parse_args()
    listing = os.path.join(args.rushes, "plans.json")
    plans = json.load(open(listing)) if os.path.exists(listing) else {}
    os.makedirs(args.out, exist_ok=True)
    for kind, edit, size in (("long", LONG, (1920, 1080)), ("short", SHORT, (1080, 1920))):
        if args.only in (None, kind):
            print(build(kind, edit, size, args, plans))
