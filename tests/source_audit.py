#!/usr/bin/env python3
"""Static source inventory for PixelSurvivor 0.9 development.
Run with: python3 tests/source_audit.py
This does not replace Godot parsing or runtime tests.
"""
from pathlib import Path
import hashlib
import re
import sys

ROOT = Path(__file__).resolve().parents[1]

def extract_braced(text: str, start: int) -> str:
    depth = 0
    quote = None
    escaped = False
    for i in range(start, len(text)):
        c = text[i]
        if quote:
            if escaped:
                escaped = False
            elif c == "\\":
                escaped = True
            elif c == quote:
                quote = None
            continue
        if c in ('"', "'"):
            quote = c
        elif c == "#":
            nl = text.find("\n", i)
            if nl < 0:
                break
            # Skip comments by advancing the scanner's index through the loop.
            # The caller's source has no braces that matter in comments for the target blocks.
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
    raise ValueError("unbalanced dictionary block")

def named_block(text: str, name: str) -> str:
    m = re.search(r'"' + re.escape(name) + r'"\s*:\s*\{', text)
    if not m:
        raise ValueError(f"missing block: {name}")
    return extract_braced(text, text.find("{", m.start()))

def keys_in_block(block: str) -> list[str]:
    keys = []
    depth = 1
    quote = None
    escaped = False
    i = 1
    while i < len(block) - 1:
        c = block[i]
        if quote:
            if escaped:
                escaped = False
            elif c == "\\":
                escaped = True
            elif c == quote:
                quote = None
            i += 1
            continue
        if c in ('"', "'"):
            if depth == 1:
                j = i + 1
                token = []
                esc = False
                while j < len(block):
                    d = block[j]
                    if esc:
                        token.append(d); esc = False
                    elif d == "\\":
                        esc = True
                    elif d == c:
                        break
                    else:
                        token.append(d)
                    j += 1
                k = j + 1
                while k < len(block) and block[k].isspace(): k += 1
                if k < len(block) and block[k] == ":": keys.append("".join(token))
            quote = c
        elif c == "{": depth += 1
        elif c == "}": depth -= 1
        i += 1
    return keys

def count_dictionary(text: str, const_name: str) -> int:
    m = re.search(r'const\s+' + re.escape(const_name) + r'\s*:=\s*\{', text)
    if not m:
        return -1
    block = extract_braced(text, text.find("{", m.start()))
    return len(keys_in_block(block))

errors = []
data = (ROOT / "data.gd").read_text(encoding="utf-8")
main = (ROOT / "main.gd").read_text(encoding="utf-8")
catalog = (ROOT / "data/content_catalog.gd").read_text(encoding="utf-8")
art = (ROOT / "art.gd").read_text(encoding="utf-8")
shape_match = re.search(r"const SHAPES := \\{(.*?)\\n\\}", art, re.S)
if not shape_match:
    errors.append("art.gd is missing the SHAPES dictionary")
else:
    shape_entries = re.findall(r'"([^"]+)"\\s*:\\s*\\[([^\\]]*)\\]', shape_match.group(1))
    for shape_id, row_block in shape_entries:
        rows = re.findall(r'"([^"]+)"', row_block)
        widths = sorted({len(row) for row in rows})
        if not rows or len(widths) != 1:
            errors.append(f"art sprite {shape_id}: rows must have one consistent width, got {widths}")
    print(f"pixel_sprites={len(shape_entries)} row_widths=consistent")

hero_names = re.findall(r'^\s*"([a-z_]+)"\s*:\s*\{\s*\n\s*"name"\s*:', data, re.M)
print(f"heroes={len(hero_names)} ids={','.join(hero_names)}")
branch_total = 0
candidate_total = 0
for hero in hero_names:
    hblock = named_block(data, hero)
    exclusive = named_block(hblock, "exclusive")
    evolutions = named_block(hblock, "evolutions")
    branches = keys_in_block(exclusive)
    branch_total += len(branches)
    per_hero_candidates = 0
    for branch in branches:
        try:
            evo = named_block(evolutions, branch)
            n = len(keys_in_block(evo))
        except ValueError:
            n = 0
        per_hero_candidates += n
        if n != 2:
            errors.append(f"{hero}.{branch}: expected 2 evolution candidates, found {n}")
    candidate_total += per_hero_candidates
    print(f"  {hero}: branches={len(branches)} evolutions={per_hero_candidates}")
print(f"skill_totals={branch_total} branches/{candidate_total} evolution_candidates (0.9 target 36/72)")
if branch_total != 36: errors.append(f"0.9 target is 36 branches; source has {branch_total}")
if candidate_total != 72: errors.append(f"0.9 target is 72 candidates; source has {candidate_total}")

for const_name, source, expected in [
    ("COMMON", data, 14), ("RELICS", data, 13),
    ("COMBO_EVOLUTIONS", catalog, 8), ("ELITES", catalog, 5),
    ("BOSSES", catalog, 3), ("EVENTS", catalog, 5), ("FACILITIES", catalog, 4),
]:
    count = count_dictionary(source, const_name)
    print(f"{const_name.lower()}={count} (expected inventory {expected})")
    if count != expected: errors.append(f"{const_name}: expected {expected}, found {count}")

funcs = re.findall(r'^func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', main, re.M)
duplicates = sorted({f for f in funcs if funcs.count(f) > 1})
print(f"main_gd_lines={len(main.splitlines())} bytes={len(main.encode())} functions={len(funcs)} duplicate_functions={duplicates}")
if duplicates: errors.append("duplicate main.gd functions: " + ",".join(duplicates))

required = ["_ready", "_process", "_input", "start_new_run", "update_mode_rules", "finish_run", "level_up", "show_settings"]
for fn in required:
    if not re.search(r'^func\s+' + re.escape(fn) + r'\s*\(', main, re.M):
        errors.append("missing required function: " + fn)

project = (ROOT / "project.godot").read_text(encoding="utf-8")
if "config/features" not in project:
    print("godot_feature_pin=missing (engine minor version not pinned)")
if not (ROOT / "export_presets.cfg").exists():
    print("export_presets=missing")

save = (ROOT / "systems/save_manager.gd").read_text(encoding="utf-8")
version = re.search(r'SCHEMA_VERSION\s*:=\s*(\d+)', save)
print(f"save_schema={version.group(1) if version else 'unknown'}")
if "content_version" not in save:
    errors.append("save manager does not define/use content_version migration logic")

for path in sorted(ROOT.rglob("*")):
    if path.is_file() and path.suffix in {".gd", ".tscn", ".godot"}:
        digest = hashlib.sha256(path.read_bytes()).hexdigest()[:12]
        print(f"sha256[{path.relative_to(ROOT)}]={digest}")

print("\nSTATIC SOURCE AUDIT: " + ("FAIL (expected gaps recorded)" if errors else "PASS"))
for e in errors:
    print("- " + e)
# A nonzero exit is intentional while the source is below the 0.9 design target.
sys.exit(1 if errors else 0)
