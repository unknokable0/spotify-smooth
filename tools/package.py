#!/usr/bin/env python3
"""Упаковка релиза Spotify Smooth.

Заполняет version.json (SHA-256 каждого файла релиза) и создаёт
ZIP-архив с файлами в корне архива (структура, которую ожидает
update.ps1 при распаковке). Запуск: python3 tools/package.py
"""

import hashlib
import json
import os
import sys
import zipfile

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

RELEASE_FILES = [
    "README.md",
    "LICENSE",
    "NOTICE.txt",
    "CHANGELOG.md",
    "compat.json",
    "version.json",
    "theme/color.ini",
    "theme/user.css",
    "Extensions/spotifySmooth.js",
    "installer/SpotifySmooth.iss",
    "installer/build.cmd",
    "installer/scripts/common.psm1",
    "installer/scripts/install.ps1",
    "installer/scripts/uninstall.ps1",
    "installer/scripts/update.ps1",
    "installer/scripts/repair.ps1",
    "installer/scripts/register-autorepair-task.ps1",
    "tools/measure-performance.ps1",
    "tools/package.py",
    "prototype/index.html",
    "docs/01_исследование_и_аудит.md",
    "docs/02_архитектура.md",
    "docs/03_инструкция_пользователя.md",
    "docs/04_инструкция_по_сборке.md",
    "docs/05_отчёт_о_тестировании.md",
    "docs/06_известные_ограничения.md",
    "docs/07_план_этапов.md",
]


def sha256(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    version_path = os.path.join(REPO_ROOT, "version.json")
    with open(version_path, encoding="utf-8") as f:
        meta = json.load(f)

    missing = [rel for rel in RELEASE_FILES
               if not os.path.exists(os.path.join(REPO_ROOT, rel))]
    if missing:
        print("ОТСУТСТВУЮТ ФАЙЛЫ (упаковка прервана):")
        for rel in missing:
            print("  -", rel)
        return 1

    files_map = {}
    for rel in RELEASE_FILES:
        files_map[rel.replace("\\", "/")] = sha256(os.path.join(REPO_ROOT, rel))
    meta["files"] = files_map

    archive_name = "Spotify-Smooth-{}.zip".format(meta["version"])
    meta["archiveName"] = archive_name
    meta["archiveSha256"] = None  # заполняется после создания архива ниже

    with open(version_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
        f.write("\n")

    dist_dir = os.path.join(REPO_ROOT, "dist")
    os.makedirs(dist_dir, exist_ok=True)
    archive_path = os.path.join(dist_dir, archive_name)

    with zipfile.ZipFile(archive_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for rel in RELEASE_FILES:
            z.write(os.path.join(REPO_ROOT, rel), rel)

    meta["archiveSha256"] = sha256(archive_path)
    with open(version_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print("Архив:", archive_path)
    print("SHA-256 архива:", meta["archiveSha256"])
    print("Файлов в релизе:", len(RELEASE_FILES))
    print("version.json обновлён (файлы и контрольная сумма архива).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
