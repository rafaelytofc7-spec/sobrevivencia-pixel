#!/usr/bin/env python3
"""Monta o pacote jogavel do Cinzas de Aether (pasta estilo Luanti portatil).

Baixa o Luanti oficial Windows x64 (versao fixada) e, se o pacote nao
trouxer o Minetest Game, baixa o Minetest Game de um commit fixado.
Depois aplica: jogo renomeado para blocos_procedurais, mods proprios do
repositorio, assets gerados por gerar_assets.py, minetest.conf amigavel,
mundo padrao (so world.mt) e licencas.

Uso: montar_pacote.py --saida <pasta> [--engine-dir <pasta-local>]
"""
import argparse
import hashlib
import shutil
import subprocess
import sys
import tarfile
import urllib.request
import zipfile
from pathlib import Path

LUANTI_VERSION = "5.18.1"
LUANTI_URL = ("https://github.com/luanti-org/luanti/releases/download/"
              f"{LUANTI_VERSION}/luanti-{LUANTI_VERSION}-win64.zip")
# Minetest Game, commit fixado (2026-10-30) para build reproduzivel.
MTG_COMMIT = "9e895af6e9feb98332fa1a778001442f5669bc20"
MTG_URL = f"https://codeload.github.com/luanti-org/minetest_game/tar.gz/{MTG_COMMIT}"

ROOT = Path(__file__).resolve().parent.parent  # cinzas-de-aether/

GAME_CONF = """title = Cinzas de Aether
description = RPG magico apocaliptico em mundo infinito por chunks: explore ruinas, desca em cavernas, mine cristais de Aether, escolha um caminho magico, conjure com cajados e sobreviva aos Espectros da Cinza. Base aberta Luanti + Minetest Game, com identidade e sistemas proprios.
min_minetest_version = 5.8
textdomain = game_description
"""

WORLD_MT = """gameid = blocos_procedurais
backend = sqlite3
player_backend = sqlite3
auth_backend = sqlite3
creative_mode = false
enable_damage = true
server_announce = false
load_mod_indie_core = true
load_mod_apocalipse_magico = true
"""

BAT = """@echo off
start "" "%~dp0bin\\luanti.exe" --world "%~dp0worlds\\Blocos Procedurais" --go
"""


def baixar(url, destino):
    print("baixando", url)
    req = urllib.request.Request(url, headers={"User-Agent": "cinzas-de-aether-ci"})
    with urllib.request.urlopen(req) as resp, open(destino, "wb") as f:
        shutil.copyfileobj(resp, f)
    digest = hashlib.sha256(Path(destino).read_bytes()).hexdigest()
    print(f"  {destino} sha256={digest}")
    return digest


def extrair_engine(saida, engine_dir, trabalho):
    if engine_dir:
        print("usando engine local:", engine_dir)
        shutil.copytree(engine_dir, saida, dirs_exist_ok=True)
        return
    zpath = trabalho / "luanti-win64.zip"
    baixar(LUANTI_URL, zpath)
    with zipfile.ZipFile(zpath) as z:
        z.extractall(trabalho / "engine")
    # O zip oficial tem uma pasta raiz luanti-<versao>-win64/
    raizes = [p for p in (trabalho / "engine").iterdir() if p.is_dir()]
    origem = raizes[0] if len(raizes) == 1 and not (trabalho / "engine/bin").exists() \
        else trabalho / "engine"
    shutil.copytree(origem, saida, dirs_exist_ok=True)


def garantir_minetest_game(saida, trabalho):
    destino = saida / "games/blocos_procedurais"
    if destino.exists():
        return destino
    embutido = saida / "games/minetest_game"
    if embutido.exists():
        print("Minetest Game veio no pacote do Luanti; renomeando")
        embutido.rename(destino)
        return destino
    print("baixando Minetest Game (commit fixado)")
    tpath = trabalho / "minetest_game.tar.gz"
    baixar(MTG_URL, tpath)
    with tarfile.open(tpath) as t:
        t.extractall(trabalho / "mtg")
    origem = next(p for p in (trabalho / "mtg").iterdir() if p.is_dir())
    destino.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(origem, destino)
    return destino


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--saida", required=True, help="pasta do pacote montado")
    parser.add_argument("--engine-dir", help="usar pacote Luanti local (teste)")
    args = parser.parse_args()
    saida = Path(args.saida).resolve()
    trabalho = saida.parent / "_trabalho-ci"
    trabalho.mkdir(parents=True, exist_ok=True)
    if saida.exists():
        shutil.rmtree(saida)
    saida.mkdir(parents=True)

    extrair_engine(saida, args.engine_dir, trabalho)
    if not (saida / "bin/luanti.exe").exists():
        print("erro: bin/luanti.exe nao encontrado no pacote do Luanti", file=sys.stderr)
        return 1
    jogo = garantir_minetest_game(saida, trabalho)

    # Identidade do jogo + mods proprios do repositorio
    (jogo / "game.conf").write_text(GAME_CONF, encoding="utf-8")
    for mod in ("apocalipse_magico", "indie_core"):
        origem = ROOT / "game/mods" / mod
        destino = jogo / "mods" / mod
        if destino.exists():
            shutil.rmtree(destino)
        shutil.copytree(origem, destino)
    subprocess.run([sys.executable, str(ROOT / "tools/gerar_assets.py"), str(jogo)],
                   check=True)

    # Configuracao amigavel, licencas e mundo padrao (so o world.mt;
    # o lancador preserva worlds/ do jogador nas atualizacoes)
    shutil.copy2(ROOT / "minetest.conf", saida / "minetest.conf")
    shutil.copy2(ROOT / "LICENCAS.md", saida / "LICENCAS.md")
    if (ROOT / "README-pacote.md").exists():
        shutil.copy2(ROOT / "README-pacote.md", saida / "README.md")
    mundo = saida / "worlds/Blocos Procedurais"
    if mundo.exists():
        shutil.rmtree(saida / "worlds")
    mundo.mkdir(parents=True)
    (mundo / "world.mt").write_text(WORLD_MT, encoding="utf-8")
    (saida / "Jogar - Cinzas de Aether.bat").write_text(BAT, encoding="utf-8")

    # Limpeza de restos de execucao que nao vao no pacote
    for resto in ("debug.txt", "cache", "mod_data"):
        alvo = saida / resto
        if alvo.is_dir():
            shutil.rmtree(alvo)
        elif alvo.exists():
            alvo.unlink()
    total = sum(p.stat().st_size for p in saida.rglob("*") if p.is_file())
    print(f"pacote montado em {saida} ({total} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
