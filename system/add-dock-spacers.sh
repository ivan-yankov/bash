function add-dock-spacers {
  cmd-dsc "Create and pin transparent spacer icons to the GNOME dock for grouping apps."
  cmd-dsc "Generates a transparent PNG icon, creates .desktop entries, and updates org.gnome.shell favorite-apps."
  cmd-arg count int =2 "Number of spacer icons to create and pin (default: 2)"
  cmd-flag -c --clean "Remove all created dock spacers from the dock and filesystem"
  cmd-example "add-dock-spacers 3"
  cmd-example "add-dock-spacers --clean"
  cmd-parse "$@" || return $CMD_RC

  local icon_dir="$HOME/.local/share/icons"
  local app_dir="$HOME/.local/share/applications"
  local icon_path="$icon_dir/dock-spacer-empty.png"

  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: python3 is required." >&2
    return 1
  fi

  if ! command -v gsettings >/dev/null 2>&1; then
    echo "Error: gsettings is required." >&2
    return 1
  fi

  # Remove spacers from GNOME favorite-apps and delete generated files
  if [[ -n "${ARG_clean:-}" && "${ARG_clean}" != "0" && "${ARG_clean}" != "false" ]]; then
    python3 - << 'EOF'
import ast
import subprocess

schema = "org.gnome.shell"
key = "favorite-apps"

raw = subprocess.check_output(["gsettings", "get", schema, key], text=True).strip()
if raw.startswith("@as "):
    raw = raw[4:]

favs = ast.literal_eval(raw)
cleaned = [app for app in favs if not (app.startswith("dock-spacer-") and app.endswith(".desktop"))]

if cleaned != favs:
    if cleaned:
        gvariant = "[" + ", ".join(f"'{app}'" for app in cleaned) + "]"
    else:
        gvariant = "@as []"
    subprocess.run(["gsettings", "set", schema, key, gvariant], check=True)
EOF

    rm -f "$app_dir"/dock-spacer-*.desktop "$icon_path"

    if command -v update-desktop-database >/dev/null 2>&1; then
      update-desktop-database "$app_dir" >/dev/null 2>&1 || true
    fi

    echo "Removed all dock spacers."
    return 0
  fi

  # Validate count argument
  if ! [[ "$ARG_count" =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: count must be a positive integer." >&2
    return 1
  fi

  mkdir -p "$icon_dir" "$app_dir"

  # Generate a 64x64 transparent PNG icon
  python3 - "$icon_path" << 'EOF'
import struct
import sys
import zlib

out_path = sys.argv[1]

def png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    return struct.pack("!I", len(data)) + chunk + struct.pack("!I", zlib.crc32(chunk) & 0xFFFFFFFF)

ihdr = struct.pack("!IIBBBBB", 64, 64, 8, 6, 0, 0, 0)
raw = b"".join(b"\x00" + b"\x00\x00\x00\x00" * 64 for _ in range(64))
idat = zlib.compress(raw)
png = b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr) + png_chunk(b"IDAT", idat) + png_chunk(b"IEND", b"")

with open(out_path, "wb") as f:
    f.write(png)
EOF

  # Create .desktop entries for each spacer
  local i desktop_file
  for ((i = 1; i <= ARG_count; i++)); do
    desktop_file="$app_dir/dock-spacer-${i}.desktop"
    cat << EOF > "$desktop_file"
[Desktop Entry]
Name=Spacer ${i}
Comment=Empty space in dock
Exec=true
Icon=${icon_path}
Terminal=false
Type=Application
NoDisplay=false
EOF
    chmod 644 "$desktop_file"
  done

  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$app_dir" >/dev/null 2>&1 || true
  fi

  # Append new spacers to GNOME favorite-apps
  python3 - "$ARG_count" << 'EOF'
import ast
import subprocess
import sys

count = int(sys.argv[1])
schema = "org.gnome.shell"
key = "favorite-apps"

raw = subprocess.check_output(["gsettings", "get", schema, key], text=True).strip()
if raw.startswith("@as "):
    raw = raw[4:]

favs = ast.literal_eval(raw)
updated = list(favs)

for i in range(1, count + 1):
    entry = f"dock-spacer-{i}.desktop"
    if entry not in updated:
        updated.append(entry)

if updated != favs:
    gvariant = "[" + ", ".join(f"'{app}'" for app in updated) + "]"
    subprocess.run(["gsettings", "set", schema, key, gvariant], check=True)
EOF

  echo "Added ${ARG_count} dock spacer(s)."
}
