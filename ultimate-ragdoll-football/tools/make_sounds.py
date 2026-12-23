#!/usr/bin/env python3
"""
Fabrique les sons originaux du jeu (aucun enregistrement, aucune banque : tout est calculé ici).
Sortie : audio/*.ogg, à importer dans Roblox (voir INSTALLATION.md, « Sons »).
Usage : python3 tools/make_sounds.py [nom...]   (numpy et ffmpeg nécessaires)
"""

import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(11)


def times(seconds):
    return np.arange(int(SR * seconds)) / SR


def shaped_noise(seconds, curve):
    """Bruit dont le spectre suit curve(fréquences) ; se répète sans couture (pour les boucles)."""
    n = int(SR * seconds)
    spectrum = np.fft.rfft(rng.standard_normal(n)) * curve(np.fft.rfftfreq(n, 1 / SR))
    sound = np.fft.irfft(spectrum, n)
    return sound / np.abs(sound).max()


def bump(f, centre, width):
    return np.exp(-(((f - centre) / width) ** 2))


def smooth(points, seconds):
    """Enveloppe : liste de (temps, niveau)."""
    t, level = zip(*points)
    return np.interp(times(seconds), t, level)


def room(sound, seconds=0.9, amount=0.25):
    """Écho d'un stade : queue de bruit décroissante."""
    n = int(SR * seconds)
    tail = rng.standard_normal(n) * np.exp(-5 * np.arange(n) / n)
    tail[: int(SR * 0.02)] = 0
    size = len(sound) + n
    wet = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(tail, size), size)
    dry = np.concatenate([sound, np.zeros(n)])
    return dry + wet / np.abs(wet).max() * np.abs(sound).max() * amount


def whistle(length, strength=1.0):
    """Sifflet à bille : note aiguë que la bille hache environ 35 fois par seconde, avec du souffle."""
    t = times(length)
    attack = np.clip(t / 0.018, 0, 1)
    release = np.clip((length - t) / 0.05, 0, 1)
    rate = 36 + 3 * np.sin(2 * np.pi * 1.7 * t)
    pea = np.sin(2 * np.pi * np.cumsum(rate) / SR)
    pitch = 2760 * (0.95 + 0.05 * attack) * (1 + 0.022 * pea) + 25 * np.sin(2 * np.pi * 5 * t)
    phase = 2 * np.pi * np.cumsum(pitch) / SR
    tone = np.sin(phase) + 0.55 * np.sin(phase * 1.085) + 0.16 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    breath = shaped_noise(length, lambda f: bump(f, 3300, 1500)) * 0.5
    return (tone * (0.62 + 0.38 * pea) + breath) * attack * release * strength


def silence(seconds):
    return np.zeros(int(SR * seconds))


def voices(seconds, melody, count, vowel, jitter=0.04):
    """Foule qui chante : beaucoup de voix légèrement fausses et décalées. melody = [(début, durée, Hz)]."""
    n = int(SR * seconds)
    out = np.zeros(n)
    for _ in range(count):
        detune = 2 ** (rng.normal(0, 0.28) / 12) * rng.choice([0.5, 1, 1, 1])
        for start, length, hz in melody:
            begin = max(0, int(SR * (start + rng.normal(0, jitter))))
            t = times(length)
            vibrato = 1 + 0.008 * np.sin(2 * np.pi * rng.uniform(4, 6) * t + rng.uniform(0, 6))
            phase = 2 * np.pi * np.cumsum(hz * detune * vibrato) / SR
            note = sum(
                (sum(a * bump(k * hz * detune, c, w) for c, w, a in vowel) + 0.02) * np.sin(k * phase)
                for k in range(1, 12)
            )
            note *= np.clip(t / 0.06, 0, 1) * np.clip((length - t) / 0.12, 0, 1) * rng.uniform(0.4, 1)
            end = min(n, begin + len(note))
            out[begin:end] += note[: end - begin]
    return out / np.abs(out).max()


OH = [(480, 160, 1.0), (850, 180, 0.6), (2500, 400, 0.1)]
AH = [(750, 200, 1.0), (1200, 220, 0.7), (2600, 450, 0.18)]
OU = [(330, 120, 1.0), (750, 160, 0.4)]


def crowd_noise(seconds, bright=1.0):
    """Rumeur : milliers de voix mêlées, donc du bruit autour des formants de la voix."""
    return shaped_noise(
        seconds,
        lambda f: 0.9 * bump(f, 420, 260) + 0.7 * bump(f, 950, 420) + 0.25 * bright * bump(f, 2300, 900)
        + 0.03 * bright * bump(f, 5000, 2500),
    )


def murmur(seconds, count):
    """Cris isolés répartis au hasard, pour que la rumeur ne sonne pas comme du vent."""
    calls = [(rng.uniform(0, seconds - 0.8), rng.uniform(0.2, 0.7), rng.uniform(150, 380)) for _ in range(count)]
    return voices(seconds, calls, 1, AH, 0)


def loop(sound, fade=1.5):
    """Raccord sans clic : la fin est fondue dans le début."""
    n = int(SR * fade)
    ramp = np.sqrt(np.linspace(0, 1, n))
    head = sound[:n] * ramp + sound[-n:] * ramp[::-1]
    return np.concatenate([head, sound[n:-n]])


def kick():
    t = times(0.28)
    body = np.sin(2 * np.pi * np.cumsum(70 + 130 * np.exp(-t * 45)) / SR) * np.exp(-t * 20)
    slap = shaped_noise(0.28, lambda f: bump(f, 1500, 1300)) * np.exp(-t * 95) * 0.8
    return body + slap


def bounce():
    t = times(0.24)
    body = np.sin(2 * np.pi * np.cumsum(105 + 60 * np.exp(-t * 60)) / SR) * np.exp(-t * 24)
    skin = np.sin(2 * np.pi * 390 * t) * np.exp(-t * 55) * 0.35
    grass = shaped_noise(0.24, lambda f: bump(f, 3500, 2500)) * np.exp(-t * 70) * 0.18
    return body + skin + grass


def goal_roar(seconds=6.5):
    env = smooth([(0, 0.05), (0.25, 0.8), (0.6, 1), (2.5, 0.85), (5, 0.4), (seconds, 0)], seconds)
    shout = voices(seconds, [(0.05, 2.4, 300), (1.6, 2.4, 330), (3.2, 2.4, 290)], 26, AH, 0.25)
    return (crowd_noise(seconds, 1.8) * 0.9 + shout * 0.55 + murmur(seconds, 90) * 0.35) * env


def horn():
    """Corne de stade : deux notes graves de cuivre."""
    t = times(1.6)
    out = sum(
        np.sin(2 * np.pi * k * hz * t + 0.3 * np.sin(2 * np.pi * 5 * t)) / k**0.8
        for hz in (233, 294, 349)
        for k in range(1, 9)
    )
    return out * np.clip(t / 0.04, 0, 1) * np.clip((1.6 - t) / 0.18, 0, 1)


def ooh(seconds=2.6):
    env = smooth([(0, 0), (0.25, 1), (0.9, 0.8), (seconds, 0)], seconds)
    fall = voices(seconds, [(0.02, 0.8, 300), (0.6, 0.8, 262), (1.2, 1.1, 220)], 34, OH, 0.1)
    return (fall * 0.9 + crowd_noise(seconds, 0.6) * 0.45) * env


def boo(seconds=3.6):
    env = smooth([(0, 0), (0.5, 1), (2.4, 0.8), (seconds, 0)], seconds)
    low = voices(seconds, [(0.05, 1.7, 175), (1.4, 1.9, 165)], 36, OU, 0.22)
    t = times(seconds)
    calls = np.zeros(len(t))
    for _ in range(9):  # spectateurs qui sifflent entre leurs doigts
        begin, length = rng.uniform(0.1, 2.3), rng.uniform(0.35, 0.8)
        w = times(length)
        pitch = rng.uniform(1700, 2700) * (1 + 0.18 * np.sin(np.pi * w / length))
        i = int(begin * SR)
        calls[i : i + len(w)] += np.sin(2 * np.pi * np.cumsum(pitch) / SR) * np.sin(np.pi * w / length) * 0.12
    return (low + crowd_noise(seconds, 0.7) * 0.4 + calls) * env


def chant():
    """Chant original en « oh », avec tambour et claps."""
    beat = 60 / 104
    notes = [(0, 1.5, 220), (1.5, 0.5, 247), (2, 1, 262), (3, 1, 220), (4, 1.5, 196), (5.5, 0.5, 220), (6, 2, 165)]
    melody = [(0.1 + (a + bar * 8) * beat, d * beat * 0.95, hz) for bar in range(2) for a, d, hz in notes]
    seconds = 16 * beat + 1
    out = voices(seconds, melody, 26, OH, 0.05) * 0.9 + crowd_noise(seconds, 0.6) * 0.22
    for i in range(16):
        begin = int(SR * (0.1 + i * beat))
        t = times(0.4)
        drum = np.sin(2 * np.pi * np.cumsum(62 + 40 * np.exp(-t * 30)) / SR) * np.exp(-t * 11) * 0.75
        out[begin : begin + len(t)] += drum
        if i % 2:
            for _ in range(14):
                j = begin + int(SR * abs(rng.normal(0, 0.022)))
                clap = shaped_noise(0.09, lambda f: bump(f, 1700, 900)) * np.exp(-times(0.09) * 60) * 0.13
                out[j : j + len(clap)] += clap
    return out * smooth([(0, 0), (0.3, 1), (seconds - 1, 1), (seconds, 0)], seconds)


def energy():
    t = times(0.9)
    rise = np.sin(2 * np.pi * np.cumsum(330 + 700 * t**1.5) / SR) * np.clip(t / 0.05, 0, 1) * np.exp(-t * 2.2)
    bell = sum(np.sin(2 * np.pi * hz * t) * a for hz, a in ((1320, 0.5), (1980, 0.3), (2640, 0.15)))
    bell *= np.where(t > 0.32, np.exp(-(t - 0.32) * 8), 0)
    fizz = shaped_noise(0.9, lambda f: bump(f, 7000, 2500)) * np.exp(-t * 5) * 0.25
    return rise * 0.6 + bell + fizz


def rain():
    drops = shaped_noise(12, lambda f: 1 / (1 + (900 / np.maximum(f, 1)) ** 2) * np.exp(-f / 9000))
    return drops * 0.8 + shaped_noise(12, lambda f: bump(f, 300, 250)) * 0.25


def thunder():
    seconds = 5
    crack = shaped_noise(seconds, lambda f: 1 / (1 + (f / 900) ** 2)) * smooth(
        [(0, 0), (0.03, 1), (0.35, 0.2), (seconds, 0)], seconds
    )
    roll = shaped_noise(seconds, lambda f: np.exp(-f / 110)) * smooth(
        [(0, 0), (0.3, 1), (1.2, 0.5), (1.7, 0.85), (3, 0.4), (seconds, 0)], seconds
    )
    return crack * 0.7 + roll


def note_hz(name):
    """« A3 », « F#4 »... vers hertz."""
    steps = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    sharp = name.count("#") - name.count("b")
    return 440 * 2 ** ((steps[name[0]] + sharp + 12 * (int(name[-1]) - 4)) / 12)


def menu_music():
    """
    Musique du menu, composition originale : la mineur, 112 à la minute, 24 mesures qui bouclent.
    Couplet calme (piano électrique, basse), montée, puis thème aux cuivres avec la batterie et les « oh » du virage.
    """
    beat = 60 / 112
    bars = 24
    size = int(SR * beat * 4 * bars)
    mix = {part: np.zeros(size) for part in ("keys", "bass", "drums", "lead", "crowd")}

    def put(part, start_beat, sound, gain=1.0):
        # Ce qui dépasse la fin revient au début : la boucle est parfaite
        index = (int(SR * start_beat * beat) + np.arange(len(sound))) % size
        np.add.at(mix[part], index, sound * gain)

    def decay(length, speed):
        t = times(length)
        return t, np.clip(t / 0.004, 0, 1) * np.exp(-t * speed) * np.clip((length - t) / 0.03, 0, 1)

    def electric_piano(hz, length):
        t, envelope = decay(length, 1.7)
        bark = np.exp(-t * 5) * 1.1
        return np.sin(2 * np.pi * hz * t + bark * np.sin(2 * np.pi * hz * t)) * envelope + 0.12 * np.sin(
            2 * np.pi * hz * 7 * t
        ) * np.exp(-t * 14)

    def bass(hz, length):
        t, envelope = decay(length, 2.2)
        return np.tanh(1.8 * (np.sin(2 * np.pi * hz * t) + 0.35 * np.sin(4 * np.pi * hz * t))) * envelope

    def brass(hz, length):
        t = times(length)
        swell = np.clip(t / 0.05, 0, 1) * np.clip((length - t) / 0.09, 0, 1)
        out = np.zeros(len(t))
        for detune in (-0.005, 0.0, 0.006):
            phase = 2 * np.pi * hz * (1 + detune) * t + 0.05 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t - 0.2, 0, 1)
            for k in range(1, 9):
                out += np.sin(k * phase) / k * np.exp(-k * 0.15 * (1.6 - 0.8 * swell))
        return out * swell

    def kick_drum():
        t = times(0.32)
        return np.sin(2 * np.pi * np.cumsum(48 + 120 * np.exp(-t * 38)) / SR) * np.exp(-t * 10)

    def clap_drum():
        t = times(0.25)
        return shaped_noise(0.25, lambda f: bump(f, 1600, 1100)) * np.exp(-t * 17)

    def hat(open_hat=False):
        length = 0.22 if open_hat else 0.06
        return shaped_noise(length, lambda f: bump(f, 9500, 3000)) * np.exp(-times(length) * (14 if open_hat else 55))

    # Accords (deux mesures de quatre temps chacun dans le couplet, une dans le thème)
    chords = {
        "Am": ["A2", "E3", "A3", "C4", "E4"],
        "F": ["F2", "C3", "A3", "C4", "F4"],
        "C": ["C3", "G3", "C4", "E4", "G4"],
        "G": ["G2", "D3", "B3", "D4", "G4"],
        "Dm": ["D3", "A3", "D4", "F4", "A4"],
        "E": ["E2", "B2", "G#3", "B3", "E4"],
    }
    verse = ["Am", "F", "C", "G", "Am", "F", "Dm", "E"]
    theme = ["Am", "F", "C", "G", "Am", "F", "Dm", "E", "F", "G", "Am", "C", "F", "G", "Am", "E"]
    for bar, name in enumerate(verse + theme):
        full = bar >= 8
        tones = [note_hz(n) for n in chords[name]]
        for step, tone in zip([0, 0.75, 1.5, 2.5, 3.25], [1, 3, 2, 4, 3]):
            put("keys", bar * 4 + step, electric_piano(tones[tone], beat * 1.8), 0.55 if full else 0.8)
        put("keys", bar * 4, electric_piano(tones[2], beat * 3.8), 0.4)
        root = tones[0] if tones[0] < 100 else tones[0] / 2
        pattern = [(0, 0.7), (0.75, 0.5), (1.5, 0.9), (2.5, 0.7), (3.5, 0.4)] if full else [(0, 1.8), (2.5, 1.2)]
        for step, length in pattern:
            put("bass", bar * 4 + step, bass(root, beat * length + 0.05), 0.9)
        if bar >= 4:
            for step in (0, 2) if not full else (0, 1.75, 2.5):
                put("drums", bar * 4 + step, kick_drum(), 1.0)
            for step in (1, 3):
                put("drums", bar * 4 + step, clap_drum(), 0.75 if full else 0.45)
        if full:
            for step in range(8):
                put("drums", bar * 4 + step / 2, hat(step == 7), 0.6 if step % 2 else 0.35)
        if bar in (7, 15, 23):  # roulement avant la suite
            for step in range(8):
                put("drums", bar * 4 + 2 + step / 4, clap_drum(), 0.1 + step * 0.05)

    # Thème : (mesure, temps, durée, note)
    phrase = [
        (0, 0, 1.5, "E4"), (0, 1.5, 0.5, "A4"), (0, 2, 2, "C5"), (1, 0, 1.5, "A4"), (1, 1.5, 0.5, "G4"), (1, 2, 2, "F4"),
        (2, 0, 1.5, "G4"), (2, 1.5, 0.5, "C5"), (2, 2, 2, "E5"), (3, 0, 1, "D5"), (3, 1, 1, "B4"), (3, 2, 2, "G4"),
        (4, 0, 1.5, "E4"), (4, 1.5, 0.5, "A4"), (4, 2, 2, "C5"), (5, 0, 1, "A4"), (5, 1, 1, "C5"), (5, 2, 2, "F5"),
        (6, 0, 1.5, "E5"), (6, 1.5, 0.5, "D5"), (6, 2, 2, "A4"), (7, 0, 2, "B4"), (7, 2, 2, "G#4"),
        (8, 0, 1, "C5"), (8, 1, 1, "A4"), (8, 2, 2, "F4"), (9, 0, 1, "D5"), (9, 1, 1, "B4"), (9, 2, 2, "G4"),
        (10, 0, 1.5, "E5"), (10, 1.5, 0.5, "D5"), (10, 2, 2, "C5"), (11, 0, 1, "G4"), (11, 1, 1, "C5"), (11, 2, 2, "E5"),
        (12, 0, 1, "F5"), (12, 1, 1, "E5"), (12, 2, 2, "C5"), (13, 0, 1, "D5"), (13, 1, 1, "E5"), (13, 2, 2, "B4"),
        (14, 0, 3, "A4"), (15, 0, 2, "B4"), (15, 2, 2, "E4"),
    ]
    for bar, step, length, name in phrase:
        hz = note_hz(name)
        put("lead", (8 + bar) * 4 + step, brass(hz, length * beat * 0.95), 0.32)
        if bar >= 8:
            put("lead", (8 + bar) * 4 + step, brass(hz / 2, length * beat * 0.95), 0.2)
    # Le virage chante la seconde moitié du thème, une octave plus bas
    chant_notes = [
        ((bar - 8) * 4 * beat + step * beat + 0.1, length * beat * 0.92, note_hz(name) / 2)
        for bar, step, length, name in phrase
        if bar >= 8
    ]
    put("crowd", 64, voices(32 * beat, chant_notes, 14, OH, 0.03), 0.55)

    wet = 0.16
    tail = rng.standard_normal(int(SR * 1.4)) * np.exp(-4.5 * np.arange(int(SR * 1.4)) / (SR * 1.4))
    dry = mix["keys"] * 0.5 + mix["lead"] * 0.75 + mix["crowd"] * 0.8
    echo = np.fft.irfft(np.fft.rfft(dry, size) * np.fft.rfft(tail, size), size)  # circulaire : boucle sans couture
    echo *= wet * np.abs(dry).max() / np.abs(echo).max()
    return dry + echo * 2 + mix["bass"] * 0.42 + mix["drums"] * 0.6


SOUNDS = {
    "MenuMusic": menu_music,
    "WhistleShort": lambda: room(whistle(0.42)),
    "WhistleFoul": lambda: room(np.concatenate([whistle(0.16), silence(0.07), whistle(0.6)])),
    "WhistleGoal": lambda: room(whistle(1.15)),
    "WhistleEnd": lambda: room(
        np.concatenate([whistle(0.35), silence(0.16), whistle(0.35), silence(0.16), whistle(1.5)])
    ),
    "Kick": kick,
    "Bounce": bounce,
    "Goal": lambda: room(horn(), 1.2, 0.3),
    "CrowdCheer": lambda: room(goal_roar(), 1.2, 0.2),
    "CrowdOoh": lambda: room(ooh(), 1.2, 0.2),
    "CrowdBoo": lambda: room(boo(), 1.2, 0.2),
    "CrowdChant": lambda: room(chant(), 1.2, 0.18),
    "CrowdAmbience": lambda: loop(crowd_noise(24) * 0.8 + murmur(24, 260) * 0.3 + voices(24, [(5, 1.5, 220), (13, 2, 196), (18, 1.5, 247)], 14, OH, 0.3) * 0.14),
    "Energy": energy,
    "Rain": lambda: loop(rain()),
    "Thunder": thunder,
}


def main():
    OUT.mkdir(exist_ok=True)
    wanted = sys.argv[1:] or list(SOUNDS)  # noms facultatifs : ne refaire que ceux-là
    for name in wanted:
        make = SOUNDS[name]
        sound = make()
        sound = np.tanh(sound / np.abs(sound).max() * 1.3)
        pcm = (sound / np.abs(sound).max() * 0.89 * 32767).astype("<i2").tobytes()
        target = OUT / f"{name}.ogg"
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
             "-c:a", "libvorbis", "-q:a", "5", str(target)],
            input=pcm, check=True,
        )
        print(f"{target.name:22} {len(pcm) / 2 / SR:5.1f} s  {target.stat().st_size // 1024} Ko")


if __name__ == "__main__":
    main()
