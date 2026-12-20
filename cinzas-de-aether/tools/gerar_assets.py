#!/usr/bin/env python3
"""Gera as texturas e sons dos mods proprios do Cinzas de Aether.

Os binarios (PNG/OGG) nao ficam no repositorio: este script recria todos
de forma procedural e deterministica, com os mesmos nomes que os mods
esperam. Uso: gerar_assets.py <pasta-do-jogo-blocos_procedurais>
"""
import math
import random
import struct
import subprocess
import sys
import wave
from pathlib import Path

from PIL import Image, ImageDraw

# nome -> (tamanho, cores base, estilo)
TEXTURAS = {
    "aether_ash": (32, [(92, 90, 94), (70, 68, 74), (116, 112, 116), (54, 52, 58)], "noise"),
    "aether_burnt_log": (32, [(38, 30, 26), (52, 40, 32), (26, 20, 18), (66, 50, 38)], "bark"),
    "aether_burnt_wood": (32, [(74, 56, 40), (92, 70, 48), (58, 44, 32), (44, 34, 26)], "planks"),
    "aether_cobble": (32, [(96, 96, 102), (74, 74, 82), (120, 118, 124), (58, 58, 66)], "cobble"),
    "aether_crystal_block": (32, [(64, 200, 220), (40, 160, 200), (140, 240, 250), (30, 120, 170)], "crystal"),
    "aether_crystal_ore": (32, [(88, 88, 96), (68, 68, 78), (110, 108, 116), (52, 52, 60)], "ore"),
    "aether_crystal_shard": (32, [(120, 230, 250), (70, 190, 225), (190, 250, 255)], "shard"),
    "aether_dirt": (32, [(96, 70, 48), (78, 56, 38), (114, 86, 58), (62, 44, 30)], "noise"),
    "aether_grass_side": (32, [(96, 70, 48), (78, 56, 38), (114, 86, 58)], "grass_side"),
    "aether_grass_top": (32, [(86, 110, 62), (70, 94, 50), (104, 128, 74), (58, 80, 44)], "noise"),
    "aether_leaves": (32, [(52, 78, 44), (40, 64, 36), (68, 96, 54), (30, 50, 28)], "leaves"),
    "aether_mana": (32, [(80, 160, 255), (50, 120, 230), (160, 210, 255)], "orb"),
    "aether_particle": (32, [(200, 240, 255), (140, 210, 250), (255, 255, 255)], "particle"),
    "aether_rune": (32, [(170, 120, 255), (130, 80, 230), (220, 190, 255)], "rune"),
    "aether_rune_stone": (32, [(84, 82, 92), (64, 62, 72), (104, 100, 112)], "rune_stone"),
    "aether_sand": (32, [(196, 178, 138), (178, 158, 118), (214, 196, 156), (160, 142, 104)], "noise"),
    "aether_staff_heal": (32, [(90, 220, 130), (60, 180, 100), (170, 255, 200)], "staff"),
    "aether_staff_light": (32, [(255, 220, 110), (240, 190, 70), (255, 245, 190)], "staff"),
    "aether_staff_meteor": (32, [(255, 130, 70), (230, 90, 45), (255, 190, 130)], "staff"),
    "aether_staff_wind": (32, [(170, 230, 240), (120, 200, 220), (230, 250, 255)], "staff"),
    "aether_stone": (32, [(92, 92, 100), (76, 76, 86), (110, 108, 118), (62, 62, 72)], "noise"),
    "aether_wraith": (64, [(150, 170, 200), (110, 130, 170), (200, 220, 240)], "wraith"),
}
TEXTURAS_INDIE = {
    "indie_hunger": (16, [(196, 120, 70), (170, 96, 54), (230, 200, 170)], "hunger"),
    "indie_xp": (16, [(140, 230, 120), (100, 200, 90), (210, 255, 190)], "xp"),
}
SONS = {  # nome -> (duracao s, frequencia base, tipo)
    "aether_cast": (0.55, 880, "sweep_up"),
    "aether_heal": (0.8, 660, "chime"),
    "aether_meteor": (1.1, 160, "boom"),
    "aether_wind": (0.7, 420, "noise_sweep"),
    "aether_wraith": (0.9, 220, "wail"),
}


def ruido(img, cores, rng, escala=2):
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            px[x, y] = cores[rng.randrange(len(cores))] + (255,)


def gerar_textura(nome, tamanho, cores, estilo):
    rng = random.Random(nome)
    img = Image.new("RGBA", (tamanho, tamanho), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s = tamanho
    if estilo in ("noise", "leaves"):
        ruido(img, cores, rng)
        if estilo == "leaves":
            px = img.load()
            for _ in range(s * s // 7):
                px[rng.randrange(s), rng.randrange(s)] = (0, 0, 0, 0)
    elif estilo == "bark":
        ruido(img, cores, rng)
        for x in range(0, s, 6):
            d.line([(x, 0), (x, s)], fill=cores[2] + (255,), width=2)
    elif estilo == "planks":
        ruido(img, cores, rng)
        for y in range(0, s, 8):
            d.line([(0, y), (s, y)], fill=cores[3] + (255,), width=1)
    elif estilo == "cobble":
        d.rectangle([0, 0, s, s], fill=cores[3] + (255,))
        for _ in range(14):
            x, y = rng.randrange(-4, s - 6), rng.randrange(-4, s - 6)
            w, h = rng.randrange(8, 15), rng.randrange(7, 12)
            d.rounded_rectangle([x, y, x + w, y + h], 3, fill=cores[rng.randrange(3)] + (255,))
    elif estilo == "grass_side":
        ruido(img, cores, rng)
        for x in range(s):
            profundidade = 6 + rng.randrange(4)
            for y in range(profundidade):
                img.putpixel((x, y), (86, 110, 62, 255) if rng.random() < 0.8 else (70, 94, 50, 255))
    elif estilo == "crystal":
        ruido(img, cores, rng)
        for _ in range(7):
            x, y = rng.randrange(s), rng.randrange(s)
            d.polygon([(x, y - 6), (x + 4, y), (x, y + 6), (x - 4, y)], fill=cores[2] + (255,))
    elif estilo == "ore":
        ruido(img, cores, rng)
        for _ in range(6):
            x, y = rng.randrange(3, s - 3), rng.randrange(3, s - 3)
            d.polygon([(x, y - 4), (x + 3, y), (x, y + 4), (x - 3, y)], fill=(110, 225, 250, 255))
            d.point((x, y), fill=(220, 250, 255, 255))
    elif estilo == "shard":
        d.polygon([(16, 2), (23, 14), (19, 30), (13, 30), (9, 14)], fill=cores[0] + (255,))
        d.polygon([(16, 2), (23, 14), (16, 30)], fill=cores[1] + (255,))
        d.line([(16, 4), (15, 28)], fill=cores[2] + (255,), width=2)
    elif estilo == "orb":
        d.ellipse([5, 5, s - 6, s - 6], fill=cores[0] + (255,))
        d.ellipse([9, 8, 17, 16], fill=cores[2] + (255,))
        d.ellipse([5, 5, s - 6, s - 6], outline=cores[1] + (255,), width=2)
    elif estilo == "particle":
        for r, cor in ((13, cores[1]), (9, cores[0]), (5, cores[2])):
            d.ellipse([16 - r, 16 - r, 16 + r, 16 + r], fill=cor + (200,))
    elif estilo in ("rune", "rune_stone"):
        if estilo == "rune_stone":
            ruido(img, cores, rng)
            cor = (190, 140, 255, 255)
        else:
            cor = cores[0] + (255,)
        d.line([(16, 5), (16, 27)], fill=cor, width=3)
        d.line([(16, 9), (24, 15)], fill=cor, width=3)
        d.line([(16, 15), (8, 21)], fill=cor, width=3)
        d.ellipse([12, 2, 20, 10], outline=cor, width=2)
    elif estilo == "staff":
        d.line([(7, 27), (22, 10)], fill=(110, 78, 48, 255), width=4)
        d.line([(7, 27), (22, 10)], fill=(140, 104, 64, 255), width=2)
        d.polygon([(24, 2), (29, 9), (24, 16), (19, 9)], fill=cores[0] + (255,))
        d.polygon([(24, 2), (29, 9), (24, 16)], fill=cores[1] + (255,))
        d.point((23, 7), fill=cores[2] + (255,))
    elif estilo == "wraith":
        d.ellipse([14, 4, 50, 40], fill=cores[0] + (235,))
        d.polygon([(14, 30), (50, 30), (54, 60), (44, 52), (36, 62), (28, 52), (20, 62), (10, 60)],
                  fill=cores[1] + (220,))
        d.ellipse([22, 18, 29, 27], fill=(20, 26, 40, 255))
        d.ellipse([36, 18, 43, 27], fill=(20, 26, 40, 255))
        d.ellipse([29, 32, 36, 40], fill=(20, 26, 40, 255))
        d.ellipse([18, 8, 34, 20], fill=cores[2] + (160,))
    elif estilo == "hunger":
        d.ellipse([2, 2, 12, 12], fill=cores[0] + (255,))
        d.ellipse([4, 3, 9, 8], fill=cores[2] + (255,))
        d.line([(10, 10), (14, 14)], fill=cores[2] + (255,), width=3)
        d.ellipse([12, 12, 15, 15], fill=cores[2] + (255,))
    elif estilo == "xp":
        d.polygon([(8, 1), (10, 6), (15, 6), (11, 9), (13, 15), (8, 11), (3, 15), (5, 9), (1, 6), (6, 6)],
                  fill=cores[0] + (255,))
    return img


def gerar_menu(pasta_menu):
    pasta_menu.mkdir(parents=True, exist_ok=True)
    rng = random.Random("cinzas-menu")
    icon = Image.new("RGBA", (256, 256), (24, 22, 34, 255))
    d = ImageDraw.Draw(icon)
    for _ in range(900):
        x, y = rng.randrange(256), rng.randrange(256)
        cinza = rng.randrange(40, 110)
        d.point((x, y), fill=(cinza, cinza, cinza + 8, 255))
    d.polygon([(128, 30), (180, 128), (150, 226), (106, 226), (76, 128)], fill=(70, 190, 225, 255))
    d.polygon([(128, 30), (180, 128), (128, 226)], fill=(40, 140, 190, 255))
    d.line([(128, 44), (122, 210)], fill=(210, 250, 255, 255), width=6)
    icon.save(pasta_menu / "icon.png")

    header = Image.new("RGB", (760, 190), (24, 22, 34))
    d = ImageDraw.Draw(header)
    for y in range(190):
        t = y / 190
        d.line([(0, y), (760, y)], fill=(int(24 + 30 * t), int(22 + 16 * t), int(34 + 26 * t)))
    for _ in range(1400):
        x, y = rng.randrange(760), rng.randrange(190)
        cinza = rng.randrange(50, 140)
        d.point((x, y), fill=(cinza, cinza, cinza + 10))
    d.polygon([(96, 22), (138, 95), (116, 168), (76, 168), (54, 95)], fill=(70, 190, 225))
    d.polygon([(96, 22), (138, 95), (96, 168)], fill=(40, 140, 190))
    try:
        from PIL import ImageFont
        fonte = ImageFont.truetype("DejaVuSans-Bold.ttf", 54)
        fonte_menor = ImageFont.truetype("DejaVuSans.ttf", 24)
    except Exception:
        fonte = fonte_menor = None
    d.text((170, 52), "CINZAS DE AETHER", fill=(235, 240, 250), font=fonte)
    d.text((172, 122), "RPG magico apocaliptico", fill=(170, 200, 225), font=fonte_menor)
    header.save(pasta_menu / "header.png")


def amostras_som(duracao, freq, tipo, taxa=22050):
    rng = random.Random(tipo + str(freq))
    total = int(duracao * taxa)
    saida = []
    fase = 0.0
    for i in range(total):
        t = i / taxa
        envelope = min(1.0, i / (0.02 * taxa)) * max(0.0, 1.0 - t / duracao) ** 1.5
        if tipo == "sweep_up":
            f = freq * (1 + 1.6 * t / duracao)
            fase += 2 * math.pi * f / taxa
            valor = math.sin(fase) * 0.7 + math.sin(fase * 2) * 0.25
        elif tipo == "chime":
            valor = (math.sin(2 * math.pi * freq * t) * 0.6
                     + math.sin(2 * math.pi * freq * 1.5 * t) * 0.3
                     + math.sin(2 * math.pi * freq * 2 * t) * 0.2)
        elif tipo == "boom":
            f = freq * (1 - 0.6 * t / duracao)
            fase += 2 * math.pi * f / taxa
            valor = math.sin(fase) * 0.9 + (rng.random() * 2 - 1) * 0.35 * (1 - t / duracao)
        elif tipo == "noise_sweep":
            valor = (rng.random() * 2 - 1) * 0.5 * math.sin(math.pi * t / duracao)
        else:  # wail
            f = freq * (1 + 0.45 * math.sin(2 * math.pi * 2.2 * t))
            fase += 2 * math.pi * f / taxa
            valor = math.sin(fase) * 0.65 + math.sin(fase * 3) * 0.15
        saida.append(max(-1.0, min(1.0, valor * envelope)))
    return saida, taxa


def gerar_sons(pasta_sounds):
    pasta_sounds.mkdir(parents=True, exist_ok=True)
    for nome, (duracao, freq, tipo) in SONS.items():
        amostras, taxa = amostras_som(duracao, freq, tipo)
        wav = pasta_sounds / (nome + ".wav")
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(taxa)
            w.writeframes(b"".join(struct.pack("<h", int(a * 30000)) for a in amostras))
        ogg = pasta_sounds / (nome + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
        wav.unlink()


def main():
    if len(sys.argv) != 2:
        print("uso: gerar_assets.py <pasta games/blocos_procedurais>", file=sys.stderr)
        return 1
    jogo = Path(sys.argv[1])
    destino = jogo / "mods/apocalipse_magico/textures"
    destino.mkdir(parents=True, exist_ok=True)
    for nome, (tamanho, cores, estilo) in TEXTURAS.items():
        gerar_textura(nome, tamanho, cores, estilo).save(destino / (nome + ".png"))
    destino = jogo / "mods/indie_core/textures"
    destino.mkdir(parents=True, exist_ok=True)
    for nome, (tamanho, cores, estilo) in TEXTURAS_INDIE.items():
        gerar_textura(nome, tamanho, cores, estilo).save(destino / (nome + ".png"))
    gerar_sons(jogo / "mods/apocalipse_magico/sounds")
    gerar_menu(jogo / "menu")
    print("assets gerados:", len(TEXTURAS) + len(TEXTURAS_INDIE), "texturas,",
          len(SONS), "sons, menu icon/header")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
