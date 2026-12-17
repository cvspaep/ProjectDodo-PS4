#!/usr/bin/env python3
"""Writes the package's sce_sys/icon0.png (512x512) from the emblem (tools/make_emblem.py): nothing is committed."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import make_emblem  # noqa: E402

out = sys.argv[1]
os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
make_emblem.draw(512).convert("RGB").save(out)
