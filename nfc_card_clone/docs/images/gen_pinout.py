#!/usr/bin/env python3
# Generate an SVG of the Raspberry Pi 40-pin header, highlighting the pins used
# for the PN532 UART wiring (and noting the pin8<->pin10 loopback).
import html

pins = [
    (1, "3V3", "3V3"),        (2, "5V", "5V"),
    (3, "GPIO2 (SDA1)", "I2C"),(4, "5V", "5V"),
    (5, "GPIO3 (SCL1)", "I2C"),(6, "GND", "GND"),
    (7, "GPIO4", "GPIO"),     (8, "GPIO14 (TXD)", "GPIO"),
    (9, "GND", "GND"),        (10, "GPIO15 (RXD)", "GPIO"),
    (11, "GPIO17", "GPIO"),   (12, "GPIO18", "GPIO"),
    (13, "GPIO27", "GPIO"),   (14, "GND", "GND"),
    (15, "GPIO22", "GPIO"),   (16, "GPIO23", "GPIO"),
    (17, "3V3", "3V3"),       (18, "GPIO24", "GPIO"),
    (19, "GPIO10 (MOSI)", "GPIO"),(20, "GND", "GND"),
    (21, "GPIO9 (MISO)", "GPIO"),(22, "GPIO25", "GPIO"),
    (23, "GPIO11 (SCLK)", "GPIO"),(24, "GPIO8 (CE0)", "GPIO"),
    (25, "GND", "GND"),       (26, "GPIO7 (CE1)", "GPIO"),
    (27, "GPIO0 (ID_SD)", "GPIO"),(28, "GPIO1 (ID_SC)", "GPIO"),
    (29, "GPIO5", "GPIO"),    (30, "GND", "GND"),
    (31, "GPIO6", "GPIO"),    (32, "GPIO12", "GPIO"),
    (33, "GPIO13", "GPIO"),   (34, "GND", "GND"),
    (35, "GPIO19", "GPIO"),   (36, "GPIO16", "GPIO"),
    (37, "GPIO26", "GPIO"),   (38, "GPIO20", "GPIO"),
    (39, "GND", "GND"),       (40, "GPIO21", "GPIO"),
]
pinmap = {p: (lbl, cat) for p, lbl, cat in pins}

cat_fill = {"3V3": "#ffe0b2", "5V": "#ffcdd2", "GND": "#546e7a",
            "GPIO": "#e3eef5", "I2C": "#e1d5f0"}
cat_text = {"3V3": "#7a4f00", "5V": "#7a0000", "GND": "#ffffff",
            "GPIO": "#143b4a", "I2C": "#3d2a5c"}
used = {1, 6, 8, 10}
tags = {
    1:  "PN532 VCC (3.3V)",
    6:  "PN532 GND",
    8:  "Pi TXD → PN532 RXD",
    10: "Pi RXD ← PN532 TXD",
}
tag_color = "#00897b"

W = 860
top = 128
row_h = 34
box_w, box_h = 52, 26
rows = 20
bottom = top + rows * row_h + 110
H = bottom

cx = 372
gap = 16
left_x = cx - gap // 2 - box_w
right_x = cx + gap // 2
lnum = left_x + box_w / 2
rnum = right_x + box_w / 2

def esc(s): return html.escape(s)

svg = []
svg.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="Helvetica,Arial,sans-serif">')
svg.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>')
svg.append(f'<text x="{W/2}" y="40" text-anchor="middle" font-size="22" font-weight="700" fill="#1a1a1a">Raspberry Pi 40-pin GPIO ヘッダ (Pi Zero WH)</text>')
svg.append(f'<text x="{W/2}" y="66" text-anchor="middle" font-size="15" fill="#555">PN532 UART 配線 — 緑枠が今回使うピン</text>')
svg.append(f'<text x="{W/2}" y="92" text-anchor="middle" font-size="13" fill="#888">pin1 = 基板の四角パッド側 / pin8・pin10 は隣同士（ループバックA はこの2本を直結）</text>')

# connector outline
svg.append(f'<rect x="{left_x-6}" y="{top-8}" width="{box_w*2+gap+12}" height="{rows*row_h+4}" rx="8" fill="#f2f2f2" stroke="#cccccc"/>')

for i in range(rows):
    y = top + i * row_h
    cyr = y + box_h / 2
    for side in ("L", "R"):
        pin = 2 * i + 1 if side == "L" else 2 * i + 2
        lbl, cat = pinmap[pin]
        bx = left_x if side == "L" else right_x
        nx = lnum if side == "L" else rnum
        fill = cat_fill[cat]; tcol = cat_text[cat]
        stroke = tag_color if pin in used else "#b7c4cc"
        sw = 3.5 if pin in used else 1
        svg.append(f'<rect x="{bx}" y="{y}" width="{box_w}" height="{box_h}" rx="5" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')
        svg.append(f'<text x="{nx}" y="{cyr+1}" text-anchor="middle" dominant-baseline="middle" font-size="13" font-weight="700" fill="{tcol}">{pin}</text>')
        # function label (outer)
        if side == "L":
            fx = bx - 12
            fw = "700" if pin in used else "400"
            svg.append(f'<text x="{fx}" y="{cyr+1}" text-anchor="end" dominant-baseline="middle" font-size="13" font-weight="{fw}" fill="#333">{esc(lbl)}</text>')
        else:
            fx = bx + box_w + 12
            fw = "700" if pin in used else "400"
            svg.append(f'<text x="{fx}" y="{cyr+1}" text-anchor="start" dominant-baseline="middle" font-size="13" font-weight="{fw}" fill="#333">{esc(lbl)}</text>')

# callout tags
# pin1 (left column, row0) -> tag on far left
def tag_box(x, y, w, text, anchor_x, anchor_y):
    svg.append(f'<rect x="{x}" y="{y-13}" width="{w}" height="26" rx="6" fill="{tag_color}"/>')
    svg.append(f'<text x="{x+w/2}" y="{y+1}" text-anchor="middle" dominant-baseline="middle" font-size="12.5" font-weight="700" fill="#ffffff">{esc(text)}</text>')

# left tag for pin1
y1 = top + 0 * row_h + box_h / 2
lw = 150
lx = 20
svg.append(f'<line x1="{lx+lw}" y1="{y1}" x2="{left_x-120}" y2="{y1}" stroke="{tag_color}" stroke-width="1.5" stroke-dasharray="3,2"/>')
tag_box(lx, y1, lw, tags[1], None, None)

# right tags for pin6,8,10
for pin in (6, 8, 10):
    i = (pin - 2) // 2
    yy = top + i * row_h + box_h / 2
    tx = right_x + box_w + 130
    tw = 190
    svg.append(f'<line x1="{right_x+box_w+118}" y1="{yy}" x2="{tx}" y2="{yy}" stroke="{tag_color}" stroke-width="1.5" stroke-dasharray="3,2"/>')
    tag_box(tx, yy, tw, tags[pin], None, None)

# loopback hint between pin8 and pin10
y8 = top + 3 * row_h + box_h / 2
y10 = top + 4 * row_h + box_h / 2
bracx = right_x + box_w + 60
svg.append(f'<path d="M {right_x+box_w+6} {y8} H {bracx} V {y10} H {right_x+box_w+6}" fill="none" stroke="#c62828" stroke-width="2"/>')
svg.append(f'<text x="{bracx+6}" y="{(y8+y10)/2+1}" dominant-baseline="middle" font-size="11.5" font-weight="700" fill="#c62828">ループバックA</text>')

# legend
ly = top + rows * row_h + 34
items = [("3.3V", cat_fill["3V3"]), ("5V", cat_fill["5V"]), ("GND", cat_fill["GND"]),
         ("GPIO", cat_fill["GPIO"]), ("I2C(SDA/SCL)", cat_fill["I2C"])]
x = 30
svg.append(f'<text x="{x}" y="{ly-16}" font-size="13" font-weight="700" fill="#333">凡例:</text>')
for name, col in items:
    svg.append(f'<rect x="{x}" y="{ly-6}" width="22" height="16" rx="3" fill="{col}" stroke="#b7c4cc"/>')
    svg.append(f'<text x="{x+28}" y="{ly+2}" dominant-baseline="middle" font-size="12.5" fill="#333">{esc(name)}</text>')
    x += 55 + len(name) * 7
svg.append(f'<rect x="{x}" y="{ly-6}" width="22" height="16" rx="3" fill="#ffffff" stroke="{tag_color}" stroke-width="3"/>')
svg.append(f'<text x="{x+28}" y="{ly+2}" dominant-baseline="middle" font-size="12.5" font-weight="700" fill="#333">今回使うピン</text>')

svg.append('</svg>')
import os
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pi_pinout.svg")
open(out, "w").write("\n".join(svg))
print("wrote", out)
# PNG regeneration (needs the project's preinstalled Chromium + Playwright):
#   node -e "const{chromium}=require('playwright'),fs=require('fs');(async()=>{const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:2});await p.setContent('<body style=margin:0>'+fs.readFileSync('pi_pinout.svg','utf8')+'</body>');await (await p.$('svg')).screenshot({path:'pi_pinout.png'});await b.close();})()"
