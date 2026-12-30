#!/usr/bin/env python3
"""Gera os icones PNG do app usando so a biblioteca padrao do Python.
Os PNGs sao binarios e nao sobem pelo conector; a automacao gera na hora."""
import os, struct, zlib

def png(path, size):
    rows = []
    cx = cy = size / 2
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d < size * 0.30:
                r, g, b = 255, 255, 255          # circulo branco
            elif x < size / 2:
                r, g, b = 22, 101, 52           # metade verde (trabalho)
            else:
                r, g, b = 249, 115, 22          # metade laranja (folga)
            row += bytes([r, g, b, 255])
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
    print("icones gerados")
