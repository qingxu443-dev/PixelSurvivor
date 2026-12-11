#!/usr/bin/env python3
"""专属分支"纸面升级"审计（静态部分）。

检查每个角色的 6 条专属分支在战斗代码里是否有真实的等级读取：
- lv("id")：等级直接参与数值/阈值判断
- bp("id")：走通用伤害公式，每级 +12%（每 5 级额外 +20%）
- skills.has/get("id")：作为进化或开关被读取

完全没有任何读取的分支就是"纸面技能"—— 升级卡在提示玩家变强，
但战斗里等级的每一级都读不到，例如 1.0 阶段修复前的 circulation /
sacrifice 就是这种情况（当时只有阈值分支读 lv，中间级是空的）。

另外检查一类高风险模式：无 bp() 兜底、等级只在 mini/maxi 封顶里出现
的分支。这类分支在封顶等级之后很可能出现"空级"，需要人工确认
（脚本会列出供复核，不直接判失败）。

用法：python3 tests/upgrade_audit.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = (ROOT / "data.gd").read_text(encoding="utf-8")
CODE = "\n".join(
    p.read_text(encoding="utf-8")
    for p in ROOT.rglob("*.gd")
    if "tests" not in p.parts and p.is_file()
)

branches: dict[str, list[str]] = {}
for hero, body, _ in re.findall(
    r'\n\t"(\w+)": \{(.*?)(?=\n\t"(\w+)": \{|\Z)', DATA, re.S
):
    m = re.search(r'\t\t"exclusive": \{(.*?)\n\t\t\},', body, re.S)
    if m:
        branches[hero] = re.findall(r'\t\t\t"(\w+)": \[', m.group(1))

dead: list[str] = []
suspect: list[str] = []
for hero, ids in branches.items():
    for sid in ids:
        pat = re.compile(re.escape(sid))
        lv = len(re.findall(r'\blv\(\s*["\']' + re.escape(sid) + r'["\']', CODE))
        bp = len(re.findall(r'\bbp\(\s*["\']' + re.escape(sid) + r'["\']', CODE))
        hs = len(re.findall(r'skills\.(?:has|get)\(\s*["\']' + re.escape(sid) + r'["\']', CODE))
        if lv + bp + hs == 0:
            dead.append(f"{hero}.{sid}")
        elif bp == 0:
            # 无伤害兜底：检查是否存在随等级连续变化的算术表达式
            uses = []
            for m in re.finditer(
                r'lv\(\s*["\']' + re.escape(sid) + r'["\']\s*\)', CODE
            ):
                uses.append(CODE[max(0, m.start() - 40):min(len(CODE), m.end() + 60)])
            linear = any(
                re.search(r'(?:[\d.]+\s*[-+*/]\s*)+(?:float\()?lv\(', u) or
                re.search(r'lv\([^)]*\)\s*[-+*/]\s*[\d.]+', u) or
                re.search(r'=\s*float\(lv\(', u)
                for u in uses
            )
            if not linear:
                suspect.append(f"{hero}.{sid} (lv x{lv}, 无 bp)")

if dead:
    print("UPGRADE AUDIT FAILED — 从未被战斗代码读取的分支:")
    for d in dead:
        print("  -", d)
    sys.exit(1)

total = sum(len(v) for v in branches.values())
print(f"UPGRADE AUDIT PASS: {total} exclusive branches all have live level reads")
if suspect:
    print("人工复核建议（阈值封顶后可能空级，需确认每级都有收益）:")
    for s in suspect:
        print("  ?", s)
