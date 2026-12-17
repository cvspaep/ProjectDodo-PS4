#!/usr/bin/env python3
"""Writes sce_sys/icon0.png (512x512): a plain green tile with a white ring. Drawn here from shapes, so no art is committed."""
import sys
from PIL import Image, ImageDraw

out = sys.argv[1]
im = Image.new("RGB", (512, 512), (108, 190, 140))
d = ImageDraw.Draw(im)
d.ellipse((96, 96, 416, 416), outline=(255, 255, 255), width=28)
d.ellipse((208, 208, 304, 304), fill=(255, 255, 255))
im.save(out)
