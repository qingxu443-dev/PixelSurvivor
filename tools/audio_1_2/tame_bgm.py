#!/usr/bin/env python3
"""1.2 BGM 二次降噪母带（batch 26）。

背景
    实机反复反馈「所有模式都有高频电子音」。排查结果：
      - 五首 BGM 本身没有坏转码，>8 kHz 能量都低于 1%；
      - 真正的刺耳来源是芯片音乐的 2–6 kHz 方波泛音，加上挑战模式把曲目升调
        +1 半音（pitch 1.0595）后更尖；
      - 另外 `run_audio_director.gd` 在所有模式都叠了一条设施嗡鸣，持续电子底噪。
    本脚本只处理素材本身：把 6.5 kHz 以上切掉、2–6 kHz 压 4 dB、整体降到 -19 dBFS RMS。
    旋律、节奏、长度都不变，仍是原 CC0 曲目，不合成任何音符。

做什么
    解码 → 去直流 → 4 阶低通 6.5 kHz → 3.2 kHz 峰值 EQ -4 dB → RMS 归一 -19 dBFS
    → tanh 软限幅 → Ogg Vorbis q6 就地写回。

用法
    python3 tools/audio_1_2/tame_bgm.py            # 就地重制
    python3 tools/audio_1_2/tame_bgm.py --check    # 只测指标，不改文件
"""

import argparse
import os
import subprocess
import tempfile

import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
TRACKS = ["title", "combat", "extraction", "extraction_hold", "ending"]

LOWPASS_HZ = 6500.0
LOWPASS_ORDER = 4
PEAK_HZ = 3200.0
PEAK_DB = -4.0
PEAK_Q = 0.9
TARGET_RMS_DB = -19.0
CEILING = 0.95


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def measure(x):
    mono = x.mean(axis=1)
    n = 8192
    acc = np.zeros(n // 2 + 1)
    count = 0
    for i in range(0, len(mono) - n, n):
        acc += np.abs(np.fft.rfft(mono[i:i + n] * np.hanning(n))) ** 2
        count += 1
    sp = acc / max(count, 1)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    total = sp.sum() + 1e-12
    return {
        "hf_pct": float(sp[f > 8000.0].sum() / total * 100.0),
        "mid_pct": float(sp[(f >= 2000.0) & (f <= 6500.0)].sum() / total * 100.0),
        "centroid": float((sp * f).sum() / total),
        "rms_db": float(20.0 * np.log10(np.sqrt((x ** 2).mean()) + 1e-12)),
        "peak_db": float(20.0 * np.log10(np.abs(x).max() + 1e-12)),
    }


def tame(x):
    x = x - x.mean(axis=0, keepdims=True)
    sos = signal.butter(LOWPASS_ORDER, LOWPASS_HZ / (SR / 2.0), btype="low", output="sos")
    x = signal.sosfiltfilt(sos, x, axis=0)
    # 峰值 EQ：压掉芯片音乐最刺的 3 kHz 方波泛音。
    a = 10 ** (PEAK_DB / 40.0)
    w0 = 2 * np.pi * PEAK_HZ / SR
    alpha = np.sin(w0) / (2 * PEAK_Q)
    b = np.array([1 + alpha * a, -2 * np.cos(w0), 1 - alpha * a])
    den = np.array([1 + alpha / a, -2 * np.cos(w0), 1 - alpha / a])
    x = signal.lfilter(b / den[0], den / den[0], x, axis=0)
    rms = np.sqrt((x ** 2).mean()) + 1e-12
    x *= (10 ** (TARGET_RMS_DB / 20.0)) / rms
    return np.tanh(x / CEILING) * CEILING


def encode(x, path):
    with tempfile.NamedTemporaryFile(suffix=".f32", delete=False) as fh:
        fh.write(x.astype(np.float32).tobytes())
        tmp = fh.name
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", tmp,
             "-c:a", "libvorbis", "-qscale:a", "6", path],
            check=True)
    finally:
        os.unlink(tmp)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    changed = 0
    for name in TRACKS:
        path = os.path.join(BGM_DIR, name + ".ogg")
        if not os.path.exists(path):
            print("missing", path)
            continue
        before = measure(decode(path))
        if not args.check:
            encode(tame(decode(path)), path)
            changed += 1
        after = measure(decode(path))
        print(f"{name:16s} hf>8k {before['hf_pct']:5.2f}% -> {after['hf_pct']:5.2f}%  "
              f"2-6.5k {before['mid_pct']:5.2f}% -> {after['mid_pct']:5.2f}%  "
              f"centroid {before['centroid']:6.0f} -> {after['centroid']:6.0f}  "
              f"rms {before['rms_db']:5.1f} -> {after['rms_db']:5.1f} dB  "
              f"peak {after['peak_db']:5.1f} dB")
    if not args.check:
        print("rewritten:", changed)


if __name__ == "__main__":
    main()
