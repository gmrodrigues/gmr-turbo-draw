#!/usr/bin/env bash
set -euo pipefail
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
cache_dir="${TURBO_DRAW_TOOL_CACHE:-$HOME/.cache/turbo-draw-tools}"
mkdir -p "$cache_dir" "$HOME/.local/bin" "$HOME/.local/share/godot/export_templates/$version.stable" .local/templates
fetch() {
  local name="$1" digest="$2"
  if [[ ! -f "$cache_dir/$name" ]]; then curl -fL --retry 3 "$base/$name" -o "$cache_dir/$name"; fi
  printf '%s  %s\n' "$digest" "$cache_dir/$name" | sha256sum --check
}
fetch "Godot_v$version-stable_linux.x86_64.zip" cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4
fetch "Godot_v$version-stable_export_templates.tpz" f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011
unzip -qo "$cache_dir/Godot_v$version-stable_linux.x86_64.zip" -d "$cache_dir/engine"
ln -sf "$cache_dir/engine/Godot_v$version-stable_linux.x86_64" "$HOME/.local/bin/godot"
chmod +x "$HOME/.local/bin/godot"
unzip -qo "$cache_dir/Godot_v$version-stable_export_templates.tpz" 'templates/*' -d "$cache_dir/export"
cp -a "$cache_dir/export/templates/." "$HOME/.local/share/godot/export_templates/$version.stable/"
ln -sf "$HOME/.local/share/godot/export_templates/$version.stable/linux_release.x86_64" .local/templates/linux_release.x86_64
if [[ -n "${GITHUB_PATH:-}" ]]; then echo "$HOME/.local/bin" >> "$GITHUB_PATH"; fi
