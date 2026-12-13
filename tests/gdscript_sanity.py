#!/usr/bin/env python3
"""Lightweight GDScript lexical and indentation heuristic; not an engine parser."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
FILES = sorted(ROOT.rglob('*.gd'))
PAIRS = {')': '(', ']': '[', '}': '{'}
errors = []


def strip_comment(line: str) -> str:
    """Drop a trailing # comment, ignoring # inside string literals."""
    quote = None
    escaped = False
    for index, ch in enumerate(line):
        if quote:
            if escaped:
                escaped = False
            elif ch == '\\':
                escaped = True
            elif ch == quote:
                quote = None
            continue
        if ch in ('"', "'"):
            quote = ch
        elif ch == '#':
            return line[:index]
    return line


for path in FILES:
    text = path.read_text(encoding='utf-8')
    stack = []
    quote = None
    escaped = False
    previous_indent = 0
    previous_code = None
    for line_no, line in enumerate(text.splitlines(), 1):
        stripped = line.lstrip(' \t')
        if not stripped:
            continue
        prefix = line[:len(line) - len(stripped)]
        if not stripped.startswith('#'):
            if ' ' in prefix and '\t' in prefix:
                errors.append(f'{path}:{line_no}: mixed tabs and spaces in indentation')
            if prefix.count(' ') > 0:
                errors.append(f'{path}:{line_no}: GDScript indentation should use tabs')

        depth_at_start = len(stack)
        i = 0
        while i < len(line):
            ch = line[i]
            if quote:
                if escaped:
                    escaped = False
                elif ch == '\\':
                    escaped = True
                elif ch == quote:
                    quote = None
                i += 1
                continue
            if ch == '#':
                break
            if ch in ('"', "'"):
                quote = ch
            elif ch in '([{':
                stack.append((ch, line_no))
            elif ch in ')]}':
                if not stack or stack[-1][0] != PAIRS[ch]:
                    errors.append(f'{path}:{line_no}: unexpected {ch}')
                else:
                    stack.pop()
            i += 1

        # Check block indentation only for complete statements outside multiline expressions.
        if depth_at_start == 0 and len(stack) == 0 and not stripped.startswith('#'):
            indent = prefix.count('\t')
            code = strip_comment(stripped).rstrip()
            if previous_code is None:
                if indent != 0:
                    errors.append(f'{path}:{line_no}: top-level statement is indented')
            else:
                if indent > previous_indent:
                    if previous_code.endswith(':') and indent == previous_indent + 1:
                        pass
                    elif previous_code.endswith(':'):
                        errors.append(f'{path}:{line_no}: block indentation jumps more than one level')
                    else:
                        errors.append(f'{path}:{line_no}: unexpected indentation increase')
                elif indent < previous_indent:
                    if previous_code.endswith(':'):
                        errors.append(f'{path}:{line_no}: expected an indented block after header')
            previous_indent = indent
            previous_code = code
        elif depth_at_start > 0 and len(stack) == 0:
            # This line closed a multiline array / dictionary / call expression.
            previous_indent = prefix.count('\t')
            previous_code = strip_comment(stripped).rstrip()
        elif len(stack) > 0:
            previous_code = None

    if quote:
        errors.append(f'{path}: unterminated string literal')
    if stack:
        errors.append(f'{path}: unclosed delimiters {stack[-5:]}')

if errors:
    print('\n'.join(errors))
    print(f'GDSCRIPT SANITY HEURISTIC: FAIL ({len(errors)} issues)')
    sys.exit(1)
print(f'GDSCRIPT SANITY HEURISTIC: PASS ({len(FILES)} files; not a Godot engine parser)')
