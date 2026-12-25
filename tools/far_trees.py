#!/usr/bin/env python3
"""Puts the photographs of the near trees (tests/pic_night.gd, part fartrees) together to the cards of the far ones. Usage: far_trees.py <folder> <pbr folder>"""
import sys; from PIL import Image; sys.path.insert(0, __file__.rsplit('/', 1)[0]); from make_leaves import bleed
for n, o in (('neem', 'tree_a'), ('rain', 'tree_b'), ('oak', 'tree_c')):
    W = Image.new('RGBA', (1024, 512), (0, 0, 0, 0))
    for i in range(2): W.paste(Image.open(f'{sys.argv[1]}/far_{n}_{i}.png').convert('RGBA').resize((512, 512), Image.LANCZOS), (512 * i, 0))
    bleed(W).save(f'{sys.argv[2]}/{o}.png', optimize=True); print(o, W.getbbox())
