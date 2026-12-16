#!/usr/bin/env python3
"""Rebuild the compact UI font subset from the game's current text."""

from __future__ import annotations

import shutil
import string
import subprocess
import tempfile
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "fonts" / "NotoSansSC-UI.ttf"
SOURCE_URL = (
    "https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/"
    "NotoSansSC%5Bwght%5D.ttf"
)


def main() -> None:
    glyphs = set(string.printable)
    for script in ROOT.rglob("*.gd"):
        if ".godot" in script.parts:
            continue
        glyphs.update(character for character in script.read_text(encoding="utf-8") if ord(character) > 127)

    with tempfile.TemporaryDirectory(prefix="gloamwatch-font-") as temp_dir:
        temp = Path(temp_dir)
        source_font = temp / "NotoSansSC-variable.ttf"
        glyph_list = temp / "ui-glyphs.txt"
        urllib.request.urlretrieve(SOURCE_URL, source_font)
        glyph_list.write_text("".join(sorted(glyphs)), encoding="utf-8")
        subset_command = ["pyftsubset"]
        if shutil.which("pyftsubset") is None:
            uvx = shutil.which("uvx")
            if uvx is None:
                raise RuntimeError("Install FontTools (pyftsubset) or uv (uvx) to build the font subset.")
            subset_command = [uvx, "--from", "fonttools", "pyftsubset"]
        subprocess.run(
            subset_command
            + [
                str(source_font),
                f"--output-file={OUTPUT}",
                f"--text-file={glyph_list}",
                "--layout-features=*",
                "--name-IDs=*",
                "--name-languages=*",
                "--notdef-glyph",
                "--notdef-outline",
                "--recommended-glyphs",
                "--glyph-names",
            ],
            check=True,
        )
    print(f"Built {OUTPUT.relative_to(ROOT)} with {len(glyphs)} UI glyphs.")


if __name__ == "__main__":
    main()
