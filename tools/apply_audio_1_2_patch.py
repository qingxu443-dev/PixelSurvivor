#!/usr/bin/env python3
"""Apply the 1.2 audio wiring to main.gd and the validation workflow.

Runs inside GitHub Actions on dev/1.2. Every replacement is anchored and
counted; the counts are written to audio_patch_report.txt so a failure can be
diagnosed from the job summary without access to raw logs.
"""

from pathlib import Path
import re
import traceback

ROOT = Path(__file__).resolve().parents[1]
MAIN = ROOT / "main.gd"
WORKFLOW = ROOT / ".github" / "workflows" / "godot-validation.yml"
REPORT = ROOT / "audio_patch_report.txt"

steps = []


def log(line: str) -> None:
    steps.append(line)
    REPORT.write_text("\n".join(steps) + "\n", encoding="utf-8")


try:
    text = MAIN.read_text(encoding="utf-8")
    workflow = WORKFLOW.read_text(encoding="utf-8")
    log(f"main.gd bytes={len(text)} workflow bytes={len(workflow)}")
    log(f"already patched={('RunAudio1_2' in text)}")
    if "RunAudio1_2" in text:
        raise SystemExit("main.gd already patched; refusing to apply twice")

    def sub_once(pattern: str, repl: str, label: str) -> None:
        global text
        new_text, count = re.subn(pattern, repl, text, count=1, flags=re.MULTILINE)
        log(f"{label}: {count}")
        if count != 1:
            raise RuntimeError(f"{label}: expected 1, got {count}")
        text = new_text

    # 1) preload
    sub_once(
        r'^const AudioMgr = preload\("res://systems/audio_manager\.gd"\)$',
        'const AudioMgr = preload("res://systems/audio_manager.gd")\nconst RunAudio1_2 = preload("res://systems/run_audio_1_2.gd")',
        "audio preload",
    )

    # 2) ambient member
    sub_once(
        r'^var bgm_player: AudioStreamPlayer = null$',
        'var bgm_player: AudioStreamPlayer = null\nvar ambient_player: AudioStreamPlayer = null',
        "ambient member",
    )

    # 3) replace play_bgm + helpers
    start = text.find("func play_bgm(id: String) -> void:")
    end = text.find("func make_sweep_tone(", start) if start >= 0 else -1
    log(f"play_bgm start={start} end={end}")
    if start < 0 or end <= start:
        raise RuntimeError("play_bgm block not found")
    new_play_bgm = '''func play_bgm(id: String) -> void:
\tif bgm_player == null:
\t\treturn
\tvar profile: Dictionary = RunAudio1_2.resolve_bgm(id, mode_id, challenge_id, map_id)
\tvar resolved: String = str(profile.get("id", id))
\tif resolved == bgm_id and bgm_player.playing:
\t\treturn
\tbgm_id = resolved
\tvar track: String = str(profile.get("track", ""))
\tif resolved == "" or not BGM_PATHS.has(track):
\t\tbgm_player.stop()
\t\t_stop_ambient()
\t\treturn
\tvar path: String = BGM_PATHS[track]
\tif not ResourceLoader.exists(path):
\t\tbgm_player.stop()
\t\t_stop_ambient()
\t\treturn
\tvar stream = load(path)
\tif stream == null:
\t\tbgm_player.stop()
\t\t_stop_ambient()
\t\treturn
\tif stream is AudioStreamOggVorbis:
\t\t# 复制一份再改循环点：同一首曲在不同挑战里用不同段落，不能污染缓存资源。
\t\tstream = stream.duplicate()
\t\tstream.loop = true
\t\tvar track_length: float = stream.get_length()
\t\tvar loop_ratio: float = clampf(float(profile.get("loop_ratio", 0.0)), 0.0, 0.85)
\t\tstream.loop_offset = track_length * loop_ratio
\tbgm_player.stream = stream
\tbgm_player.pitch_scale = clampf(float(profile.get("pitch", 1.0)), 0.75, 1.25)
\tbgm_player.volume_db = float(profile.get("volume_db", -16.0))
\tvar start_ratio: float = clampf(float(profile.get("start_ratio", 0.0)), 0.0, 0.85)
\tbgm_player.play(stream.get_length() * start_ratio)
\t_start_ambient(str(profile.get("ambient", "")), float(profile.get("ambient_pitch", 1.0)))
\t# 场景切换音乐淡入：从低音量渐变到目标，避免突然截断或爆音。
\tif audio_mgr != null:
\t\tvar target := audio_mgr.music_volume
\t\taudio_mgr.fade_music(maxf(target * 0.3, 0.0), 0.0)
\t\taudio_mgr.fade_music(target, 0.6)

## 1.2 环境底噪：每张地图一条循环，随 BGM 一起启停；音量压得很低，只做空间感。
func _start_ambient(path: String, pitch: float = 1.0) -> void:
\tif path == "" or not ResourceLoader.exists(path):
\t\t_stop_ambient()
\t\treturn
\tif ambient_player == null:
\t\tambient_player = AudioStreamPlayer.new()
\t\tambient_player.volume_db = -27.0
\t\tif audio_mgr != null and audio_mgr.bus_index(AudioMgr.BUS_MUSIC) >= 0:
\t\t\tambient_player.bus = AudioMgr.BUS_MUSIC
\t\tadd_child(ambient_player)
\tif ambient_player.stream == null or ambient_player.stream.resource_path != path:
\t\tvar ambient_stream = load(path)
\t\tif ambient_stream is AudioStreamOggVorbis:
\t\t\tambient_stream = ambient_stream.duplicate()
\t\t\tambient_stream.loop = true
\t\tambient_player.stream = ambient_stream
\tambient_player.pitch_scale = clampf(pitch, 0.75, 1.25)
\tambient_player.stream_paused = false
\tif not ambient_player.playing:
\t\tambient_player.play()

func _stop_ambient() -> void:
\tif ambient_player != null and ambient_player.playing:
\t\tambient_player.stop()

'''
    text = text[:start] + new_play_bgm + text[end:]
    log("play_bgm replaced")

    # 4) merge sfx paths
    sub_once(
        r'^(\t*)if not sfx_streams\.has\("hit"\):$',
        '\\1for extra_key in RunAudio1_2.SFX_PATHS_1_2:\n\\1\tvar extra_path: String = str(RunAudio1_2.SFX_PATHS_1_2[extra_key])\n\\1\tif ResourceLoader.exists(extra_path):\n\\1\t\tvar extra_stream = load(extra_path)\n\\1\t\tif extra_stream != null:\n\\1\t\t\tsfx_streams[extra_key] = extra_stream\n\\1if not sfx_streams.has("hit"):',
        "sfx merge",
    )

    # 5) policy registration
    sub_once(
        r'^(\t*)audio_mgr\.set_concurrency_limit\("hurt", 2\)$',
        '\\1audio_mgr.set_concurrency_limit("hurt", 2)\n\\1# 1.2 新角色/新敌人音效：统一登记优先级、节流与并发上限。\n\\1for audio_key in RunAudio1_2.SFX_POLICY:\n\\1\tvar audio_policy: Dictionary = RunAudio1_2.SFX_POLICY[audio_key]\n\\1\taudio_mgr.set_priority(str(audio_key), int(audio_policy.get("priority", 5)))\n\\1\taudio_mgr.set_throttle(str(audio_key), float(audio_policy.get("throttle", 0.0)))\n\\1\taudio_mgr.set_concurrency_limit(str(audio_key), int(audio_policy.get("concurrency", 1)))',
        "sfx policy",
    )

    # 6) tick in _process
    sub_once(
        r'^func _process\(delta: float\) -> void:\n(\t*)if audio_mgr != null:$',
        'func _process(delta: float) -> void:\n\\1RunAudio1_2.tick(self, delta)\n\\1if audio_mgr != null:',
        "audio tick",
    )

    # 7) Lappland blade impact
    pattern = re.compile(
        r'(if source_id == "lappland_blade" and not lappland_state\.is_empty\(\):\n)(\s*)sfx\(str\(HERO_SHOT_SFX\.get\(hero, "shot_mage"\)\)\)'
    )
    text, count = pattern.subn(r'\\1\\2sfx("lappland_blade_hit")', text, count=1)
    log(f"lappland blade sfx: {count}")
    if count != 1:
        raise RuntimeError(f"lappland blade sfx: expected 1, got {count}")

    # 8) ambient pause/resume
    for method, paused in (("on_pause", "true"), ("on_resume", "false")):
        pattern = re.compile(r'^(\t*)(if audio_mgr != null: audio_mgr\.' + method + r'\(\))$', re.MULTILINE)
        text, count = pattern.subn(
            r'\\1\\2\n\\1if ambient_player != null: ambient_player.stream_paused = ' + paused,
            text,
            count=1,
        )
        log(f"ambient {method}: {count}")
        if count != 1:
            raise RuntimeError(f"ambient {method}: expected 1, got {count}")

    MAIN.write_text(text, encoding="utf-8")

    # 9) workflow step
    anchor = "      - name: Run hero balance regression"
    count = workflow.count(anchor)
    log(f"workflow anchor: {count}")
    if count != 1:
        raise RuntimeError("workflow anchor missing")
    step = '''      - name: Run 1.2 audio challenge BGM and hero SFX regression
        shell: bash
        run: |
          set -euo pipefail
          log="$(mktemp)"
          godot --headless --path . --script res://tests/audio_1_2_regression.gd 2>&1 | tee "$log"
          grep -q "AUDIO 1.2 REGRESSION PASS" "$log"
          if ! bash tests/ci_strict_grep.sh "$log" 'AUDIO 1.2 FAILURE:'; then
            echo "1.2 audio regression reported failures."
            exit 1
          fi
'''
    workflow = workflow.replace(anchor, step + anchor, 1)
    WORKFLOW.write_text(workflow, encoding="utf-8")
    log("workflow step inserted")
    print("audio 1.2 patch applied")
except Exception as exc:  # noqa: BLE001
    log("ERROR: " + repr(exc))
    log(traceback.format_exc())
    raise
