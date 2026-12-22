#!/usr/bin/env python3
"""make_splash_esl.py - writes dist/Data/WaterPhysics.esl

A light plugin (ESL) holding one Movable Static (MSTT) per splash effect. Each points at
one of the game's own water splash NIFs; the DLL places these at impact points and
restarts their animation (see src/plugin/Splashes.cpp). No vanilla records are touched
and the plugin has no masters.

Form IDs are fixed (the DLL looks them up by these numbers):
  0x800  WP_SplashSmall      Effects\\WaterSplashSmall.nif   bullets, wading
  0x801  WP_SplashMedium     Effects\\waterSplash.nif        bodies entering the water
  0x802  WP_SplashExplosion  Effects\\ExplosionSplash.nif    explosions at the surface

Run:  python tools/make_splash_esl.py
"""
import os
import struct
import sys

FORM_VERSION = 131  # Fallout 4 next-gen Creation Kit
SPLASHES = [
    (0x800, "WP_SplashSmall", "Effects\\WaterSplashSmall.nif", (-60, -60, -10, 60, 60, 120)),
    (0x801, "WP_SplashMedium", "Effects\\waterSplash.nif", (-150, -150, -10, 150, 150, 300)),
    (0x802, "WP_SplashExplosion", "Effects\\ExplosionSplash.nif", (-500, -500, -20, 500, 500, 1200)),
]


def sub(tag, data):
    assert len(tag) == 4 and len(data) < 0x10000
    return tag.encode() + struct.pack("<H", len(data)) + data


def zstr(s):
    return s.encode("latin1") + b"\0"


def record(tag, flags, form_id, data):
    return tag.encode() + struct.pack("<IIIIHH", len(data), flags, form_id, 0, FORM_VERSION, 0) + data


def group(label, records):
    body = b"".join(records)
    return b"GRUP" + struct.pack("<I", 24 + len(body)) + label.encode() + struct.pack("<iHHI", 0, 0, 0, 0) + body


def build():
    mstt = []
    for fid, edid, model, bounds in SPLASHES:
        data = sub("EDID", zstr(edid))
        data += sub("OBND", struct.pack("<6h", *bounds))
        data += sub("MODL", zstr(model))
        data += sub("DATA", b"\0")  # flags: none
        mstt.append(record("MSTT", 0, fid, data))
    grp = group("MSTT", mstt)
    hedr = struct.pack("<fiI", 1.0, len(mstt) + 1, max(f for f, *_ in SPLASHES) + 1)
    tes4 = record("TES4", 0x201, 0,  # 0x1 master, 0x200 light
                  sub("HEDR", hedr) + sub("CNAM", zstr("WaterPhysics")) +
                  sub("SNAM", zstr("Water splash effects for the WaterPhysics F4SE plugin")) +
                  sub("INTV", struct.pack("<I", 1)))
    return tes4 + grp


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "dist", "Data", "WaterPhysics.esl")
    if len(sys.argv) > 1:
        out = sys.argv[1]
    os.makedirs(os.path.dirname(out), exist_ok=True)
    data = build()
    open(out, "wb").write(data)
    print(f"wrote {out} ({len(data)} bytes, {len(SPLASHES)} splash forms)")


if __name__ == "__main__":
    main()
