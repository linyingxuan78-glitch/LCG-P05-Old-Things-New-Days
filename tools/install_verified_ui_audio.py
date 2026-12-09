"""Install the exact, previously verified CC0 media pack; no network."""
import argparse
import csv
import hashlib
import io
import pathlib
import subprocess
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
PACK = ROOT / "tools/vendor/ui_cc0_overlay.zip"
EXPECTED = "64f1476438dcb81b6631cd03e58e03e07f671fa3250973c31284019b06dbf7ea"
ROLES = {"achievement", "cancel", "click_alt", "confirm", "error", "notification", "panel_close", "panel_open", "sale", "transition"}
LICENSES = {"game_media/licenses/kenney_interface-sounds_License.txt", "game_media/licenses/kenney_ui-audio_License.txt", "game_media/licenses/ui_cc0_manifest.csv"}
MANIFEST = "game_media/licenses/ui_cc0_manifest.csv"

def digest(data):
    return hashlib.sha256(data).hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot-import', action='store_true', help='Use only for Windows builder with mandatory subsequent Godot strict media checks. The identical pinned pack is independently FFmpeg-decoded in strict Linux QA.')
    args = parser.parse_args()
    raw = PACK.read_bytes()
    if digest(raw) != EXPECTED:
        raise SystemExit("Vendored CC0 pack SHA-256 mismatch")
    assets = {"game_media/audio/ui_cc0_" + role + ".ogg" for role in ROLES}
    expected = assets | LICENSES | {"README.txt"}
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        names = archive.namelist()
        if len(names) != len(expected) or set(names) != expected or archive.testzip() is not None:
            raise SystemExit("Unexpected or damaged CC0 pack contents")
        content = {name: archive.read(name) for name in assets | LICENSES}
    records = list(csv.DictReader(io.StringIO(content[MANIFEST].decode("utf-8"))))
    if len(records) != len(ROLES) or {r["role"] for r in records} != ROLES:
        raise SystemExit("Missing or duplicate role in CC0 manifest")
    for row in records:
        path = "game_media/audio/ui_cc0_" + row["role"] + ".ogg"
        if row["asset"] != path or row["license"] != "CC0-1.0" or digest(content[path]) != row["asset_sha256"]:
            raise SystemExit("Invalid audio provenance: " + path)
        if not args.godot_import:
            subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-nostdin", "-f", "ogg", "-i", "pipe:0", "-f", "null", "-"], input=content[path], check=True)
    for name, data in content.items():
        target = ROOT / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    # Existing export preset explicitly includes licenses/*.txt and *.csv.
    for name in LICENSES:
        # Godot treats .csv as a translation resource by default. Preserve the
        # complete original CSV bytes in a .txt file for raw runtime access.
        filename = "UI_CC0_" + pathlib.Path(name).name
        if name == MANIFEST:
            filename = "UI_CC0_ui_cc0_manifest.txt"
        target = ROOT / "licenses" / filename
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(content[name])
    if args.godot_import:
        print("Pinned bytes verified; mandatory Godot strict loading and export checks still required.")
    else:
        print("Verified and installed all 10 pinned CC0 roles; licenses preserved; FFmpeg decode passed.")

if __name__ == "__main__":
    main()
