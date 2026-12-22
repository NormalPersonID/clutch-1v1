#!/bin/bash
# Buduje paczkę gry na Windows (plik .zip gotowy do wrzucenia na GitHub Releases).
# Wymaga edytora GodotSteam 4.7.2 dla Linuksa i szablonów eksportu GodotSteam 4.7.2:
#   https://codeberg.org/godotsteam/godotsteam/releases/tag/v4.24
# Użycie: TOOLS=/sciezka/do/narzedzi tools/build_windows.sh
set -euo pipefail

TOOLS=${TOOLS:-/projects/sandbox/.tools}
GODOT=${GODOT:-$TOOLS/godot/godotsteam.472.editor.x86_64}
TEMPLATES=${TEMPLATES:-$TOOLS/godot/win64}
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION=$(grep -oP 'config/version="\K[^"]+' "$ROOT/project.godot")
OUT="$ROOT/build/windows/Clutch1v1"
ZIP="$ROOT/build/Clutch1v1-v$VERSION-windows.zip"

export LD_LIBRARY_PATH="$(dirname "$GODOT"):${LD_LIBRARY_PATH:-}"

cat > "$ROOT/export_presets.cfg" <<CFG
[preset.0]

name="Windows Desktop"
platform="Windows Desktop"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="tools/*"
export_path="build/windows/Clutch1v1/Clutch1v1.exe"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug="$TEMPLATES/godotsteam.472.debug.template.win64.exe"
custom_template/release="$TEMPLATES/godotsteam.472.template.win64.exe"
debug/export_console_wrapper=0
binary_format/embed_pck=true
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
binary_format/architecture="x86_64"
codesign/enable=false
application/modify_resources=false
application/icon=""
application/file_version="$VERSION.0"
application/product_version="$VERSION.0"
application/company_name="Clutch 1v1"
application/product_name="Clutch 1v1"
application/file_description="Clutch 1v1"
application/copyright=""
application/trademarks=""
application/export_angle=0
application/export_d3d12=0
CFG

rm -rf "$OUT" "$ZIP"
mkdir -p "$OUT"
"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT" --export-release "Windows Desktop" "$OUT/Clutch1v1.exe"

# Biblioteka Steama i numer aplikacji testowej (480) muszą leżeć obok pliku .exe.
cp "$TEMPLATES/steam_api64.dll" "$OUT/"
printf "480" > "$OUT/steam_appid.txt"
cp "$ROOT/tools/CZYTAJ_MNIE.txt" "$OUT/CZYTAJ MNIE.txt"

(cd "$(dirname "$OUT")" && python3 -m zipfile -c "$ZIP" "$(basename "$OUT")")
ls -la "$OUT"
echo "Gotowe: $ZIP ($(du -h "$ZIP" | cut -f1))"
