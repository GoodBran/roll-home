#!/usr/bin/env python3
"""Makes Roll Home's sound effects and music with ElevenLabs.

    python3 tools/gen_audio.py                       # make whatever is missing
    python3 tools/gen_audio.py --redo plunk music    # remake named sounds
    python3 tools/gen_audio.py --env-file PATH       # read the key from another .env file

The key comes from ELEVENLABS_API_KEY in the environment, or from .env.local in
the repo root (git-ignored), or from --env-file. Never put it in code.

What the API sends back is kept in audio_src/ (git-ignored), so a run only pays
for what is missing. Trimming, levelling and looping run on those raw files, so
changing them here and running again costs nothing. The game loads:

- RollHome/Resources/Audio/<name>.wav   short mono sound effects, trimmed and levelled
- RollHome/Resources/Audio/music.m4a     one background track, folded into a seamless loop

Needs ffmpeg, numpy and the `elevenlabs` package.
"""
import argparse
import math
import os
import subprocess
import sys
import wave

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RAW = os.path.join(ROOT, "audio_src")
OUT = os.path.join(ROOT, "RollHome", "Resources", "Audio")
RATE = 44100
SFX_MODEL = "eleven_text_to_sound_v3"
MUSIC_MODEL = "music_v2_5"

# name => (prompt, seconds asked for, peak level in dBFS once levelled)
SFX = {
    "tap": ("Soft gentle UI tap, a light wooden click, clean and dry, very short, no reverb", 0.5, -6),
    "roll": ("A small glass marble rolling briskly across a smooth wooden tray, short, no impact at the end, dry",
             0.8, -9),
    "knock": ("A glass marble lightly knocking against a small wooden block, single soft clack, dry, no reverb",
              0.5, -5),
    "plunk": ("A glass marble dropping into a round hole in a wooden board, satisfying hollow plunk with a short "
              "rattle as it settles, cozy and close", 1.2, -3),
    "win": ("Short cheerful level-complete jingle for a cozy mobile puzzle game: marimba and glockenspiel, "
            "a quick rising phrase ending on a bright happy chord, warm", 2.4, -4),
    "star": ("One bright sparkly chime, a magical twinkle ding, single note, short, clean", 0.8, -7),
    "squish": ("Cartoon rubbery squish of a soft squeezy toy ball, short and cute, dry", 0.5, -6),
    "snore": ("A tiny cute cartoon creature snoring once: a soft inhale and a gentle little whistle on the exhale",
              2.5, -9),
    "boing": ("Cartoon surprised wake-up boing, a quick springy bounce, cute and light", 0.8, -6),
    "whoosh": ("A soft airy breath of wind, one gentle short gust", 1.2, -10),
    "eep": ("Tiny cute shy squeak, a little cartoon gasp, very short", 0.5, -8),
    "pop": ("Soft bubbly pop, a cute light UI pop, very short", 0.5, -8),
}

MUSIC_SECONDS = 64
CROSSFADE = 3.0
MUSIC_RMS_DB = -20.0
MUSIC = ("Instrumental cozy minimalist puzzle game background music: a soft marimba melody, warm felt piano, "
         "light pizzicato strings, gentle shaker and a soft round kick. Playful, calm and curious, sparse and airy "
         "so sound effects stay clear. C major, 92 BPM. A seamless background loop: steady from start to finish, "
         "no intro, no build-down, no fade-out, no ending.")


def load_key(env_file):
    if os.environ.get("ELEVENLABS_API_KEY"):
        return os.environ["ELEVENLABS_API_KEY"]
    for path in [env_file, os.path.join(ROOT, ".env.local")]:
        if path and os.path.exists(path):
            for line in open(path):
                if line.strip().startswith("ELEVENLABS_API_KEY="):
                    return line.split("=", 1)[1].strip().strip('"').strip("'")
    sys.exit("No ELEVENLABS_API_KEY: set it, put it in .env.local, or pass --env-file.")


def save(path, chunks):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = chunks if isinstance(chunks, bytes) else b"".join(chunks)
    with open(path + ".part", "wb") as f:
        f.write(data)
    os.replace(path + ".part", path)


def decode(path, channels):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", str(channels),
                          "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    y = np.frombuffer(raw, dtype=np.float32).copy()
    return y.reshape(-1, channels) if channels > 1 else y


def write_wav(path, y):
    y = np.clip(y, -1, 1)
    pcm = (y * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if y.ndim == 1 else y.shape[1])
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def trim(y, gate=0.02, pad=0.01, fade=0.04):
    """Cuts silence off both ends and fades the tail so nothing clicks."""
    peak = np.max(np.abs(y)) or 1
    loud = np.nonzero(np.abs(y) > peak * gate)[0]
    if len(loud) == 0:
        return y
    a = max(loud[0] - int(pad * RATE), 0)
    b = min(loud[-1] + int(pad * RATE), len(y))
    y = y[a:b].copy()
    n = min(int(fade * RATE), len(y))
    y[-n:] *= np.linspace(1, 0, n)
    m = min(int(0.003 * RATE), len(y))
    y[:m] *= np.linspace(0, 1, m)
    return y


def rms_db(y):
    return 20 * math.log10(max(float(np.sqrt(np.mean(np.square(y)))), 1e-9))


def body(y, drop=10.0, block=0.25):
    """Drops a quiet intro or outro so the loop never dips at its seam."""
    w = int(block * RATE)
    mono = y.mean(axis=1)
    levels = np.array([rms_db(mono[i:i + w]) for i in range(0, len(mono) - w + 1, w)])
    loud = np.nonzero(levels >= np.median(levels) - drop)[0]
    return y[loud[0] * w:(loud[-1] + 1) * w]


def loop(y, seconds):
    """Folds the tail over the head with an equal-power crossfade, so the end runs straight into the start."""
    n = int(seconds * RATE)
    head, mid, tail = y[:n], y[n:len(y) - n], y[len(y) - n:]
    t = np.linspace(0, math.pi / 2, n)[:, None]
    return np.concatenate([mid, tail * np.cos(t) + head * np.sin(t)])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--redo", nargs="*", default=[])
    parser.add_argument("--env-file")
    args = parser.parse_args()

    os.makedirs(RAW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    api = None

    def client():
        nonlocal api
        if api is None:
            from elevenlabs import ElevenLabs
            api = ElevenLabs(api_key=load_key(args.env_file))
        return api

    for name, (prompt, seconds, peak_db) in SFX.items():
        src = os.path.join(RAW, f"{name}.mp3")
        if name in args.redo or not os.path.exists(src):
            print(f"generating {name} ...", flush=True)
            save(src, client().text_to_sound_effects.convert(
                text=prompt, model_id=SFX_MODEL, duration_seconds=seconds, prompt_influence=0.6,
                output_format="mp3_44100_128"))
        y = trim(decode(src, 1))
        y *= 10 ** (peak_db / 20) / (np.max(np.abs(y)) or 1)
        write_wav(os.path.join(OUT, f"{name}.wav"), y)
        print(f"  sfx   {name:8s} {len(y) / RATE:4.2f} s", flush=True)

    src = os.path.join(RAW, "music.mp3")
    if "music" in args.redo or not os.path.exists(src):
        print("generating music ...", flush=True)
        save(src, client().music.compose(prompt=MUSIC, music_length_ms=MUSIC_SECONDS * 1000,
                                         model_id=MUSIC_MODEL, force_instrumental=True))
    y = loop(body(decode(src, 2)), CROSSFADE)
    y *= 10 ** ((MUSIC_RMS_DB - rms_db(y)) / 20)
    y /= max(1.0, float(np.max(np.abs(y))) / 0.89)
    tmp = os.path.join(RAW, "music_loop.wav")
    write_wav(tmp, y)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "aac", "-b:a", "128k",
                    os.path.join(OUT, "music.m4a")], check=True)
    print(f"  music loop {len(y) / RATE:5.1f} s", flush=True)


if __name__ == "__main__":
    main()
