#!/usr/bin/env bash
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_home="$(mktemp -d /tmp/turbo-draw-test.XXXXXX)"
trap 'rm -rf -- "$test_home"' EXIT
export XDG_CONFIG_HOME="$test_home/config"
export XDG_DATA_HOME="$test_home/data"
export XDG_CACHE_HOME="$test_home/cache"
exec_args=(--headless)
if [[ "${1:-}" == "--visual" ]]; then
  exec_args=()
  shift
fi
for suite in m1 m2 m3 m4 sketch alt planes guide picker m6 context integration area shadow_preview paint_closure sketch_preview history_keys lighting_model lighting_preview mixed_lighting; do
  suite_log="$test_home/$suite.txt"
  if ! timeout "${TURBO_DRAW_TEST_TIMEOUT:-180}" "${GODOT_BIN:-godot}" --path "$project_root" "${exec_args[@]}" --script "res://tests/${suite}_test.gd" "$@" > "$suite_log" 2>&1; then
    cat "$suite_log"
    exit 1
  fi
  cat "$suite_log"
  suite_passed=false
  suite_error=false
  while IFS= read -r line; do
    if [[ "$line" =~ ^RESULT.*[[:space:]]0[[:space:]]failures$ ]]; then suite_passed=true; fi
    if [[ "$line" == "SCRIPT ERROR:"* || "$line" == "ERROR:"* || "$line" == "FAIL "* ]]; then suite_error=true; fi
  done < "$suite_log"
  if [[ "$suite_passed" != true || "$suite_error" == true ]]; then
    echo "Falha na suíte $suite: resultado ausente ou erro do Godot." >&2
    exit 1
  fi
done
