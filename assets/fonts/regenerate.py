#!/usr/bin/env python3
"""Rebuild the offline UI and player-name font from a verified Google Fonts blob."""

from __future__ import annotations

import argparse
import base64
import hashlib
import io
import json
import os
from pathlib import Path
import unicodedata
import urllib.request

import fontTools
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


FONT_BLOB = "fb0637bafbcd804fe32152370a1225990745b4bc"
LICENSE_BLOB = "1c9f43281b8f216c5461fe9ac729afbade7724e4"
SOURCE_COMMIT = "a85815a42757630ce188fdad368c2dfc444d4773"
SOURCE_SHA256 = "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da"
LICENSE_SHA256 = "1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9"
SOURCE_URL = (
    f"https://raw.githubusercontent.com/google/fonts/{SOURCE_COMMIT}/"
    "ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf"
)
PACKAGE_GROUPS = ("app_lib", "app_widget", "app_bloc", "app_form", "app_plugin")
# This pinned font lacks U+9FF0..9FFF. Keep the player-name validator aligned.
PLAYER_NAME_RANGES = ((0x30, 0x39), (0x41, 0x5A), (0x61, 0x7A), (0x4E00, 0x9FEF))
GENERATED_DIRECTORIES = {
    ".dart_tool",
    ".fvm",
    ".git",
    ".pub-cache",
    ".symlinks",
    "build",
    "ephemeral",
    "node_modules",
}


def collect_source_files(project_root: Path) -> list[Path]:
    """Collect root and workspace package libraries, never generated copies."""
    library_roots = [project_root / "lib"]
    for group_name in PACKAGE_GROUPS:
        group = project_root / group_name
        if not group.is_dir() or group.is_symlink():
            continue
        for current, directories, files in os.walk(group):
            directories[:] = sorted(
                name
                for name in directories
                if name not in GENERATED_DIRECTORIES
                and not (Path(current) / name).is_symlink()
            )
            if (
                "pubspec.yaml" in files
                and not (Path(current) / "pubspec.yaml").is_symlink()
            ):
                library_roots.append(Path(current) / "lib")
    source_files = []
    for library_root in library_roots:
        if not library_root.is_dir() or library_root.is_symlink():
            continue
        for current, directories, files in os.walk(library_root):
            directories[:] = sorted(
                name
                for name in directories
                if name not in GENERATED_DIRECTORIES
                and not (Path(current) / name).is_symlink()
            )
            source_files.extend(
                Path(current) / name
                for name in sorted(files)
                if name.endswith(".dart") and not (Path(current) / name).is_symlink()
            )
    content = [
        project_root / "assets/content/prologue.json",
        project_root / "assets/content/finale.json",
        project_root / "app_lib/game_characters/lib/content/characters.json",
        *sorted(project_root.glob("app_lib/story_*/lib/content/manifest.json")),
        *sorted(project_root.glob("app_lib/story_*/lib/content/chapter.json")),
    ]
    return sorted(set(source_files)) + content


def required_codepoints(source_files: list[Path]) -> set[int]:
    return {
        ord(character)
        for path in source_files
        for character in path.read_text(encoding="utf-8")
        if not unicodedata.category(character).startswith("C")
    }


def codepoint_ranges(codepoints: set[int]) -> list[str]:
    """Represent exact coverage compactly as inclusive Unicode ranges."""
    ranges = []
    ordered = sorted(codepoints)
    if not ordered:
        return ranges
    start = end = ordered[0]
    for codepoint in ordered[1:]:
        if codepoint == end + 1:
            end = codepoint
        else:
            ranges.append(f"U+{start:04X}..U+{end:04X}")
            start = end = codepoint
    ranges.append(f"U+{start:04X}..U+{end:04X}")
    return ranges


def read_verified_blob(local_path: Path | None, blob: str, sha256: str) -> bytes:
    if local_path is not None:
        data = local_path.read_bytes()
    else:
        request = urllib.request.Request(
            f"https://api.github.com/repos/google/fonts/git/blobs/{blob}",
            headers={"Accept": "application/vnd.github.raw+json"},
        )
        with urllib.request.urlopen(request, timeout=45) as response:
            data = response.read()
        if data.startswith(b"{"):
            data = base64.b64decode(json.loads(data)["content"])
    if hashlib.sha256(data).hexdigest() != sha256:
        raise ValueError("The downloaded source does not match the pinned SHA-256.")
    return data


def build(source_path: Path | None, license_path: Path | None) -> None:
    output_dir = Path(__file__).resolve().parent
    project_root = output_dir.parents[1]
    source_files = collect_source_files(project_root)
    source_required = required_codepoints(source_files)
    player_name_required = {
        codepoint
        for start, end in PLAYER_NAME_RANGES
        for codepoint in range(start, end + 1)
    }
    required = source_required | player_name_required
    supplemental = (
        set(range(0x20, 0x7F))
        | set(range(0x3000, 0x3040))
        | set(range(0xFF01, 0xFF61))
        | {ord(c) for c in "\u00a0“”‘’…—–‑·•‧∙→←↑↓×÷−±∞°℃‰‹›«»©®™\ufffd"}
    )
    source = read_verified_blob(source_path, FONT_BLOB, SOURCE_SHA256)
    license_data = read_verified_blob(license_path, LICENSE_BLOB, LICENSE_SHA256)
    font = TTFont(io.BytesIO(source), recalcTimestamp=False)
    original_version = font["name"].getDebugName(5)
    supported = set(font.getBestCmap())
    missing = required - supported
    if missing:
        raise ValueError(
            "Source font has no glyphs for required codepoints: "
            + ", ".join(f"U+{cp:04X}" for cp in sorted(missing))
        )
    retained = (required | supplemental) & supported
    options = subset.Options()
    options.hinting = False
    options.layout_features = ["kern", "liga"]
    options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14, 16, 17]
    options.recalc_timestamp = False
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(unicodes=retained)
    subsetter.subset(font)
    font = instantiateVariableFont(font, {"wght": 400}, inplace=True)
    font.recalcTimestamp = False
    renamed = {
        1: "JianghuSans",
        2: "Regular",
        3: "JianghuSans-Regular;NotoSansSC;offline-subset",
        4: "JianghuSans Regular",
        6: "JianghuSans-Regular",
        16: "JianghuSans",
        17: "Regular",
    }
    names = font["name"]
    for name_id, value in renamed.items():
        names.names = [entry for entry in names.names if entry.nameID != name_id]
        names.setName(value, name_id, 3, 1, 0x409)
    target = output_dir / "jianghu-sans.ttf"
    font.save(target)
    (output_dir / "OFL.txt").write_bytes(license_data)
    rebuilt = TTFont(target, recalcTimestamp=False)
    if not required.issubset(rebuilt.getBestCmap()):
        raise ValueError("The generated font does not cover the source text.")
    data = target.read_bytes()
    metadata = {
        "family": "JianghuSans",
        "weight": 400,
        "sourceFamily": "Noto Sans SC",
        "sourceVersion": original_version,
        "sourceUrl": SOURCE_URL,
        "sourceCommit": SOURCE_COMMIT,
        "sourceGitBlob": FONT_BLOB,
        "sourceSha256": SOURCE_SHA256,
        "licenseUrl": (
            f"https://raw.githubusercontent.com/google/fonts/{SOURCE_COMMIT}/"
            "ofl/notosanssc/OFL.txt"
        ),
        "licenseSha256": LICENSE_SHA256,
        "fontToolsVersion": fontTools.__version__,
        "sourceFiles": [str(path.relative_to(project_root)) for path in source_files],
        "sourceRequiredCodepointCount": len(source_required),
        "playerNameRanges": codepoint_ranges(player_name_required),
        "requiredCodepointCount": len(required),
        "retainedCodepointCount": len(retained),
        "codepointRanges": codepoint_ranges(retained),
        "glyphCount": len(rebuilt.getGlyphOrder()),
        "fileBytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
    }
    (output_dir / "provenance.json").write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"Built {target.name}: {len(data)} bytes; "
        f"{len(required)} required / {len(retained)} retained codepoints; "
        f"source {original_version}; fontTools {fontTools.__version__}"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="An already downloaded, pinned original TTF.")
    parser.add_argument("--license", type=Path, help="An already downloaded, pinned original OFL.txt.")
    arguments = parser.parse_args()
    build(arguments.source, arguments.license)
