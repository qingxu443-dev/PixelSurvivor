#!/usr/bin/env bash
# Strict failure detection for Godot headless logs in CI.
#
# Godot emits a few known-harmless lines on headless shutdown and first import.
# These must not fail CI. Everything else matching the given patterns does.
#
# Usage:
#   ci_strict_grep.sh <logfile> [extra_ere ...]
# Exit 0 if no real error found, 1 otherwise (and prints the offending lines).
set -uo pipefail

log="$1"
shift

if [ ! -f "$log" ]; then
  echo "ci_strict_grep: log file not found: $log" >&2
  exit 1
fi

# Filter out Godot's known-harmless shutdown / import noise.
#   - "N resources still in use at exit"  -> emitted on headless --quit
#   - first-import ".ctex"/resource load failures are handled by the warm pass
#     in the import step, so they should not appear in strict logs; if they do,
#     we still treat them as errors (do NOT filter those here).
filtered="$(grep -vE 'resources still in use at exit' "$log" || true)"

# Build the combined ERE: base engine errors + any caller-supplied patterns.
pattern='SCRIPT ERROR:|ERROR:'
for extra in "$@"; do
  pattern="$pattern|$extra"
done

hits="$(printf '%s\n' "$filtered" | grep -E "$pattern" || true)"
if [ -n "$hits" ]; then
  printf '%s\n' "$hits"
  exit 1
fi
exit 0
