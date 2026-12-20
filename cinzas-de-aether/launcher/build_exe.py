#!/usr/bin/env python3
"""Monta Cinzas-de-Aether.exe: lancador Windows + jogo Luanti embutido."""
import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
# Padroes para build local; no GitHub Actions tudo vem por argumento/ambiente.
GAME = Path(os.environ.get("CINZAS_GAME_DIR", ROOT.parent / "blocos-procedurais-luanti"))
OUT_EXE = Path(os.environ.get("CINZAS_OUT_EXE", ROOT.parent / "Cinzas-de-Aether.exe"))
PAYLOAD = ROOT / "payload.zip"
ICON_ICO = ROOT / "src/cinzas.ico"
HEADER_BMP = ROOT / "src/header.bmp"
_version_file = ROOT.parent / "VERSION.txt"
APP_VERSION = os.environ.get(
    "CINZAS_VERSION",
    _version_file.read_text(encoding="utf-8").strip() if _version_file.exists() else "1.1.1")
RC = ROOT / "src/launcher.rc"


def _compiler(env_name, *candidates):
    if os.environ.get(env_name):
        return os.environ[env_name]
    llvm = Path.home() / "workspace/tools/llvm-mingw-20261020-ucrt-ubuntu-22.04-x86_64/bin"
    for name in candidates:
        local = llvm / name
        if local.exists():
            return str(local)
        found = shutil.which(name)
        if found:
            return found
    return candidates[0]


CXX = _compiler("CXX", "x86_64-w64-mingw32-clang++", "x86_64-w64-mingw32-g++")
WINDRES = _compiler("WINDRES", "x86_64-w64-mingw32-windres")

LEIA_ME = """CINZAS DE AETHER
================

Este jogo foi instalado automaticamente pelo arquivo Cinzas-de-Aether.exe
na pasta %LOCALAPPDATA%\\CinzasDeAether.

- Para jogar, abra o Cinzas-de-Aether.exe com dois cliques e clique em
  "Jogar / Continuar": entra direto no seu mundo salvo.
- "Novo mundo" cria um mundo novo sem apagar o antigo.
- "Como jogar" mostra os comandos basicos.
- Seu mundo e seu progresso ficam preservados quando o jogo atualiza.
- Comandos no jogo: /missoes, /classe e /magias.

Licencas e creditos: veja LICENCAS.md nesta pasta e LICENSE.txt do jogo.
Base: Luanti (motor) e Minetest Game, com modificacoes proprias.
"""


def make_payload() -> str:
    exclude = {"debug.txt", "cache", "mod_data"}
    files = sorted(p for p in GAME.rglob("*") if p.is_file()
                   and not (set(p.relative_to(GAME).parts) & exclude))
    with zipfile.ZipFile(PAYLOAD, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in files:
            z.write(p, p.relative_to(GAME).as_posix())
        z.writestr("LEIA-ME-EXE.txt", LEIA_ME)
    digest = hashlib.sha256(PAYLOAD.read_bytes()).hexdigest()
    print(f"payload: {PAYLOAD} ({PAYLOAD.stat().st_size} bytes) sha256={digest}")
    return digest


def make_icon() -> None:
    from PIL import Image
    im = Image.open(GAME / "games/blocos_procedurais/menu/icon.png").convert("RGBA")
    im.save(ICON_ICO, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print(f"icone: {ICON_ICO} ({ICON_ICO.stat().st_size} bytes)")


def make_header() -> None:
    from PIL import Image
    im = Image.open(GAME / "games/blocos_procedurais/menu/header.png").convert("RGB").resize((760, 190))
    im.save(HEADER_BMP)
    print(f"arte do menu: {HEADER_BMP} ({HEADER_BMP.stat().st_size} bytes)")


def make_rc(version: str) -> None:
    parts = (APP_VERSION.split('.') + ['0', '0', '0'])[:3]
    filever = ','.join(parts + ['0'])
    RC.write_text(f'''#include <windows.h>
1 ICON "cinzas.ico"
101 RCDATA "../payload.zip"
102 BITMAP "header.bmp"
1 VERSIONINFO
FILEVERSION {filever}
PRODUCTVERSION {filever}
FILEFLAGSMASK 0x3fL
FILEFLAGS 0x0L
FILEOS 0x40004L
FILETYPE 0x1L
FILESUBTYPE 0x0L
BEGIN
    BLOCK "StringFileInfo"
    BEGIN
        BLOCK "041604b0"
        BEGIN
            VALUE "CompanyName", "Cinzas de Aether"
            VALUE "FileDescription", "Cinzas de Aether - RPG magico apocaliptico"
            VALUE "FileVersion", "{APP_VERSION}"
            VALUE "InternalName", "CinzasDeAether"
            VALUE "OriginalFilename", "Cinzas-de-Aether.exe"
            VALUE "ProductName", "Cinzas de Aether"
            VALUE "ProductVersion", "{APP_VERSION} ({version})"
        END
    END
    BLOCK "VarFileInfo"
    BEGIN
        VALUE "Translation", 0x416, 1200
    END
END
''', encoding="utf-8")


def main() -> int:
    global GAME, OUT_EXE, APP_VERSION
    parser = argparse.ArgumentParser(description="Monta Cinzas-de-Aether.exe")
    parser.add_argument("--game", help="pasta do pacote Luanti montado")
    parser.add_argument("--out", help="caminho do .exe de saida")
    parser.add_argument("--version", help="versao (ex.: 1.1.1)")
    args = parser.parse_args()
    if args.game:
        GAME = Path(args.game)
    if args.out:
        OUT_EXE = Path(args.out)
    if args.version:
        APP_VERSION = args.version
    OUT_EXE.parent.mkdir(parents=True, exist_ok=True)
    if not GAME.is_dir():
        print(f"pasta do jogo nao encontrada: {GAME}", file=sys.stderr)
        return 1
    if not (Path(CXX).exists() or shutil.which(CXX)):
        print(f"compilador nao encontrado: {CXX}", file=sys.stderr)
        return 1
    digest = make_payload()
    version = APP_VERSION + "-" + digest[:16]
    make_icon()
    make_header()
    make_rc(version)
    obj = ROOT / "src/launcher-res.o"
    subprocess.run([WINDRES, str(RC), "-O", "coff", "-o", str(obj)],
                   check=True, cwd=ROOT / "src")
    subprocess.run([
        CXX, "-std=c++20", "-O2", "-Wall", "-Wextra",
        f'-DCINZAS_VERSION="{version}"',
        "-o", str(OUT_EXE),
        str(ROOT / "src/launcher.cpp"), str(obj),
        "-lshell32", "-lole32", "-luuid", "-lgdi32", "-luser32",
        "-mwindows", "-municode", "-static", "-s",
    ], check=True)
    data = OUT_EXE.read_bytes()
    print(f"exe: {OUT_EXE} ({len(data)} bytes) sha256={hashlib.sha256(data).hexdigest()}")
    print(f"versao embutida: {version}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
