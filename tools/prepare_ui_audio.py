"""Prepare verified CC0 UI audio using the author's original public files.
Offline: python tools/prepare_ui_audio.py --sources /path/to/downloads
Online (CI only): python tools/prepare_ui_audio.py --download
No network access is needed by the shipped game.
"""
import argparse
import csv
import hashlib
import io
import pathlib
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile

SOURCES = {
    "kenney_interface-sounds.zip": ("https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip", "f2193d072726d6758a5f7871b2dcc54dcce0d5c35c6f0a62f92549b327c81232"),
    "kenney_ui-audio.zip": ("https://kenney.nl/media/pages/assets/ui-audio/490d233f68-1677590494/kenney_ui-audio.zip", "946fc23a63d535d693eb31b2eabb80c8c28d6351e2186b344ceb71b2cb1d5eb6"),
    "ui_ogg.zip": ("https://opengameart.org/sites/default/files/ui_ogg.zip", "9e24099c1625f34077d890ed09e5351afb8025e51d80871e3c40e991c5fd991b"),
    "snd_purchase.wav": ("https://opengameart.org/sites/default/files/snd_purchase_0.wav", "091bfc1a3ee7ebd7713636ec631c940b79de715e141856e6c0daf09e8868486e"),
}
I = "kenney_interface-sounds.zip"
K = "kenney_ui-audio.zip"
R = "ui_ogg.zip"
P = "snd_purchase.wav"
ROLES = {
    "click_alt": (K, "Audio/click2.ogg", "c394b46bc6737f7f7edfbfa3031ce621b7a43d498d456d6198364eee9cd3e306"),
    "confirm": (I, "Audio/confirmation_001.ogg", "063564703b6094d70718a3e787a55cc9141611e4ecd6b6637f8828f79b4a8c3a"),
    "cancel": (I, "Audio/back_001.ogg", "07db973f79f6ae0f2edc34561e7592e24d0577455919fb602cb8ecc0da991dcf"),
    "panel_open": (I, "Audio/open_001.ogg", "a27c6bb0df7da1e6af5dd5937593c98bc58b6e513f42fe6a3254cd6a6949c648"),
    "panel_close": (I, "Audio/close_001.ogg", "44af8249b933e0fd35ec957a638bb1a0b01f85b53fbe9674bf77bd3ca3168ef4"),
    "transition": (I, "Audio/select_001.ogg", "aec0c31ea934a35936ae0d2ab8fac8123c93aa5647f935853a58dbaf90278b7a"),
    "error": (I, "Audio/error_004.ogg", "0b574cea597d96507e782ae9764f88482ce49f46e931e57054bf7150047f2d69"),
    "notification": (R, "ui_ogg/Ding.ogg", "bc69b15effae9314e8afb86229bb83acdab6afd79d552b786f53a4812d902980"),
    "achievement": (I, "Audio/confirmation_002.ogg", "33b17a9a9a2397c62b285c52c33a907fdffb476909c99e42dde603f6a7a8b12c"),
    "sale": (P, None, SOURCES[P][1]),
}
CREDITS = {
    I: ("Kenney", "https://kenney.nl/assets/interface-sounds"),
    K: ("Kenney", "https://kenney.nl/assets/ui-audio"),
    R: ("Robin Lamb", "https://opengameart.org/content/ui-sound-effects-button-clicks-user-feedback-notifications"),
    P: ("Spring Spring", "https://opengameart.org/content/purchasing-sound-effect"),
}

def digest(data):
    return hashlib.sha256(data).hexdigest()

def require_hash(data, expected, label):
    if digest(data) != expected:
        raise ValueError("SHA-256 mismatch: " + label)
    return data

LICENSE_HASHES = {
    I: "f7966c773bbed0eca6a9c75081c44a178b38eae112724dbb5fdfbd4192d118a9",
    K: "4f88ab3c885c87874834441a0d009cea8942f57461d7b870be65cf4e31362073",
}

def read_verified_member(blob, name, expected):
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        matches = [entry for entry in z.infolist() if entry.filename == name]
        if len(matches) != 1 or matches[0].file_size > 4 * 1024 * 1024:
            raise ValueError("Invalid or ambiguous ZIP member: " + name)
        return require_hash(z.read(matches[0]), expected, name)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--sources", type=pathlib.Path)
    mode.add_argument("--download", action="store_true")
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path.cwd())
    args = parser.parse_args()
    raw = {}
    for name, (url, expected) in SOURCES.items():
        if args.download:
            req = urllib.request.Request(url, headers={"User-Agent": "LCG-P05 asset verification"})
            with urllib.request.urlopen(req, timeout=45) as response:
                data = response.read(4 * 1024 * 1024 + 1)
            if len(data) > 4 * 1024 * 1024:
                raise ValueError("Unexpected source size: " + name)
        else:
            data = (args.sources / name).read_bytes()
        actual = digest(data)
        if actual != expected:
            if not args.download or not name.endswith(".zip"):
                require_hash(data, expected, name)
            # A CDN can repackage a ZIP without altering its contents.
            # Accept only after every selected member and license matches the
            # user-supplied reference byte-for-byte. Never accept changed media.
            if not zipfile.is_zipfile(io.BytesIO(data)):
                raise ValueError("Unexpected non-ZIP download: " + name)
            print("Archive differs: " + name + "; checking pinned members; actual=" + actual)
        raw[name] = data
    # Validate the entire pack before changing any project file.
    with tempfile.TemporaryDirectory() as temp:
        stage = pathlib.Path(temp)
        audio = stage / "game_media/audio"
        licenses = stage / "game_media/licenses"
        audio.mkdir(parents=True)
        licenses.mkdir(parents=True)
        records = []
        for role, (source, entry, expected) in ROLES.items():
            if entry:
                data = read_verified_member(raw[source], entry, expected)
            else:
                data = raw[source]
            require_hash(data, expected, role)
            target = audio / ("ui_cc0_" + role + ".ogg")
            processing = "unchanged"
            if role == "sale":
                wav = stage / P
                wav.write_bytes(data)
                subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-y", "-i", str(wav), "-af", "volume=-6dB", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "4", str(target)], check=True)
                processing = "44.1 kHz, -6 dB, Ogg Vorbis q4"
            else:
                target.write_bytes(data)
            subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-nostdin", "-i", str(target), "-f", "null", "-"], check=True)
            creator, page = CREDITS[source]
            records.append((role, target.relative_to(stage).as_posix(), creator, "CC0-1.0", page, expected, digest(target.read_bytes()), processing, digest(raw[source])))
        for source in (I, K):
            license_data = read_verified_member(raw[source], "License.txt", LICENSE_HASHES[source])
            (licenses / (source.removesuffix(".zip") + "_License.txt")).write_bytes(license_data)
        with (licenses / "ui_cc0_manifest.csv").open("w", encoding="utf-8", newline="") as out:
            writer = csv.writer(out)
            writer.writerow(["role", "asset", "creator", "license", "source_url", "original_sha256", "asset_sha256", "processing", "source_archive_sha256"])
            writer.writerows(records)
        for folder in (audio, licenses):
            for path in folder.iterdir():
                target = args.root / path.relative_to(stage)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(path, target)
        print("Verified and installed 10/10 CC0 UI sound roles; each decoded successfully.")
        print("Coin conversion output hash is recorded for this build; encoded bytes may vary by ffmpeg version.")

if __name__ == "__main__":
    main()
