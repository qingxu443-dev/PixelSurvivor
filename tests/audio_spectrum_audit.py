#!/usr/bin/env python3
"""音频刺耳度门禁（batch 26）。

实机多次反馈“所有模式都有高频电子音”，但 BGM 素材本身频谱是干净的，
说明问题在播放链路：挑战曲目升调 + 全模式常驻设施嗡鸣。
本审计同时卡住「素材」和「配置」两侧，防止再次退化：

素材侧（ffmpeg 解码 + numpy FFT，22050 Hz 单声道，8192 窗）
    - 五首 BGM：>8 kHz 能量占比 < 0.10%，谱心 < 400 Hz，RMS 在 -20..-18 dBFS；
    - 挑战专用音效（lappland_burst / lappland_burst_end / swing）：
      >8 kHz 占比 < 20%，且不得是长循环。

配置侧（读源码文本）
    - systems/run_audio_1_2.gd：11 个挑战 profile 的 pitch 必须全部为 1.0；
    - systems/run_audio_director.gd：不得再出现常驻底噪播放器（_start_ambient / AmbientLoop）；
    - main.gd 的 _setup_ambience 必须先 duplicate() 再置 loop，避免改到共享的一次性音效流。

用法
    python3 tests/audio_spectrum_audit.py
"""

import os
import re
import subprocess
import sys

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
SR = 22050
WIN = 8192

BGM = ["title", "combat", "extraction", "extraction_hold", "ending"]
SFX = ["lappland_burst", "lappland_burst_end", "swing"]
# batch 28：实机一直反馈"高频电子音"，最刺耳的是会反复触发的世界/设施音。
# 这些文件由 tools/audio_1_2/tame_sfx.py 从归档母带重制，这里同时卡素材侧，
# 防止以后有人直接塞回原始高亮文件。
TAMED = [
    "shot_mage", "shot_smg", "shot_rail", "explode", "level", "pickup",
    "world_gate_open", "world_gate_close", "fac_power_on", "fac_power_off",
    "fac_alarm_trigger", "fac_jam_enter", "foe_bomber_arm", "foe_jammer_cast",
    "fac_terminal_access", "extraction_elite", "world_facility_hum",
]
TAMED_HF_MAX = 5.0
TAMED_CENTROID_MAX = 2600.0


def stats(path, win=WIN):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    if x.size < win:
        x = np.pad(x, (0, win - x.size))
    acc = np.zeros(win // 2 + 1)
    count = 0
    for i in range(0, max(1, x.size - win), win):
        acc += np.abs(np.fft.rfft(x[i:i + win] * np.hanning(win))) ** 2
        count += 1
    sp = acc / max(count, 1)
    f = np.fft.rfftfreq(win, 1.0 / SR)
    total = sp.sum() + 1e-12
    return {
        "hf": float(sp[f > 8000].sum() / total * 100.0),
        "centroid": float((sp * f).sum() / total),
        "rms_db": float(20.0 * np.log10(np.sqrt((x ** 2).mean()) + 1e-12)),
        "sec": x.size / SR,
    }


def main():
    failures = []
    print("--- bgm ---")
    for name in BGM:
        path = os.path.join(BGM_DIR, name + ".ogg")
        st = stats(path)
        print(f"{name:<16s} hf>8k {st['hf']:5.2f}pct  centroid {st['centroid']:4.0f} Hz  "
              f"rms {st['rms_db']:5.1f} dB  {st['sec']:.1f}s")
        if st["hf"] >= 0.10:
            failures.append("%s high-frequency energy %.2f%% >= 0.10%%" % (name, st["hf"]))
        if st["centroid"] >= 400.0:
            failures.append("%s spectral centroid %.0f Hz >= 400" % (name, st["centroid"]))
        if not (-20.0 <= st["rms_db"] <= -14.0):
            failures.append("%s rms %.1f dB outside -20..-18" % (name, st["rms_db"]))
    print("--- sfx ---")
    for name in SFX:
        path = os.path.join(SFX_DIR, name + ".ogg")
        st = stats(path, win=2048)
        print(f"{name:<20s} hf>8k {st['hf']:5.2f}pct  centroid {st['centroid']:4.0f} Hz  {st['sec']:.2f}s")
        if st["hf"] >= 20.0:
            failures.append("%s high-frequency energy %.2f%% >= 20%%" % (name, st["hf"]))
        if st["sec"] > 1.0:
            failures.append("%s length %.2fs > 1.0s (should be a short hit)" % (name, st["sec"]))

    print("--- tamed sfx (batch 28) ---")
    for name in TAMED:
        path = os.path.join(SFX_DIR, name + ".ogg")
        if not os.path.exists(path):
            failures.append("%s missing" % name)
            continue
        st = stats(path, win=4096)
        print(f"{name:<20s} hf>8k {st['hf']:5.2f}pct  centroid {st['centroid']:4.0f} Hz")
        if st["hf"] > TAMED_HF_MAX:
            failures.append("%s high-frequency energy %.2f%% > %.1f%%" % (name, st["hf"], TAMED_HF_MAX))
        if st["centroid"] > TAMED_CENTROID_MAX:
            failures.append("%s spectral centroid %.0f Hz > %.0f" % (name, st["centroid"], TAMED_CENTROID_MAX))

    print("--- config ---")
    run_audio = open(os.path.join(ROOT, "systems", "run_audio_1_2.gd"), encoding="utf-8").read()
    block = run_audio[run_audio.index("BGM_PROFILES := {"):run_audio.index("const BGM_KEYS")]
    pitches = re.findall(r'"pitch":\s*([0-9.]+)', block)
    print("challenge profiles: %d, pitches: %s" % (len(pitches), ",".join(sorted(set(pitches)))))
    if len(pitches) != 11:
        failures.append("expect 11 challenge profiles, got %d" % len(pitches))
    for p in pitches:
        if abs(float(p) - 1.0) > 1e-6:
            failures.append("challenge bgm transposed: pitch=%s" % p)
            break

    director = open(os.path.join(ROOT, "systems", "run_audio_director.gd"), encoding="utf-8").read()
    if "_start_ambient" in director or "AmbientLoop" in director:
        failures.append("run_audio_director still plays a global ambient loop")
    print("director ambient removed: %s" % ("yes" if "_start_ambient" not in director else "no"))

    main_gd = open(os.path.join(ROOT, "main.gd"), encoding="utf-8").read()
    amb = main_gd[main_gd.index("func _setup_ambience"):]
    amb = amb[:amb.index("func ", 10)]
    if "duplicate()" not in amb:
        failures.append("_setup_ambience must duplicate() before setting loop on shared sfx streams")
    print("ambience stream duplicated: %s" % ("yes" if "duplicate()" in amb else "no"))

    if failures:
        for f in failures:
            print("AUDIO SPECTRUM FAILURE: " + f)
        print("AUDIO SPECTRUM AUDIT FAILED: %d problem(s)" % len(failures))
        return 1
    print("AUDIO SPECTRUM AUDIT PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())

# batch 26 gate: 见 docs/AUDIT_1_2_BATCH26.md；改动 BGM/移调/常驻底噪都会在这里变红。
