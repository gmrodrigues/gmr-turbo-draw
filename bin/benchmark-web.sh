#!/usr/bin/env bash
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
output="${1:?Informe a pasta de saída}"
revision="${2:-}"
entry="${TURBO_DRAW_BENCHMARK_ENTRY:-benchmark_runner}"
export_data="${TURBO_DRAW_EXPORT_DATA:-${XDG_DATA_HOME:-$HOME/.local/share}}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
work="$(mktemp -d /tmp/turbo-draw-benchmark-web.XXXXXX)"
trap 'rm -rf -- "$work"' EXIT
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
mkdir -p "$work/project"
if [[ -n "$revision" ]]; then
  revision="$(git -C "$project_root" rev-parse "$revision^{commit}")"
  git -C "$project_root" archive "$revision" assets scenes scripts project.godot export_presets.cfg | tar -x -C "$work/project"
else
  revision="$(git -C "$project_root" rev-parse HEAD)"
  if [[ -n "$(git -C "$project_root" status --short -- scripts scenes project.godot)" ]]; then
    revision+="+worktree.$(cd "$project_root" && rg --files scripts scenes -g '*.gd' -g '*.tscn' -g '*.tres' -0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-12)"
  fi
  cp -a "$project_root"/{assets,scenes,scripts,project.godot,export_presets.cfg} "$work/project/"
fi
cp "$project_root/scripts/validation/"{benchmark_runner,performance_trace}.gd "$work/project/scripts/validation/"
if [[ ! "$entry" =~ ^[a-z0-9_]+$ || ! -f "$work/project/scripts/validation/$entry.gd" ]]; then
  printf 'Entrada de benchmark inválida: %s\n' "$entry" >&2
  exit 1
fi
cat > "$work/project/benchmark.tscn" <<SCENE
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/validation/$entry.gd" id="1"]

[node name="Benchmark" type="Node"]
script = ExtResource("1")
SCENE
python3 - "$work/project" "${TURBO_DRAW_WEB_TEMPLATE:-}" "$entry" <<'PY'
import json
from pathlib import Path
import re
import sys

project = Path(sys.argv[1])
settings = project / "project.godot"
settings.write_text(re.sub(r"^run/main_scene=.*$", 'run/main_scene="res://benchmark.tscn"', settings.read_text(), flags=re.M))
presets = project / "export_presets.cfg"
text = presets.read_text().replace("scripts/validation/benchmark_runner.gd,", "")
if sys.argv[3] == "reference_benchmark":
    text = text.replace("scripts/validation/reference_benchmark.gd,", "")
if sys.argv[3] == "lighting_editor_benchmark":
    text = text.replace("scripts/validation/lighting_editor_benchmark.gd,", "")
if sys.argv[3] == "lighting_benchmark":
    for filename in ("lighting_benchmark.gd", "lighting_prototype.gdshader"):
        text = text.replace(f"scripts/validation/{filename},", "")
if sys.argv[2]:
    template = json.dumps(str(Path(sys.argv[2]).resolve()))
    text = text.replace("[preset.1.options]\n", f"[preset.1.options]\ncustom_template/release={template}\n")
presets.write_text(text)
PY
if [[ -z "${TURBO_DRAW_WEB_TEMPLATE:-}" ]] && [[ -d "$export_data/godot/export_templates" ]]; then
  mkdir -p "$XDG_DATA_HOME/godot"
  ln -s "$export_data/godot/export_templates" "$XDG_DATA_HOME/godot/export_templates"
fi
"${GODOT_BIN:-godot}" --headless --path "$work/project" --editor --import > "$output/import.txt" 2>&1
"${GODOT_BIN:-godot}" --headless --path "$work/project" --export-release Web "$output/index.html" > "$output/export.txt" 2>&1
if rg -n '^(SCRIPT ERROR|ERROR):' "$output/export.txt"; then exit 1; fi
python3 - "$output/index.html" "$revision" <<'PY'
import json
from pathlib import Path
import sys

page = Path(sys.argv[1])
revision = json.dumps(sys.argv[2])
script = """
<script>
window.turboDrawBenchRevision = REVISION;
let benchmarkMemory;
for (const name of ['instantiate', 'instantiateStreaming']) {
  const original = WebAssembly[name];
  if (!original) continue;
  WebAssembly[name] = async function (...args) {
    const result = await original.apply(this, args);
    const instance = result.instance || result;
    const memory = Object.values(instance.exports).find(value => value instanceof WebAssembly.Memory);
    if (memory) benchmarkMemory = memory;
    return result;
  };
}
window.turboDrawBenchWasmBytes = () => benchmarkMemory?.buffer.byteLength ?? null;
</script>
""".replace("REVISION", revision)
page.write_text(page.read_text().replace("</head>", script + "</head>"))
PY
printf 'Benchmark Web gerado em %s/index.html\n' "$output"
