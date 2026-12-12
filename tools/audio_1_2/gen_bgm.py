#!/usr/bin/env python3
"""1.2 自制音效：设施底噪 + 拉普兰德两枚技能音效 + 暗色挥砍声。

历史（已作废的部分）
    batch 13 曾用本脚本合成四条 BGM，起因是 1.0 入库的四条 OGG 是坏转码
    （谱质心 2.7-3.2 kHz、平坦度 0.45+ 的满频带嗡噪）。batch 15 起 **BGM 不再由
    本脚本生成**：五条全部回到 Juhani Junkala《5 Action Chiptunes》（CC0）原曲，
    由 tools/audio_1_2/import_bgm.py 从素材包导入，见 docs/AUDIO_1_2_BGM_PACK.md。
    本脚本的合成 BGM 段已删除，避免再被误运行覆盖真曲。

现在的输出（只有音效，都是仓库自带原创，无第三方采样）：
    assets/audio/sfx/world_facility_hum.ogg   8 s 循环低频嗡鸣（谱心 91 Hz）
    assets/audio/sfx/lappland_burst.ogg       0.55 s 刃爆
    assets/audio/sfx/lappland_burst_end.ogg   0.50 s 收刃
    assets/audio/sfx/swing.ogg                0.16 s 近战挥砍（1.2k→600 Hz 暗扫频）

约束：限带合成（不含混叠高频），母带只做低通 + 峰值软限幅，音量按用途定值。

用法：python3 tools/audio_1_2/gen_bgm.py
"""

import math
import os
import subprocess

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")

def ff_lowpass(x, cutoff, sr=SR, order=4.0):
    """频域零相位低通（Butterworth 幅度），只用于整段母带/层处理。"""
    n = len(x)
    if n == 0:
        return x
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1.0 / sr)
    mag = 1.0 / np.sqrt(1.0 + (freqs / max(cutoff, 20.0)) ** (2.0 * order))
    return np.fft.irfft(spec * mag, n)


def write_ogg(path, data, quality=4):
    """data: float32 (n,2) in [-1,1]"""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = (np.clip(data, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-f", "s16le", "-ar", str(SR), "-ac", str(data.shape[1]),
        "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path,
    ]
    subprocess.run(cmd, input=pcm, check=True)


def make_hum():
    """厂房底噪：低频嗡鸣 + 极暗风声，替代原来 3.5 kHz 的嘶声。"""
    dur = 8.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    base = (0.55 * np.sin(2 * math.pi * 55.0 * t)
            + 0.28 * np.sin(2 * math.pi * 82.5 * t + 0.6)
            + 0.12 * np.sin(2 * math.pi * 110.0 * t + 1.2))
    rng = np.random.default_rng(23)
    air = ff_lowpass(rng.standard_normal(n), 220.0)
    air /= max(1e-6, np.abs(air).max())
    # 让风有慢起伏，首尾周期对齐（整 8 秒）
    lfo = 0.6 + 0.4 * np.sin(2 * math.pi * (1.0 / dur) * t)
    x = base * 0.8 + air * 0.35 * lfo
    x = np.tanh(x * 1.2) * 0.5
    rms = math.sqrt(float(np.mean(x ** 2)))
    x *= (10 ** (-18.0 / 20.0)) / max(rms, 1e-9)
    return np.stack([x, x], axis=1)


def make_burst():
    """刃爆：下扫的软噪声 + 低频冲击，取代原 5 秒 Boss 登场轰鸣。"""
    dur = 0.55
    n = int(dur * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(5)
    nz = rng.standard_normal(n)
    # 三段不同截止模拟下扫
    seg = 6
    out = np.zeros(n)
    step = n // seg
    for i in range(seg):
        c = 4200.0 * (0.22 ** (i / seg))
        a, b = i * step, min(n, (i + 1) * step)
        out[a:b] = ff_lowpass(nz, c)[a:b]
    out *= np.exp(-t / 0.12) * (1 - np.exp(-t / 0.004))
    thump = np.sin(2 * math.pi * (120.0 * np.exp(-t * 5.0) + 55.0) * t) * np.exp(-t / 0.09)
    x = out * 0.55 + thump * 0.5
    x = np.tanh(x * 1.3)
    x *= 0.55 / max(1e-6, np.abs(x).max())
    return np.stack([x, x], axis=1)


def make_burst_end():
    """刃爆收尾：下行三角波短句，柔和收束（原为报警音）。"""
    dur = 0.5
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0, f1 = 640.0, 300.0
    freq = f0 * (f1 / f0) ** (t / dur)
    phase = 2 * math.pi * np.cumsum(freq) / SR
    tri = (2 / math.pi) * np.arcsin(np.sin(phase))
    x = tri * np.exp(-t / 0.16) * (1 - np.exp(-t / 0.006))
    x = ff_lowpass(x, 2600.0)
    x *= 0.42 / max(1e-6, np.abs(x).max())
    return np.stack([x, x], axis=1)


def make_swing():
    """近战挥砍：低通软噪声扫频（batch 14）。

    原 `swing.ogg` 是 0.10 秒、谱质心 5190 Hz 的宽频噪声，骑士/守卫每次普攻都响，
    是所有模式里最刺的一条。这里换成 1.2k→600 Hz 的暗扫频，听感是"刃风"而不是"电鸣"。
    """
    dur = 0.16
    n = int(dur * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(31)
    nz = rng.standard_normal(n)
    out = np.zeros(n)
    seg = 4
    step = n // seg
    for i in range(seg):
        c = 1400.0 * (0.45 ** (i / seg))
        a, b = i * step, min(n, (i + 1) * step)
        out[a:b] = ff_lowpass(nz, c)[a:b]
    out *= (1 - np.exp(-t / 0.004)) * np.exp(-t / 0.05)
    out = ff_lowpass(out, 2200.0)
    out *= 0.42 / max(1e-6, np.abs(out).max())
    return np.stack([out, out], axis=1)


def main():
    """batch 15：本脚本只负责自制**音效**。

    五条 BGM 已改由 tools/audio_1_2/import_bgm.py 从 Juhani Junkala CC0 原包导入，
    这里不再生成任何乐曲——避免用合成曲把素材包里的真曲覆盖掉。
    """
    write_ogg(os.path.join(SFX_DIR, "world_facility_hum.ogg"), make_hum(), quality=3)
    write_ogg(os.path.join(SFX_DIR, "lappland_burst.ogg"), make_burst(), quality=5)
    write_ogg(os.path.join(SFX_DIR, "lappland_burst_end.ogg"), make_burst_end(), quality=5)
    write_ogg(os.path.join(SFX_DIR, "swing.ogg"), make_swing(), quality=5)
    print("sfx  world_facility_hum / lappland_burst / lappland_burst_end / swing")
    print("bgm  跳过：五条 BGM 由 import_bgm.py 从素材包导入（见 docs/AUDIO_1_2_BGM_PACK.md）")


if __name__ == "__main__":
    main()
