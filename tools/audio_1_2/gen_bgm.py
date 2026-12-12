#!/usr/bin/env python3
"""1.2 音频重制：自制柔和芯片风 BGM + 环境底噪 + 拉普兰德技能音效。

为什么重制（batch 13）：
    实机反馈「关卡 BGM 是高频很吵的机器电子音」。频谱复核确认 1.0 起入库的
    title / combat / extraction / extraction_hold 四条 OGG 内容并非乐句，而是
    满频带嗡噪（谱质心 2700-3150 Hz、谱平坦度 0.45-0.49，接近白噪），源 WAV 亦
    相同；ending.ogg 是正常乐曲（质心 800 Hz、平坦度 0.046）。故按「只用自制素材」
    的既有约束，用本脚本合成四条可无缝循环的柔和曲目替换，并重做同样偏刺的
    world_facility_hum.ogg（质心 3499 Hz 的嘶声）与拉普兰德两枚技能音效。

输出：
    assets/audio/bgm/{title,combat,extraction,extraction_hold}.ogg
    assets/audio/sfx/world_facility_hum.ogg
    assets/audio/sfx/lappland_burst.ogg
    assets/audio/sfx/lappland_burst_end.ogg

约束：所有波形由本脚本加法合成（限带，不含混叠高频），母带只做低通 + tanh 软限幅，
RMS 定在 -21 dB 附近，避免音量过载造成「吵」。

用法：python3 tools/audio_1_2/gen_bgm.py [--preview]
"""

import math
import os
import subprocess
import sys
import tempfile

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")

# 小调音级（半音偏移）
MINOR = [0, 2, 3, 5, 7, 8, 10]
# i - VI - III - VII
PROGRESSION = [[0, 3, 7], [8, 12, 15], [3, 7, 10], [10, 14, 17]]


def midi_hz(m):
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def band_limited(notes, dur, sr=SR, kind="tri", fmax=4200.0, detune=0.0):
    """把一组频率加成限带波形，返回单声道数组。"""
    n = int(dur * sr)
    t = np.arange(n, dtype=np.float64) / sr
    out = np.zeros(n, dtype=np.float64)
    for hz, amp in notes:
        if hz <= 0.0:
            continue
        if kind == "sine":
            out += amp * np.sin(2 * math.pi * hz * t)
            continue
        nmax = max(1, min(12, int(fmax / hz)))
        for k in range(1, nmax + 1):
            if kind == "tri":
                w = (1.0 / (k * k)) * (1.0 if k % 2 == 1 else -1.0)
            elif kind == "pulse":
                w = (2.0 / (k * math.pi)) * math.sin(math.pi * k * 0.3)
            else:  # soft saw
                w = 1.0 / k
            out += amp * w * np.sin(2 * math.pi * hz * k * t)
            if detune > 0.0 and k == 1:
                out += amp * w * 0.5 * np.sin(2 * math.pi * hz * (1.0 + detune) * k * t)
    return out


def env_adsr(n, attack, decay, sustain, release, sr=SR):
    a = max(1, int(attack * sr))
    d = max(1, int(decay * sr))
    r = max(1, int(release * sr))
    s = max(1, n - a - d - r)
    if s <= 0:
        a = max(1, int(n * 0.1))
        d = max(1, int(n * 0.1))
        r = max(1, int(n * 0.2))
        s = max(1, n - a - d - r)
    return np.concatenate([
        np.linspace(0.0, 1.0, a, endpoint=False),
        np.linspace(1.0, sustain, d, endpoint=False),
        np.full(s, sustain),
        np.linspace(sustain, 0.0, r, endpoint=False),
        np.zeros(max(0, n - (a + d + s + r))),
    ])[:n]


def add_note(buf, start, wave, gain):
    n = min(len(wave), len(buf) - start)
    if n > 0:
        buf[start:start + n] += wave[:n] * gain


def ff_lowpass(x, cutoff, sr=SR, order=4.0):
    """频域零相位低通（Butterworth 幅度），只用于整段母带/层处理。"""
    n = len(x)
    if n == 0:
        return x
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1.0 / sr)
    mag = 1.0 / np.sqrt(1.0 + (freqs / max(cutoff, 20.0)) ** (2.0 * order))
    return np.fft.irfft(spec * mag, n)


def noise_hat(dur=0.06, seed=7):
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    x = rng.standard_normal(n)
    x = ff_lowpass(x, 3200.0)
    x *= np.exp(-np.arange(n) / (SR * 0.012))
    return x / max(1e-6, np.abs(x).max())


def render_track(cfg):
    bpm = cfg["bpm"]
    bars = cfg["bars"]
    root = cfg["root"]
    beat = 60.0 / bpm
    bar_len = beat * 4.0
    total = bars * bar_len
    tail = 2.0
    n_total = int((total + tail) * SR)
    pad = np.zeros(n_total)
    bass = np.zeros(n_total)
    lead = np.zeros(n_total)
    hat = np.zeros(n_total)

    rng = np.random.default_rng(cfg.get("seed", 11))
    for b in range(bars):
        chord = PROGRESSION[b % len(PROGRESSION)]
        t0 = b * bar_len
        # 铺底：把三和弦抬高一个八度，长起音
        tones = []
        for i, semi in enumerate(chord):
            hz = midi_hz(root + semi + 12)
            tones.append((hz, 0.22 + 0.03 * i))
            tones.append((hz * 1.0015, 0.10))
        wave = band_limited(tones, bar_len + 0.6, kind="sine", detune=0.002)
        wave *= env_adsr(len(wave), 0.9, 0.6, 0.85, 0.7)
        add_note(pad, int(t0 * SR), wave, cfg.get("pad", 0.5))

        # 低音：根音八分音符，三角波
        for step in range(8):
            semi = chord[0]
            if step % 4 == 3:
                semi = chord[0] + 7
            hz = midi_hz(root + semi - 12)
            w = band_limited([(hz, 1.0)], beat * 0.5 * 0.95, kind="tri", fmax=1200.0)
            w *= env_adsr(len(w), 0.008, 0.06, 0.55, 0.10)
            add_note(bass, int((t0 + step * beat * 0.5) * SR), w, cfg.get("bass", 0.55))

        # 主旋律：和弦音分解，第四小节收一个长音
        arp = [0, 1, 2, 1, 2, 0, 1, 2]
        for step in range(8):
            idx = arp[step]
            octave = 24 if step % 4 == 2 else 12
            semi = chord[idx % len(chord)]
            hz = midi_hz(root + semi + octave)
            dur = beat * 0.5 * (1.6 if step == 7 else 0.92)
            w = band_limited([(hz, 1.0), (hz * 2.0, 0.18)], dur, kind="pulse", fmax=2600.0)
            w *= env_adsr(len(w), 0.012, 0.10, 0.45, 0.16)
            swing = 0.0 if step % 2 == 0 else beat * 0.03
            add_note(lead, int((t0 + step * beat * 0.5 + swing) * SR), w, cfg.get("lead", 0.34))

        # 轻打击：只在弱拍，音量很低
        for step in (1, 3, 5, 7):
            add_note(hat, int((t0 + step * beat * 0.5) * SR), noise_hat(), cfg.get("hat", 0.07))

    # 母带：分层低通 + 混合 + 软限幅
    pad = ff_lowpass(pad, cfg.get("pad_cut", 2200.0))
    bass = ff_lowpass(bass, cfg.get("bass_cut", 900.0))
    lead = ff_lowpass(lead, cfg.get("lead_cut", 3000.0))
    hat = ff_lowpass(hat, 4200.0)

    left = pad * 0.95 + bass + lead * 0.92 + hat * 0.8
    right = pad * 1.05 + bass + lead * 1.08 + hat * 0.9
    mix = np.stack([left, right], axis=1)

    # 无缝循环：把尾部（2 s）叠回开头
    loop_n = int(total * SR)
    tail_n = min(n_total - loop_n, int(tail * SR))
    if tail_n > 0:
        mix[:tail_n] += mix[loop_n:loop_n + tail_n]
    mix = mix[:loop_n]

    # 循环点 4 ms 短斜坡，消掉整段重启时的采样跳变（不改变乐句）
    ramp = max(8, int(0.004 * SR))
    mix[:ramp] *= np.linspace(0.0, 1.0, ramp)[:, None]
    mix[-ramp:] *= np.linspace(1.0, 0.0, ramp)[:, None]

    # 去直流 + 归一
    mix -= mix.mean(axis=0, keepdims=True)
    mix = np.tanh(mix * 1.1) * 0.85
    rms = math.sqrt(float(np.mean(mix ** 2)))
    target = 10 ** (cfg.get("rms_db", -21.0) / 20.0)
    mix *= target / max(rms, 1e-9)
    peak = float(np.abs(mix).max())
    if peak > 0.82:
        mix *= 0.82 / peak
    return mix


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


TRACKS = {
    "combat": dict(bpm=100, bars=32, root=57, seed=11, lead=0.30, bass=0.52, pad=0.46,
                   hat=0.05, lead_cut=2900.0, pad_cut=2000.0, rms_db=-17.0),
    "extraction": dict(bpm=92, bars=32, root=50, seed=13, lead=0.26, bass=0.50, pad=0.50,
                       hat=0.05, lead_cut=2700.0, pad_cut=1900.0, rms_db=-17.0),
    "extraction_hold": dict(bpm=86, bars=32, root=52, seed=17, lead=0.22, bass=0.55,
                            pad=0.55, hat=0.04, lead_cut=2400.0, pad_cut=1700.0,
                            rms_db=-18.0),
    "title": dict(bpm=72, bars=16, root=54, seed=19, lead=0.24, bass=0.34, pad=0.60,
                  hat=0.0, lead_cut=2300.0, pad_cut=1800.0, rms_db=-18.0),
}


def main():
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    for name, cfg in TRACKS.items():
        if only and name not in only:
            continue
        data = render_track(cfg)
        path = os.path.join(BGM_DIR, "%s.ogg" % name)
        write_ogg(path, data)
        print("bgm  %-16s %5.1fs" % (name, len(data) / SR))
    if not only:
        write_ogg(os.path.join(SFX_DIR, "world_facility_hum.ogg"), make_hum(), quality=3)
        write_ogg(os.path.join(SFX_DIR, "lappland_burst.ogg"), make_burst(), quality=5)
        write_ogg(os.path.join(SFX_DIR, "lappland_burst_end.ogg"), make_burst_end(), quality=5)
        write_ogg(os.path.join(SFX_DIR, "swing.ogg"), make_swing(), quality=5)
        print("sfx  world_facility_hum / lappland_burst / lappland_burst_end / swing")


if __name__ == "__main__":
    main()
