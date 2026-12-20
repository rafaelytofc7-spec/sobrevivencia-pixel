#!/usr/bin/env python3
"""Monta Cinzas-de-Aether.exe: lancador Windows + jogo Luanti embutido."""
import hashlib
import os
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GAME = ROOT.parent / "blocos-procedurais-luanti"
OUT_EXE = ROOT.parent / "Cinzas-de-Aether.exe"
PAYLOAD = ROOT / "payload.zip"
ICON_SRC = GAME / "games/blocos_procedurais/menu/icon.png"
ICON_ICO = ROOT / "src/cinzas.ico"
HEADER_SRC = GAME / "games/blocos_procedurais/menu/header.png"
HEADER_BMP = ROOT / "src/header.bmp"
APP_VERSION = "1.1.0"
RC = ROOT / "src/launcher.rc"
LLVM_BIN = Path.home() / "workspace/tools/llvm-mingw-20261020-ucrt-ubuntu-22.04-x86_64/bin"
CXX = LLVM_BIN / "x86_64-w64-mingw32-clang++"
WINDRES = LLVM_BIN / "x86_64-w64-mingw32-windres"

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
    files = sorted(p for p in GAME.rglob("*") if p.is_file())
    with zipfile.ZipFile(PAYLOAD, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in files:
            z.write(p, p.relative_to(GAME).as_posix())
        z.writestr("LEIA-ME-EXE.txt", LEIA_ME)
    digest = hashlib.sha256(PAYLOAD.read_bytes()).hexdigest()
    print(f"payload: {PAYLOAD} ({PAYLOAD.stat().st_size} bytes) sha256={digest}")
    return digest


def make_icon() -> None:
    from PIL import Image
    im = Image.open(ICON_SRC).convert("RGBA")
    im.save(ICON_ICO, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print(f"icone: {ICON_ICO} ({ICON_ICO.stat().st_size} bytes)")


def make_header() -> None:
    from PIL import Image
    im = Image.open(HEADER_SRC).convert("RGB").resize((760, 190))
    im.save(HEADER_BMP)
    print(f"arte do menu: {HEADER_BMP} ({HEADER_BMP.stat().st_size} bytes)")


def make_rc(version: str) -> None:
    RC.write_text(f'''#include <windows.h>
1 ICON "cinzas.ico"
101 RCDATA "../payload.zip"
102 BITMAP "header.bmp"
1 VERSIONINFO
FILEVERSION 1,1,0,0
PRODUCTVERSION 1,1,0,0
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
            VALUE "FileVersion", "1.1.0"
            VALUE "InternalName", "CinzasDeAether"
            VALUE "OriginalFilename", "Cinzas-de-Aether.exe"
            VALUE "ProductName", "Cinzas de Aether"
            VALUE "ProductVersion", "1.1.0 ({version})"
        END
    END
    BLOCK "VarFileInfo"
    BEGIN
        VALUE "Translation", 0x416, 1200
    END
END
''', encoding="utf-8")


def main() -> int:
    if not GAME.is_dir():
        print(f"pasta do jogo nao encontrada: {GAME}", file=sys.stderr)
        return 1
    if not CXX.exists():
        print(f"compilador nao encontrado: {CXX}", file=sys.stderr)
        return 1
    digest = make_payload()
    version = APP_VERSION + "-" + digest[:16]
    make_icon()
    make_header()
    make_rc(version)
    obj = ROOT / "src/launcher-res.o"
    subprocess.run([str(WINDRES), str(RC), "-O", "coff", "-o", str(obj)],
                   check=True, cwd=ROOT / "src")
    subprocess.run([
        str(CXX), "-std=c++20", "-O2", "-Wall", "-Wextra",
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
