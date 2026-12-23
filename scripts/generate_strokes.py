#!/usr/bin/env python3
"""Generate an offline kana stroke dataset from KanjiVG (CC BY-SA 3.0).

Requires svgpathtools. The source revision is pinned for repeatable output.
"""
import concurrent.futures
import json
import re
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from svgpathtools import parse_path

ROOT = Path(__file__).resolve().parents[1]
REVISION = "9b39713b8901dbd8ac7fc69d27935168e3e44553"
BASE = f"https://raw.githubusercontent.com/KanjiVG/kanjivg/{REVISION}/kanji/"
text = (ROOT / "Shared/Kana.swift").read_text()
hiragana = set(re.findall(r'\("([\u3041-\u3096])",', text)) | set("ゃゅょ")
characters = sorted(hiragana | {chr(ord(c) + 0x60) for c in hiragana})


def download(character):
    with urllib.request.urlopen(BASE + f"{ord(character):05x}.svg", timeout=45) as response:
        svg = ET.fromstring(response.read())
    width = float(svg.attrib["viewBox"].split()[2])
    strokes = []
    for element in svg.iter("{http://www.w3.org/2000/svg}path"):
        path = parse_path(element.attrib["d"])
        points = [path.point(i / 20) for i in range(21)]
        strokes.append([[round(p.real / width, 4), round(p.imag / width, 4)] for p in points])
    if not strokes:
        raise ValueError(f"No strokes found for {character}")
    return character, strokes


with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
    data = dict(pool.map(download, characters))
(ROOT / "LearnKana/Content/kana-strokes-brush.json").write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")
print(f"{len(data)} kana; {sum(map(len, data.values()))} strokes")
