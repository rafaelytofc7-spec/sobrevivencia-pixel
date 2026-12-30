#!/usr/bin/env python3
"""Gera os icones PNG do DiaSim usando so a biblioteca padrao do Python.
Calendario: cabecalho verde, celula verde (dia sim/trabalho) com check e
celula laranja (dia nao/folga) com sol. Os PNGs sao binarios e nao sobem
pelo conector; a automacao gera na hora da compilacao."""
import os, struct, zlib

def cor(x, y, s):
    # fundo transparente fora da pagina do calendario
    if x < s*0.06 or x > s*0.94 or y < s*0.08 or y > s*0.94:
        return (0, 0, 0, 0)
    # argolas
    for cx in (0.30, 0.70):
        if abs(x/s-cx) < 0.035 and 0.05 < y/s < 0.22:
            return (17, 24, 39, 255)
    # cabecalho verde
    if y < s*0.34:
        return (22, 101, 52, 255)
    # celula verde (trabalho) com check branco
    if 0.14 < x/s < 0.46 and 0.44 < y/s < 0.86:
        # check: dois segmentos
        u, v = x/s, y/s
        seg1 = abs(v - (0.65 + (u-0.21)*(0.09/0.07))) < 0.035 and 0.21 <= u <= 0.28
        seg2 = abs(v - (0.74 - (u-0.28)*(0.20/0.12))) < 0.035 and 0.28 <= u <= 0.40
        return (255, 255, 255, 255) if (seg1 or seg2) else (34, 197, 94, 255)
    # celula laranja (folga) com sol branco
    if 0.54 < x/s < 0.86 and 0.44 < y/s < 0.86:
        d = ((x/s-0.70)**2 + (y/s-0.65)**2) ** 0.5
        return (255, 255, 255, 255) if d < 0.085 else (249, 115, 22, 255)
    return (255, 255, 255, 255)

def png(path, size):
    rows = []
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            row += bytes(cor(x, y, size))
        rows.append(bytes(row))
    raw = b"".join(rows)
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)

if __name__ == "__main__":
    base = os.path.join(os.path.dirname(__file__), "..", "app", "res")
    for folder, size in [("mipmap-mdpi", 48), ("mipmap-hdpi", 72), ("mipmap-xhdpi", 96),
                         ("mipmap-xxhdpi", 144), ("mipmap-xxxhdpi", 192)]:
        png(os.path.join(base, folder, "ic_launcher.png"), size)
    print("icones DiaSim gerados")
