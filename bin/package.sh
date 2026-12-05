#!/usr/bin/env bash
set -euo pipefail
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_root"
engine="${GODOT_BIN:-godot}"
if [[ "$("$engine" --version)" != 4.7.2.stable.official.ed1daf0bf ]]; then
  echo 'O pacote requer Godot 4.7.2 stable.' >&2; exit 1
fi
build_home="$(mktemp -d /tmp/turbo-draw-build.XXXXXX)"
trap 'rm -rf -- "$build_home"' EXIT
export XDG_CONFIG_HOME="$build_home/config" XDG_DATA_HOME="$build_home/data" XDG_CACHE_HOME="$build_home/cache"
template=.local/templates/linux_release.x86_64
expected=d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63
if [[ ! -f "$template" ]]; then python3 bin/fetch-linux-template.py "$template"; fi
if ! printf '%s  %s\n' "$expected" "$template" | sha256sum --check --status; then
  echo 'Template Linux com SHA256 inesperado; remova o cache .local/templates e tente novamente.' >&2
  exit 1
fi
package=dist/turbo-draw-linux-x86_64
mkdir -p "$package"
"$engine" --headless --path "$project_root" --editor --import > "$build_home/import.txt" 2>&1
cat "$build_home/import.txt"
if rg -q '^(SCRIPT ERROR:|ERROR:)' "$build_home/import.txt"; then exit 1; fi
"$engine" --headless --path "$project_root" --export-release 'Linux x86_64' "$project_root/$package/turbo-draw" > "$build_home/export.txt" 2>&1
cat "$build_home/export.txt"
if rg -q '^(SCRIPT ERROR:|ERROR:)' "$build_home/export.txt"; then exit 1; fi
cp packaging/launch.sh packaging/LEIA-ME.txt packaging/GODOT-LICENSE.txt packaging/GODOT-COPYRIGHT.txt "$package/"
chmod +x "$package/turbo-draw" "$package/launch.sh"
# Normalize archive metadata. The engine binary/PCK may differ across engine builds.
python3 - <<'PY'
import hashlib, pathlib, tarfile
root=pathlib.Path('dist/turbo-draw-linux-x86_64')
files=sorted(p for p in root.iterdir() if p.is_file() and p.name != 'SHA256SUMS')
(root/'SHA256SUMS').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in files))
with tarfile.open('dist/turbo-draw-linux-x86_64.tar.xz','w:xz',preset=1) as archive:
 for path in sorted(root.rglob('*')):
  info=archive.gettarinfo(str(path), arcname=str(path.relative_to('dist')))
  info.uid=info.gid=info.mtime=0;info.uname=info.gname=''
  with path.open('rb') as stream: archive.addfile(info,stream)
p=pathlib.Path('dist/turbo-draw-linux-x86_64.tar.xz')
p.with_suffix(p.suffix+'.sha256').write_text(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n')
PY
printf 'Pacote: %s/dist/turbo-draw-linux-x86_64.tar.xz\n' "$project_root"
