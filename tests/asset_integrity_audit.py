#!/usr/bin/env python3
"""1.1 阶段4 素材完整性核查：资源引用、导入设置、署名许可、风格边界。
Run with: python3 tests/asset_integrity_audit.py
不替代 Godot 运行，只做静态一致性检查。
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
fails = []
checks = 0

def check(cond, label):
    global checks
    checks += 1
    if not cond:
        fails.append(label)

# --- 1. 资源引用完整性：代码/tres 里所有 res:// 路径必须存在 ---
refs = set()
pat = re.compile(r'res://[A-Za-z0-9_./\-]+\.(?:png|ogg|wav|tres|fnt|tscn|gd)')
for p in ROOT.rglob('*.gd'):
    if 'tests' in p.parts:
        continue
    refs |= set(pat.findall(p.read_text(errors='ignore')))
for p in ROOT.rglob('*.tres'):
    refs |= set(pat.findall(p.read_text(errors='ignore')))
missing = sorted(r for r in refs if not (ROOT / r[6:]).exists())
check(not missing, f"资源引用缺失: {missing}")

# --- 2. 导入设置：像素图必须无损、无 mipmap ---
bad_import = []
for imp in list((ROOT / 'assets').rglob('*.import')) + list((ROOT / 'addons').rglob('*.import')):
    txt = imp.read_text(errors='ignore')
    if 'type="texture"' in txt or 'importer="texture"' in txt:
        if re.search(r'compress/mode=[1-9]', txt):
            bad_import.append(str(imp.relative_to(ROOT)) + ': lossy')
        if re.search(r'mipmaps/generate=true', txt):
            bad_import.append(str(imp.relative_to(ROOT)) + ': mipmap')
check(not bad_import, f"导入设置有损/含 mipmap: {bad_import[:5]}")

# 全局默认纹理过滤必须是 Nearest（0）
proj = (ROOT / 'project.godot').read_text()
check('default_texture_filter=0' in proj, "全局纹理过滤非 Nearest")

# --- 3. 署名与许可文件存在 ---
for f in ['docs/ASSET_SOURCES.md', 'docs/ASSET_LICENSES.md',
          'addons/pixel_ui_scifi/LICENSE.txt']:
    check((ROOT / f).exists(), f"许可/来源文档缺失: {f}")
licenses = (ROOT / 'docs/ASSET_LICENSES.md').read_text()
check('CC BY 4.0' in licenses or 'CC0' in licenses, "授权清单未记录许可类型")
sources = (ROOT / 'docs/ASSET_SOURCES.md').read_text()
check('Crisp Pixel' in sources, "未记录 Crisp Pixel 木纹包评估结论")

# --- 4. 素材目录有实际文件 ---
for d, min_n in [('assets/audio/sfx', 15), ('assets/audio/bgm', 3),
                 ('assets/ui', 6), ('assets/vfx', 18)]:
    files = [f for f in (ROOT / d).rglob('*') if f.suffix in ('.ogg', '.wav', '.png')]
    check(len(files) >= min_n, f"{d} 素材数不足: {len(files)} < {min_n}")

# --- 5. 风格边界：全局主题必须 CJK 安全 ---
global_theme = ROOT / 'addons/pixel_ui_scifi/themes/project_global.tres'
check(global_theme.exists(), "全局主题文件缺失")
if global_theme.exists():
    gt = global_theme.read_text()
    check('pixel_ui_scifi_font.fnt' not in gt, "全局主题含 ASCII 字体（中文会变方块）")
    check('theme/custom' in proj and 'project_global.tres' in proj, "project.godot 未指向全局主题")

if fails:
    print(f"ASSET INTEGRITY AUDIT FAIL: {len(fails)}/{checks}")
    for f in fails:
        print("  - " + f)
    sys.exit(1)
print(f"ASSET INTEGRITY AUDIT PASS: {checks} checks (refs, import, license, inventory, style)")
