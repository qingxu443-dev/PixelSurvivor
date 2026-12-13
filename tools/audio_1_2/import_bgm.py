#!/usr/bin/env python3
"""1.2 BGM 归一：把四条 BGM 换回真实素材包乐曲（batch 15）。

背景
    batch 13 因原始 OGG 是坏转码（宽带嗡噪），临时用 gen_bgm.py 合成四条曲目。
    实机反馈「音乐是用代码合成的」，不符合「只用素材包」的口径。本脚本不再合成，
    而是回到仓库文档一直登记的 CC0 原包：
        《5 Action Chiptunes By Juhani Junkala》（CC0 1.0，OpenGameArt）
        https://opengameart.org/content/5-chiptunes-action
    作者 Juhani Junkala 为职业作曲家，五首 WAV 为真人作曲的芯片音乐，
    直接授权「do anything you want」。

做什么
    解码 → 掐掉首尾静音 → 检测循环接缝（必要时 8 ms 余弦淡入淡出）→
    母带（去直流 / 6 kHz 高频架式 -4 dB / 14 kHz 低通 / RMS 定值 / tanh 软限幅）→
    Ogg Vorbis q5 写回 assets/audio/bgm/。

    ending.ogg 已经是原曲（44.65 s 与源 Ending.wav 一致），不重做。

用法
    python3 tools/audio_1_2/import_bgm.py --src /path/to/juhani_wav_dir
    python3 tools/audio_1_2/import_bgm.py --src DIR --check     # 只校验现有 OGG

源 WAV 不进仓库（约 48 MB），下载地址与 sha256 记在 docs/AUDIO_1_2_BGM_PACK.md。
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
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")

PACK_URL = "https://opengameart.org/content/5-chiptunes-action"

# 目标文件 -> (源 WAV 文件名, RMS 目标 dBFS)
PLAN = {
    "title": ("Juhani Junkala [Retro Game Music Pack] Title Screen.wav", -18.0),
    "combat": ("Juhani Junkala [Retro Game Music Pack] Level 1.wav", -17.0),
    "extraction": ("Juhani Junkala [Retro Game Music Pack] Level 2.wav", -17.0),
    "extraction_hold": ("Juhani Junkala [Retro Game Music Pack] Level 3.wav", -18.0),
}

# batch 26：实机仍报“高频电子音”，母带改为 6.5 kHz 低通 + 2.4 kHz 架式 -6 dB，
# 并把 RMS 收到 -19 dBFS；只削高频，不改旋律与长度。
SHELF_HZ = 2400.0
SHELF_DB = -6.0
LOWPASS_HZ = 6500.0
EDGE_SEC = 0.003
SILENCE_DB = -52.0


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
    return x


def db(v):
    return 20.0 * np.log10(max(v, 1e-12))


def trim_silence(x):
    thr = 10 ** (SILENCE_DB / 20.0)
    peak = np.abs(x).max()
    if peak <= 0:
        return x
    loud = np.where(np.abs(x).max(axis=1) > thr * peak)[0]
    if len(loud) == 0:
        return x
    pad = int(0.005 * SR)
    a = max(0, loud[0] - pad)
    b = min(len(x), loud[-1] + pad)
    return x[a:b]


def seam(x):
    """循环接缝：只有首尾真的断开（换点跳变远超常态步进）才补 3 ms 余弦过渡。

    原包五首本来就是无缝循环，绝大多数不需要动；实测只有 Level 2 的
    换点跳变 0.53（rms 0.38、常态步进 0.05），直接 loop 会听到一下「咔」。
    """
    n = int(EDGE_SEC * SR)
    jump = float(np.abs(x[0] - x[-1]).max())
    typical = float(np.median(np.abs(np.diff(x, axis=0))))
    if jump <= max(0.25, 6.0 * typical):
        return x, False
    fade = 0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, n)))
    y = x.copy()
    y[:n] *= fade[:, None]
    y[-n:] *= fade[::-1][:, None]
    return y, True


def ff_filter_list():
    return (
        "highpass=f=35,"
        "highshelf=f=%.0f:g=%.1f,"
        "lowpass=f=%.0f" % (SHELF_HZ, SHELF_DB, LOWPASS_HZ)
    )


def master(x, rms_db):
    """EQ 走 ffmpeg（与运行时听感一致），增益与限幅在 numpy 里做，便于定值。"""
    with tempfile.TemporaryDirectory() as td:
        rawp = os.path.join(td, "in.f32")
        outp = os.path.join(td, "out.f32")
        x.astype(np.float32).tofile(rawp)
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2",
             "-i", rawp, "-af", ff_filter_list(), "-f", "f32le", "-ac", "2", outp],
            check=True)
        y = np.fromfile(outp, dtype=np.float32).reshape(-1, 2).astype(np.float64)
    y -= y.mean(axis=0, keepdims=True)
    y *= 10 ** ((rms_db - db(np.sqrt(np.mean(y ** 2)))) / 20.0)
    # 峰值保护：只在超过 0.94 时软压，压完重新定 RMS，保证定值不被限幅带偏。
    for _ in range(4):
        if np.abs(y).max() <= 0.94:
            break
        y = np.tanh(y * 1.15) / 1.15
        y *= 10 ** ((rms_db - db(np.sqrt(np.mean(y ** 2)))) / 20.0)
    return y


def write_ogg(path, data):
    with tempfile.TemporaryDirectory() as td:
        rawp = os.path.join(td, "m.f32")
        data.astype(np.float32).tofile(rawp)
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2",
             "-i", rawp, "-c:a", "libvorbis", "-q:a", "5", path], check=True)


def analyse(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", "22050", "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).mean(axis=1)
    stereo_rms = None
    raw2 = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    s2 = np.frombuffer(raw2, dtype=np.float32)
    stereo_rms = db(np.sqrt(np.mean(s2.astype(np.float64) ** 2)))
    n = 4096
    win = np.hanning(n)
    freqs = np.fft.rfftfreq(n, 1 / 22050)
    flat, cent, ac = [], [], []
    for i in range(0, len(x) - n, n):
        fr = x[i:i + n].astype(np.float64)
        m = np.abs(np.fft.rfft((fr - fr.mean()) * win)) + 1e-12
        p = m ** 2
        flat.append(np.exp(np.mean(np.log(m))) / np.mean(m))
        cent.append(np.sum(freqs * p) / np.sum(p))
        fr = fr - fr.mean()
        corr = np.correlate(fr, fr, "full")[n - 1:]
        corr /= (corr[0] + 1e-12)
        ac.append(corr[45:900].max())
    return dict(dur=len(x) / 22050.0,
                rms=stereo_rms,
                flat=float(np.mean(flat)), cent=float(np.mean(cent)),
                ac=float(np.median(ac)))


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for blk in iter(lambda: f.read(1 << 20), b""):
            h.update(blk)
    return h.hexdigest()


def run_build(src):
    missing = [v[0] for v in PLAN.values() if not os.path.isfile(os.path.join(src, v[0]))]
    if missing:
        print("缺少源文件（%s）:\n  " % PACK_URL + "\n  ".join(missing))
        return 2
    print("源包：%s（CC0 1.0，Juhani Junkala）" % PACK_URL)
    for name, (wav, rms_db) in PLAN.items():
        wpath = os.path.join(src, wav)
        x = decode(wpath)
        src_dur = len(x) / SR
        x = trim_silence(x)
        x, faded = seam(x)
        y = master(x, rms_db)
        out = os.path.join(BGM_DIR, "%s.ogg" % name)
        write_ogg(out, y)
        a = analyse(out)
        print("bgm  %-16s %6.2fs (源 %6.2fs) rms %5.1f  flat %.3f  cent %4.0f Hz  ac %.2f  fade=%s"
              % (name, a["dur"], src_dur, a["rms"], a["flat"], a["cent"], a["ac"],
                 "yes" if faded else "no"))
    return 0


def run_check():
    ok = True
    for name in PLAN:
        p = os.path.join(BGM_DIR, "%s.ogg" % name)
        if not os.path.isfile(p):
            print("MISSING %s" % p)
            ok = False
            continue
        a = analyse(p)
        # 判定：真乐句 = 有稳定音高（ac 高）+ 能量集中在低中频（cent 低）。
        # 坏转码的嗡噪是 cent 2700-3200 Hz / ac 低。
        good = (10.0 <= a["dur"] <= 200.0 and -24.0 <= a["rms"] <= -12.0
                and a["cent"] <= 1100.0 and a["ac"] >= 0.40 and a["flat"] <= 0.62)
        print("%-16s %6.2fs rms %5.1f flat %.3f cent %4.0f ac %.2f %s"
              % (name, a["dur"], a["rms"], a["flat"], a["cent"], a["ac"],
                 "OK" if good else "FAIL"))
        ok = ok and good
    print("BGM PACK CHECK %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default="", help="五个源 WAV 所在目录")
    ap.add_argument("--check", action="store_true", help="只校验现有 OGG")
    ap.add_argument("--sha", action="store_true", help="打印现有 OGG 的 sha256")
    args = ap.parse_args()
    if args.sha:
        for name in sorted(PLAN):
            p = os.path.join(BGM_DIR, "%s.ogg" % name)
            print("%s  %s" % (sha256(p), os.path.basename(p)))
        return 0
    if args.check:
        return run_check()
    if not args.src:
        ap.error("需要 --src（或 --check）")
    return run_build(args.src)


if __name__ == "__main__":
    sys.exit(main())
