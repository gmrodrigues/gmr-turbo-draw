#!/usr/bin/env bash
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
output="${1:-$project_root/.local/benchmark}"
if [[ $# -gt 0 ]]; then shift; fi
mkdir -p "$output"
output="$(cd "$output" && pwd)"
test_home="$(mktemp -d /tmp/turbo-draw-bench.XXXXXX)"
trap 'rm -rf -- "$test_home"' EXIT
export XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" XDG_CACHE_HOME="$test_home/cache"
export TURBO_DRAW_BENCH_REVISION="$(git -C "$project_root" rev-parse HEAD)"
if [[ -n "$(git -C "$project_root" status --short -- scripts scenes project.godot)" ]]; then
 TURBO_DRAW_BENCH_REVISION+="+worktree.$(cd "$project_root" && rg --files scripts scenes -g '*.gd' -g '*.tscn' -g '*.tres' -0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12)"
fi
for scenario in ${TURBO_DRAW_BENCH_SCENARIOS:-small reference large_sparse max_sparse dense}; do
 export TURBO_DRAW_BENCH_REPORT="$output/$scenario.json"
 if ! timeout "${TURBO_DRAW_BENCH_TIMEOUT:-180}" "${GODOT_BIN:-godot}" --path "$project_root" --script res://scripts/validation/benchmark.gd -- "$scenario" "$@" > "$output/$scenario.txt" 2>&1; then
  cat "$output/$scenario.txt"
  exit 1
 fi
 if ! rg -q '^BENCH_RESULT:' "$output/$scenario.txt" || rg -q '^(SCRIPT ERROR:|ERROR:)' "$output/$scenario.txt"; then cat "$output/$scenario.txt"; exit 1; fi
 printf 'Medido: %s\n' "$scenario"
done
