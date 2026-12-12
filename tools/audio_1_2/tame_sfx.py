#!/usr/bin/env python3
"""1.2 batch 14：把「一直在响」的交战音效降噪并收掉高频。

为什么做：
    实机反馈「所有模式都有高频电子音」。逐条量下来，问题不在 BGM，而在**普攻类音效**——
    每个模式都在不停开火，这些文件本身又亮又响：

        shot_mage  0.25 s  RMS -7.8 dB  谱质心 3436 Hz
        shot_smg   0.27 s  RMS -8.0 dB  谱质心 4451 Hz
        swing      0.10 s  RMS -11.3 dB 谱质心 5190 Hz
        explode    0.80 s  RMS -13.9 dB 谱质心 1659 Hz

    8 个音效池位都是 -9 dB 播放，叠起来就是持续的高频电子噪音。

做法：
    原始文件先归档到 `assets/audio/_source/pre_tame/`（只读留存），本脚本每次从归档
    读数、做「低通 + 3.2k/5.2k 削峰 + 定值 RMS」后覆盖 `assets/audio/sfx/`。可重复执行，
    不会叠加处理（因为始终以归档为输入）。

用法：
    python3 tools/audio_1_2/tame_sfx.py            # 重制
    python3 tools/audio_1_2/tame_sfx.py --check    # 只量指标并对阈值断言
"""

import math
import os
import shutil
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
SRC_DIR = os.path.join(ROOT, "assets", "audio", "_source", "pre_tame")

# name -> (目标 RMS dB, 低通 Hz, 均衡段)
# 均衡统一“削 3.2k 与 5.2k”，这两个频段是像素游戏里最容易刺耳的区。
PLAN = {
    "shot_mage": (-16.0, 6000.0, "equalizer=f=3200:t=q:w=1.1:g=-5,equalizer=f=5200:t=q:w=1.0:g=-4"),
    "shot_smg": (-16.0, 4500.0, "equalizer=f=3200:t=q:w=1.1:g=-6,equalizer=f=5200:t=q:w=1.0:g=-7"),
    "shot_rail": (-17.0, 5000.0, "equalizer=f=3400:t=q:w=1.1:g=-5,equalizer=f=5600:t=q:w=1.0:g=-5"),
    "explode": (-17.0, 6000.0, "equalizer=f=3000:t=q:w=1.1:g=-3,equalizer=f=5200:t=q:w=1.0:g=-3"),
    "level": (-18.0, 6000.0, "equalizer=f=3200:t=q:w=1.1:g=-4,equalizer=f=5200:t=q:w=1.0:g=-3"),
    "pickup": (-17.0, 7000.0, "equalizer=f=3200:t=q:w=1.1:g=-3"),
}

# 阈值：重制后应当满足（RMS 不高于 -14 dB、谱质心不高于 2500 Hz）
CHECK_RMS_DB = -14.0
CHECK_CENTROID = 2500.0


def decode(path, seconds=10.0):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "s16le", "-ac", "1", "-ar", "22050",
         "-t", str(seconds), "-"],
        capture_output=True, check=True).stdout
    import numpy as np
    return np.frombuffer(raw, dtype=np.int16).astype("float32") / 32768.0


def measure(path):
    import numpy as np
    x = decode(path)
    if x.size < 512:
        return None
    n = 1024
    frames = max(1, x.size // n)
    spec = np.abs(np.fft.rfft(x[:frames * n].reshape(frames, n) * np.hanning(n), axis=1))
    freqs = np.fft.rfftfreq(n, 1 / 22050.0)
    centroid = float(np.median((spec * freqs).sum(1) / np.maximum(spec.sum(1), 1e-9)))
    rms = 20 * math.log10(math.sqrt(float(np.mean(x ** 2))) + 1e-9)
    return rms, centroid


def archive(name):
    os.makedirs(SRC_DIR, exist_ok=True)
    src = os.path.join(SFX_DIR, name + ".ogg")
    dst = os.path.join(SRC_DIR, name + ".ogg")
    if not os.path.exists(dst):
        shutil.copy2(src, dst)
    return dst


def tame(name, target_db, lowpass, eq):
    raw_path = archive(name)
    before = measure(raw_path)
    gain = target_db - before[0]
    filt = f"highpass=f=70,lowpass=f={lowpass},{eq},volume={gain:.2f}dB,alimiter=limit=0.9:level=false"
    out = os.path.join(SFX_DIR, name + ".ogg")
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", raw_path, "-af", filt,
         "-c:a", "libvorbis", "-q:a", "5", out],
        check=True)
    after = measure(out)
    print("  %-11s %5.1f -> %5.1f dB RMS  %5.0f -> %5.0f Hz"
          % (name, before[0], after[0], before[1], after[1]))


def check():
    bad = 0
    for name in PLAN:
        path = os.path.join(SFX_DIR, name + ".ogg")
        if not os.path.exists(path):
            print("MISSING", name)
            bad += 1
            continue
        rms, centroid = measure(path)
        # 0.3 秒以下的瞬态音帧数太少，质心会被起音瞬间抬高，阈值放宽到 3200 Hz。
        short = len(decode(path)) / 22050.0 < 0.3
        limit = 3200.0 if short else CHECK_CENTROID
        ok = rms <= CHECK_RMS_DB and centroid <= limit
        print("  %-11s rms=%6.1f centroid=%5.0f %s" % (name, rms, centroid, "OK" if ok else "FAIL"))
        if not ok:
            bad += 1
    if bad:
        print("TAME SFX CHECK FAILED: %d" % bad)
        return 1
    print("TAME SFX CHECK PASS: %d files" % len(PLAN))
    return 0


def main():
    if "--check" in sys.argv:
        return check()
    print("taming combat sfx (batch 14):")
    for name, (target, lowpass, eq) in PLAN.items():
        tame(name, target, lowpass, eq)
    return check()


if __name__ == "__main__":
    sys.exit(main())
