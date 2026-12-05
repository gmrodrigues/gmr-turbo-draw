#!/usr/bin/env bash
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
mode=(--headless)
if [[ "${1:-}" == --visual ]]; then mode=(); shift; fi
archive="${1:-$project_root/dist/turbo-draw-linux-x86_64.tar.xz}"
output="${2:-$project_root/.local/package-test}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
archive="$(realpath "$archive")"
test_home="$(mktemp -d /tmp/turbo-draw-package.XXXXXX)"
trap 'rm -rf -- "$test_home"' EXIT
mkdir "$test_home/folder with spaces"
tar -xJf "$archive" -C "$test_home/folder with spaces"
package="$test_home/folder with spaces/turbo-draw-linux-x86_64"
(cd "$package" && sha256sum --check SHA256SUMS) > "$output/integrity.txt"
export XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" XDG_CACHE_HOME="$test_home/cache"
export TURBO_DRAW_SMOKE_CAPTURE="$output/package.png"
# Restrict PATH to system tools: no Godot/Node installed in the user bin directory.
export PATH=/usr/bin:/bin
cd "$test_home"
timeout 45 "$package/launch.sh" "${mode[@]}" -- --self-test > "$output/smoke.txt" 2>&1
cat "$output/smoke.txt"
if ! rg -q '^RESULT PACKAGE: .* 0 failures$' "$output/smoke.txt" || rg -q '^(FAIL |SCRIPT ERROR:|ERROR:)' "$output/smoke.txt"; then exit 1; fi
timeout 15 "$package/launch.sh" --headless --quit-after 3 > "$output/startup.txt" 2>&1
if rg -q '^(SCRIPT ERROR:|ERROR:)' "$output/startup.txt"; then cat "$output/startup.txt"; exit 1; fi
cp "$test_home/data/godot/app_userdata/GMR Turbo Draw/package-smoke.tdraw" "$output/"
cp -r "$test_home/data/godot/app_userdata/GMR Turbo Draw/package-sequence" "$output/"
printf 'PACKAGE_VALIDATED: %s\n' "$archive"
