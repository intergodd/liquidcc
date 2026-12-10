#!/usr/bin/env python3
"""Generate a static rootless Sileo/APT repository directory from .deb files."""

from __future__ import annotations

import bz2
import gzip
import hashlib
import html
import lzma
import shutil
import subprocess
import sys
from pathlib import Path


REPO_URL = "https://intergodd.github.io/liquidcc/"
ORIGIN = "LiquidCC Repo"
LABEL = "LiquidCC"
SUITE = "stable"
VERSION = "1.0"
CODENAME = "liquidcc"
ARCHITECTURES = "iphoneos-arm64"
COMPONENTS = "main"
DESCRIPTION = "Experimental LiquidCC / LiquidAss rootless builds for iOS 18.0"


def file_hashes(data: bytes) -> dict[str, str]:
    return {
        "md5": hashlib.md5(data).hexdigest(),
        "sha1": hashlib.sha1(data).hexdigest(),
        "sha256": hashlib.sha256(data).hexdigest(),
        "sha512": hashlib.sha512(data).hexdigest(),
    }


def read_control(deb_path: Path) -> str:
    result = subprocess.run(
        ["dpkg-deb", "-f", str(deb_path)],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout.strip()


def parse_fields(control_text: str) -> dict[str, str]:
    fields: dict[str, str] = {}
    for line in control_text.splitlines():
        if ":" in line and not line.startswith(" "):
            k, _, v = line.partition(":")
            fields[k.strip()] = v.strip()
    return fields


def build_repo(deb_dir: Path, out_dir: Path) -> None:
    debs = sorted(deb_dir.glob("*.deb"))
    if not debs:
        raise SystemExit(f"No .deb files found in {deb_dir}")

    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_debs = out_dir / "debs"
    out_debs.mkdir(parents=True, exist_ok=True)

    stanzas: list[str] = []
    pkg_rows: list[str] = []

    for deb in debs:
        dest = out_debs / deb.name
        shutil.copy2(deb, dest)
        raw = dest.read_bytes()
        hashes = file_hashes(raw)
        control = read_control(dest)
        fields = parse_fields(control)

        stanza_lines = [
            control,
            f"Filename: debs/{deb.name}",
            f"Size: {len(raw)}",
            f"MD5sum: {hashes['md5']}",
            f"SHA1: {hashes['sha1']}",
            f"SHA256: {hashes['sha256']}",
            f"SHA512: {hashes['sha512']}",
        ]
        stanzas.append("\n".join(stanza_lines))

        pkg_rows.append(
            "<tr>"
            f"<td><strong>{html.escape(fields.get('Name', deb.name))}</strong><br>"
            f"<code>{html.escape(fields.get('Package', ''))}</code></td>"
            f"<td><code>{html.escape(fields.get('Version', ''))}</code></td>"
            f"<td><code>{html.escape(fields.get('Architecture', ''))}</code></td>"
            f"<td><a href=\"debs/{html.escape(deb.name)}\">Download .deb</a> "
            f"({len(raw) // 1024} KB)</td>"
            "</tr>"
        )

    packages_bytes = ("\n\n".join(stanzas) + "\n\n").encode("utf-8")

    index_files: dict[str, bytes] = {
        "Packages": packages_bytes,
        "Packages.gz": gzip.compress(packages_bytes, compresslevel=9, mtime=0),
        "Packages.bz2": bz2.compress(packages_bytes, compresslevel=9),
        "Packages.xz": lzma.compress(packages_bytes),
    }

    for name, content in index_files.items():
        (out_dir / name).write_bytes(content)

    release_lines = [
        f"Origin: {ORIGIN}",
        f"Label: {LABEL}",
        f"Suite: {SUITE}",
        f"Version: {VERSION}",
        f"Codename: {CODENAME}",
        f"Architectures: {ARCHITECTURES}",
        f"Components: {COMPONENTS}",
        f"Description: {DESCRIPTION}",
    ]

    for label, algo in (("MD5Sum", "md5"), ("SHA1", "sha1"), ("SHA256", "sha256")):
        release_lines.append(f"{label}:")
        for name, content in index_files.items():
            digest = file_hashes(content)[algo]
            release_lines.append(f" {digest} {len(content)} {name}")

    (out_dir / "Release").write_text("\n".join(release_lines) + "\n", encoding="utf-8")
    (out_dir / ".nojekyll").write_text("", encoding="utf-8")

    index_html = f"""<!doctype html>
<html lang="ru">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{html.escape(ORIGIN)}</title>
  <style>
    body {{ font-family: -apple-system, BlinkMacSystemFont, sans-serif; max-width: 720px; margin: 40px auto; padding: 0 16px; background: #0f1115; color: #eef2f7; }}
    a.btn {{ display: inline-block; padding: 12px 20px; border-radius: 12px; background: #2c7be5; color: #fff; text-decoration: none; font-weight: 600; margin: 12px 0; }}
    code {{ background: #1c212b; padding: 2px 6px; border-radius: 6px; font-size: 0.9em; }}
    table {{ width: 100%; border-collapse: collapse; margin-top: 20px; }}
    th, td {{ text-align: left; padding: 10px 8px; border-bottom: 1px solid #262c38; }}
    a {{ color: #6fb1ff; }}
    .note {{ color: #9aa4b2; font-size: 0.92em; }}
  </style>
</head>
<body>
  <h1>{html.escape(ORIGIN)}</h1>
  <p>{html.escape(DESCRIPTION)}</p>
  <p>URL источника для Sileo: <code>{html.escape(REPO_URL)}</code></p>
  <a class="btn" href="sileo://source/{html.escape(REPO_URL)}">Добавить в Sileo</a>
  <table>
    <thead><tr><th>Пакет</th><th>Версия</th><th>Архитектура</th><th>Файл</th></tr></thead>
    <tbody>
      {''.join(pkg_rows)}
    </tbody>
  </table>
  <p class="note">Rootless (<code>iphoneos-arm64</code>). Экспериментальные сборки для iOS 18.0.</p>
</body>
</html>
"""
    (out_dir / "index.html").write_text(index_html, encoding="utf-8")
    print(f"Generated Sileo repo in {out_dir} with {len(debs)} package(s)")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(f"Usage: {sys.argv[0]} <deb_dir> <out_dir>")
    build_repo(Path(sys.argv[1]), Path(sys.argv[2]))
