#!/usr/bin/env python3
"""1.2 音效换回素材包采样（batch 16）。

背景
    batch 13–15 里有 4 条短音效是代码合成的（设施底噪 / 刃爆 / 收刃 / 挥砍）。
    实机反馈「这些能不能也用素材包里的东西」，本脚本把它们换成素材包里的真实采样，
    只在采样上做工程处理（裁剪 / 滤波 / 定值 RMS / 循环交叉淡化），不再合成波形。

素材（都在项目既有素材库里，CC0 1.0，无需署名）
    Kenney — Impact Sounds        https://kenney.nl/assets/impact-sounds
    Kenney — RPG Audio            https://kenney.nl/assets/rpg-audio
    SpritePilot — Sound Effects   https://spritepilot.com/free-game-assets/sound-effects

输出（文件名不变，运行时映射不用改）
    assets/audio/sfx/world_facility_hum.ogg   8 s → 用 13.2 s 环境循环整段（低通 400 Hz）
    assets/audio/sfx/lappland_burst.ogg       0.55 s
    assets/audio/sfx/lappland_burst_end.ogg   0.45 s
    assets/audio/sfx/swing.ogg                0.16 s

用法
    python3 tools/audio_1_2/pack_sfx.py --src /path/to/audio_packs
    python3 tools/audio_1_2/pack_sfx.py --check      # 时长 / RMS / 谱质心断言
    python3 tools/audio_1_2/pack_sfx.py --sha
"""

import argparse
import hashlib
import os
import subprocess
import sys
import tempfile

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
DEFAULT_SRC = "/home/user/audio_packs/d12/x"

KENNEY_IMPACT = "kenney_impact-sounds/Audio"
KENNEY_RPG = "kenney_rpg-audio/Audio"
SPRITEPILOT = "spritepilot-sound-effects/spritepilot-sound-effects/ogg"

# 目标 -> 采样与处理。filters 用 ffmpeg 语法，dur 为裁剪时长（None = 不裁）。
PLAN = {
    "swing": dict(
        src=SPRITEPILOT + "/combat/sword-swing.ogg",
        note="SpritePilot 剑挥（0.44 s，质心 460 Hz，本来就是暗音色）",
        dur=0.16, offset=0.12, fade_out=0.035, filters="highpass=f=45,lowpass=f=6000",
        rms_db=-18.0, max_cent=1600.0, min_dur=0.10, max_dur=0.30, loop=False),
    "lappland_burst": dict(
        src=KENNEY_IMPACT + "/impactMining_000.ogg",
        note="Kenney 镐击（0.95 s，质心 319 Hz，低频冲击感）",
        dur=0.55, offset=0.0, fade_out=0.10, filters="highpass=f=45,lowpass=f=5200",
        rms_db=-14.5, max_cent=1400.0, min_dur=0.40, max_dur=0.70, loop=False),
    "lappland_burst_end": dict(
        src=KENNEY_IMPACT + "/impactMetal_medium_003.ogg",
        note="Kenney 金属余鸣（0.26 s，质心 859 Hz，天然的收刃余音）",
        dur=None, offset=0.0, fade_out=0.05, filters="highpass=f=140,lowpass=f=3200",
        rms_db=-18.0, max_cent=1800.0, min_dur=0.18, max_dur=0.40, loop=False),
    "world_facility_hum": dict(
        src=SPRITEPILOT + "/ambient/city-night.ogg",
        note="SpritePilot 城市夜晚环境（13.2 s 循环，整段使用，只压到 400 Hz 以下）",
        dur=None, offset=0.0, fade_out=0.0, filters="highpass=f=38,lowpass=f=400",
        rms_db=-18.0, max_cent=320.0, min_dur=8.0, max_dur=20.0, loop=True),
}


def db(v):
    return 20.0 * np.log10(max(v, 1e-12))


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def apply_filters(x, chain):
    with tempfile.TemporaryDirectory() as td:
        i = os.path.join(td, "i.f32")
        o = os.path.join(td, "o.f32")
        x.astype(np.float32).tofile(i)
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2",
             "-i", i, "-af", chain, "-f", "f32le", "-ac", "2", o], check=True)
        return np.fromfile(o, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def trim(x, dur, fade_out, offset=0.0):
    a0 = int(offset * SR)
    if dur is None:
        y = x[a0:].copy()
        if fade_out > 0 and len(y) > int(fade_out * SR):
            f = int(fade_out * SR)
            y[-f:] *= np.linspace(1.0, 0.0, f)[:, None]
        return y
    n = min(len(x) - a0, int(dur * SR))
    y = x[a0:a0 + n].copy()
    f = int(fade_out * SR)
    if f > 0 and f < n:
        y[-f:] *= np.linspace(1.0, 0.0, f)[:, None]
    # 起音 3 ms 淡入，避免裁到半波造成的爆点
    a = int(0.003 * SR)
    y[:a] *= np.linspace(0.0, 1.0, a)[:, None]
    return y


def loop_seam(x, xfade=0.25):
    """把循环尾与头交叉淡化，得到首尾严丝合缝的定长循环。"""
    f = int(xfade * SR)
    if f <= 0 or len(x) <= 2 * f:
        return x
    y = x.copy()
    ramp = np.linspace(0.0, 1.0, f)[:, None]
    y[:f] = y[:f] * ramp + x[-f:] * (1.0 - ramp)
    return y[:-f]


def normalise(x, rms_db):
    y = x - x.mean(axis=0, keepdims=True)
    y *= 10 ** ((rms_db - db(np.sqrt(np.mean(y ** 2)))) / 20.0)
    for _ in range(4):
        if np.abs(y).max() <= 0.94:
            break
        y = np.tanh(y * 1.15) / 1.15
        y *= 10 ** ((rms_db - db(np.sqrt(np.mean(y ** 2)))) / 20.0)
    return y


def write_ogg(path, data, quality=5):
    with tempfile.TemporaryDirectory() as td:
        raw = os.path.join(td, "m.f32")
        data.astype(np.float32).tofile(raw)
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2",
             "-i", raw, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)


def analyse(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", "22050", "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    m = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    n = 2048
    win = np.hanning(n)
    freqs = np.fft.rfftfreq(n, 1 / 22050)
    cent = []
    for i in range(0, max(1, len(m) - n), n):
        fr = m[i:i + n]
        p = (np.abs(np.fft.rfft(fr * win)) + 1e-12) ** 2
        cent.append(np.sum(freqs * p) / np.sum(p))
    raw2 = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    s = np.frombuffer(raw2, dtype=np.float32).astype(np.float64)
    return dict(dur=len(m) / 22050.0, rms=db(np.sqrt(np.mean(s ** 2))), cent=float(np.mean(cent)))


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for blk in iter(lambda: f.read(1 << 20), b""):
            h.update(blk)
    return h.hexdigest()


def build(src):
    miss = [c["src"] for c in PLAN.values() if not os.path.isfile(os.path.join(src, c["src"]))]
    if miss:
        print("缺少素材（--src=%s）:\n  " % src + "\n  ".join(miss))
        return 2
    for name, cfg in PLAN.items():
        x = decode(os.path.join(src, cfg["src"]))
        src_len = len(x) / SR
        y = apply_filters(x, cfg["filters"])
        y = trim(y, cfg["dur"], cfg["fade_out"], cfg.get("offset", 0.0))
        if cfg["loop"]:
            y = loop_seam(y)
        y = normalise(y, cfg["rms_db"])
        out = os.path.join(SFX_DIR, "%s.ogg" % name)
        write_ogg(out, y)
        a = analyse(out)
        print("%-20s %5.2fs (源 %5.2fs) rms %6.1f cent %5.0f  %s"
              % (name, a["dur"], src_len, a["rms"], a["cent"], cfg["note"]))
    return 0


def check():
    ok = True
    for name, cfg in PLAN.items():
        p = os.path.join(SFX_DIR, "%s.ogg" % name)
        if not os.path.isfile(p):
            print("MISSING %s" % p)
            ok = False
            continue
        a = analyse(p)
        good = (cfg["min_dur"] - 1e-3 <= a["dur"] <= cfg["max_dur"] + 1e-3
                and cfg["rms_db"] - 2.0 <= a["rms"] <= cfg["rms_db"] + 2.0
                and a["cent"] <= cfg["max_cent"])
        print("%-20s %5.2fs rms %6.1f cent %5.0f (<=%4.0f) %s"
              % (name, a["dur"], a["rms"], a["cent"], cfg["max_cent"],
                 "OK" if good else "FAIL"))
        ok = ok and good
    print("PACK SFX CHECK %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=DEFAULT_SRC, help="素材库根目录（含 kenney_* / spritepilot-*）")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--sha", action="store_true")
    args = ap.parse_args()
    if args.sha:
        for name in sorted(PLAN):
            p = os.path.join(SFX_DIR, "%s.ogg" % name)
            print("%s  %s" % (sha256(p), os.path.basename(p)))
        return 0
    if args.check:
        return check()
    return build(args.src)


if __name__ == "__main__":
    sys.exit(main())
