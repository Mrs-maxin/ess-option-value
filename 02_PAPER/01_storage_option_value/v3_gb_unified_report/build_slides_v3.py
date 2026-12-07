#!/usr/bin/env python3
"""Build the eight-slide report from the approved Markdown and formal MATLAB CSVs."""
from __future__ import annotations

import argparse
from collections import defaultdict
import csv
from hashlib import sha256
from io import BytesIO
from itertools import combinations
import json
from pathlib import Path
import re
import shutil
import sys
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.util import Inches, Pt

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "v2_report"))
from build_slides_v2 import (
    AMBER, BLUE, BODY_END, CONTENT_WIDTH, GRAY, GREEN, HEIGHT, INK, MARGIN,
    NAVY, RED, RULE, WIDTH, ExpectedShape, Layout, Page, Rect, Section, art_canvas,
    art_png, arrow, condensed, diagram_box, fit, formula_image, verify_render, write_frame,
)

REPORT = Path(__file__).resolve().parent
ROOT = REPORT.parents[2]
INPUT = ROOT / "data/01_storage_option_value"
RESULT = ROOT / "result/01_storage_option_value"
FIGURES = REPORT.parent / "latex/figures"
SOURCE = REPORT / "汇报讲稿_v3_单一英国网定稿文案.md"
OUTPUT = REPORT / "EssOptionValue_汇报讲稿_v3_单一英国网.pptx"
SLOT = re.compile(r"\[\[([A-Z][A-Z_0-9]+)\]\]")
FORBIDDEN = re.compile(r"[$\\：——“”（）]|\[\[|\]\]|" + "\u8c03\u76f8|\u663e\u8457")
NUM_PAGES = 8
DARK_BLUE, DARK_RED = "#" + NAVY, "#" + RED
POLICY_METHODS = ("proposed", "neglect_degradation", "market_m2_regulated", "market_m1_merchant")


def read_csv(case: str, name: str) -> list[dict[str, str]]:
    with (RESULT / ("case_gb_" + case) / (name + ".csv")).open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def cost_at(rows: list[dict[str, str]], parameter: float, method: str) -> dict[str, str]:
    selected, = [r for r in rows if float(r["Parameter"]) == parameter and r["Method"] == method]
    return selected


def value(row: dict[str, str], name: str) -> float:
    number = float(row[name])
    if not np.isfinite(number):
        raise ValueError(f"Undefined metric {name}: {row['Method']} at {row['Parameter']}")
    return number


def terminal_capacity(rows: list[dict[str, str]], buses: set[int], technology: str) -> dict[float, float]:
    expected = defaultdict(float)
    for r in rows:
        if (r["Method"] == "proposed" and r["Terminal"].lower() in {"1", "true"}
                and r["Technology"] == technology and int(r["Bus"]) in buses):
            expected[float(r["Parameter"])] += float(r["Probability"]) * float(r["InServiceMW"])
    if not expected:
        raise ValueError(f"Missing terminal capacities for buses {buses} and technology {technology}")
    return dict(expected)


def official_ptdf() -> list[dict[str, str]]:
    entries = sorted((r for r in read_csv("siting", "ptdf")
                      if int(r["NewAcCircuits"]) == 1 and int(r["Branch"]) == 2),
                     key=lambda r: int(r["Bus"]))
    assert [int(r["Bus"]) for r in entries] == [1, 2, 3, 4, 5]
    return entries


def slot_values() -> dict[str, str]:
    duration = read_csv("duration", "costs")
    siting = read_csv("siting", "costs")
    cap = read_csv("siting", "capacity")
    policy = read_csv("policy", "costs")
    r = official_ptdf()
    hub = terminal_capacity(cap, {3}, "BESS")
    sending = terminal_capacity(cap, {1, 2}, "LDES")
    c0, _, c2, c1 = [cost_at(policy, 1, name) for name in POLICY_METHODS]
    money, p = "OptionValueMillionGBP", "OptionLossPct"
    durations = [x for x in duration if x["Method"] == "neglect_degradation" and 3 <= float(x["Parameter"]) <= 10]
    assert durations
    gain = value(cost_at(siting, 0.40, "proposed"), money) - value(cost_at(siting, 0.40, "fixed_receiving"), money)
    return {
        "C1_OV_SHORT": f"{value(cost_at(duration, 1, 'proposed'), money):.2f}",
        "C1_OV_LONG_LDES": f"{value(cost_at(duration, 18, 'stoch_ldes_only'), money):.2f}",
        "C1_OV_LONG_BESS": f"{value(cost_at(duration, 18, 'stoch_bess_only'), money):.2f}",
        "C1_DEG_LOSS_PCT": f"{max(value(x, p) for x in durations):.1f}%",
        "C2_PTDF_REC_BEFORE": f"{abs(float(r[3]['PTDFBefore'])):.4f}",
        "C2_PTDF_REC_AFTER": f"{abs(float(r[3]['PTDFAfter'])):.4f}",
        "C2_PTDF_HUB_AFTER": f"{abs(float(r[2]['PTDFAfter'])):.4f}",
        "C2_SEND_LDES_MAX": f"{max(sending.values()):.1f}",
        "C2_HUB_BESS_MIN": f"{min(hub.values()):.1f}",
        "C2_HUB_BESS_MAX": f"{max(hub.values()):.1f}",
        "C2_OV_GAIN_VS_REC": f"{gain:.2f}",
        "C3_OV_CENTRAL": f"{value(c0, money):.2f}",
        "C3_M1_LOSS_PCT": f"{value(c1, p):.1f}%",
        "C3_M1_LOSS_GBP": f"{value(c1, 'OptionLossMillionGBP'):.2f}",
        "C3_M2_RECOVER_GBP": f"{value(c2, money) - value(c1, money):.2f}",
        "C3_M2_RETAIN_PCT": f"{value(c2, 'OptionRetainedPct'):.1f}%",
        "C3_M2_GAP_GBP": f"{value(c2, 'OptionLossMillionGBP'):.2f}",
    }


def read_report(numbers: dict[str, str]) -> list[Page]:
    source = SOURCE.read_text(encoding="utf-8")
    assert set(SLOT.findall(source)) == set(numbers)
    pages = []
    section = None
    for original in SLOT.sub(lambda match: numbers[match[1]], source).splitlines():
        line = original.strip()
        title = re.fullmatch(r"## 第 (\d+) 页 (.+)", line)
        if title:
            pages.append(Page(int(title[1]), title[2]))
            section = None
        elif not pages or line in {"", "---"}:
            continue
        elif line.startswith("- "):
            section = Section(line[2:])
            pages[-1].sections.append(section)
        elif section is None:
            raise ValueError(f"Unassigned slide text: {original}")
        elif line.startswith("$$") and line.endswith("$$"):
            assert section.formula is None
            section.formula = line[2:-2]
        else:
            section.text.append(line)
    assert [p.number for p in pages] == list(range(1, NUM_PAGES + 1))
    assert sum(s.label == "承接导语" for p in pages for s in p.sections) == 7
    assert sum(bool(s.formula) for p in pages for s in p.sections) == 2
    return pages


def title_of(section: Section) -> str:
    return re.sub(r"^(?:分栏卡片|要点|卡片)[一二三] ", "", section.label)


def gb_topology():
    fig, ax = art_canvas(6.95, 5.15)
    grid = json.loads((INPUT / "gb_unified_grid.json").read_text(encoding="utf-8"))
    positions = {1: (50, 91), 2: (50, 72), 3: (22, 47), 4: (68, 47), 5: (68, 28)}
    ax.axhspan(57, 100, color="#F1F7FC")
    ax.axhspan(20, 42, color="#F4F8F6")
    for line in grid["branches"]:
        start, end = positions[line["from"]], positions[line["to"]]
        if line["type"] == "AC" and not line["candidate"]:
            ax.plot(*zip(start, end), color=DARK_BLUE, lw=2.1, zorder=2)
    arrow(ax, positions[2], positions[3], BLUE, width=1.55, curve=0.48, style="-")
    arrow(ax, positions[2], positions[3], DARK_RED, width=1.6, curve=0.24, linestyle="--", style="-")
    arrow(ax, positions[2], positions[4], GREEN, width=1.7, curve=-0.48, linestyle="--", style="-")
    ax.text(1.7, 72.5, "Western HVDC", color=BLUE, fontsize=12.0)
    ax.text(1.7, 62.5, "待建跨海直流\n5 年工期", color=DARK_RED, fontsize=12.5)
    ax.text(76, 62.5, "B6 交流升级线\n5 年工期", color=GREEN, fontsize=12.5)
    ax.text(43.8, 57.5, "6.7 GW B6\n安全断面", color=DARK_BLUE, fontsize=12.1,
            ha="center", bbox=dict(facecolor="white", edgecolor="none", pad=2))
    for bus, name in enumerate(grid["buses"], 1):
        x, y = positions[bus]
        ax.scatter(x, y, s=260, zorder=4, ec=DARK_BLUE, fc="white", linewidth=1.4)
        ax.text(x, y, str(bus), va="center", ha="center", zorder=5, fontsize=12, weight="bold")
        shift, vertical = {1:(4,0),2:(5,4),3:(-5,-6),4:(4,-5),5:(4,0)}[bus]
        ax.text(x+shift, y+vertical, name, va="center", fontsize=12.7, weight="bold")
    ax.plot([2, 98], [18, 18], color="#CBD7E4", linewidth=0.9)
    for i, (x, w, label, color) in enumerate((
            (2, 24, "首期先观望", DARK_BLUE), (35, 26, "高增长再开工", DARK_RED),
            (70, 28, "储能度过 5 年工期", BLUE))):
        diagram_box(ax, x, 3, w, 9, label, color, size=12.25, bold=True)
        if i < 2:
            arrow(ax, (x+w+1, 7.5), (x+w+7.5, 7.5), color)
    return fig


def planning():
    fig, ax = art_canvas(6.95, 5.15)
    x = [10, 20, 35, 60, 85]
    for y, color in ((86, DARK_RED), (73, BLUE)):
        ax.plot(x, [79.5, 79.5, y, y, y], "-o", color=color, lw=2.1, ms=5)
    for xx, year in zip(x, (0, 2, 5, 10, 15), strict=True):
        ax.text(xx, 63.5, f"{year} 年", ha="center", fontsize=12)
    ax.text(89, 86, "高增长", color=DARK_RED, va="center", fontsize=12)
    ax.text(89, 73, "低增长", color=BLUE, va="center", fontsize=12)
    ax.text(2, 95, "非等长工期场景树", fontsize=15, weight="bold")
    ax.text(2, 52, "从开工到投运", fontsize=14, weight="bold")
    for y, duration, label, color in ((43,0,"锂离子电池",BLUE),(35,2,"长时储能",GREEN),(27,5,"新建输电通道",DARK_RED)):
        ax.text(2, y, label, va="center", fontsize=12.3)
        length = duration*9
        ax.scatter(32, y, s=32, color=color)
        if duration:
            arrow(ax, (32,y), (32+length,y), color, width=2)
        ax.text(34+length, y, f"{duration} 年", color=color, va="center", fontsize=12)
    for (x, text, color) in ((2, "等额年化\n资本计费", BLUE), (35, "纯资源成本\n无整数运行", DARK_BLUE),
                              (68, "80% 健康度\n分批次补芯", GREEN)):
        diagram_box(ax, x, 2, 30, 15, text, color, size=12.4, bold=True, fill="#F5F8FB")
    return fig


def annual_costs():
    raw = json.loads((INPUT / "shared.json").read_text())
    r = raw["discountRate"]
    storage = raw["storage"]
    factor = np.array([(1+r)**s["leadYears"]*r/(1-(1+r)**(-s["lifeYears"])) for s in storage])
    power = (factor*np.array([s["powerCapex"] for s in storage])+[s["fixedOm"] for s in storage])/1000
    energy = factor*np.array([s["energyCapex"] for s in storage])/1000
    return power, energy, np.array([s["etaCharge"] for s in storage]), np.array([s["etaDischarge"] for s in storage])


def crossover():
    fig, frame = art_canvas(6.95, 5.15)
    powers, energy, charge, discharge = annual_costs()
    hours = np.linspace(0, 5.2, 120)
    curves = None
    for i, (label, factors, crossing) in enumerate((
            ("送端消纳", charge, (4.02, 3.13)), ("受端保供", 1/discharge, (3.79, 2.92)))):
        slopes = energy*factors
        ax = fig.add_axes([0.125+0.43*i, 0.18, 0.39, 0.60])
        curves = [
            ax.plot(hours, powers[0]+slopes[0]*hours, "--", color=BLUE, lw=2, label="锂离子电池")[0],
            ax.plot(hours, powers[0]+1.25*slopes[0]*hours, color=DARK_RED, lw=2, label="锂电计入补芯")[0],
            ax.plot(hours, powers[1]+slopes[1]*hours, color=GREEN, lw=2, label="长时储能")[0],
        ]
        exact = [(powers[1]-powers[0])/(mult*slopes[0]-slopes[1]) for mult in (1,1.25)]
        assert [round(t, 2) for t in exact] == list(crossing), (label, exact)
        for t, short, color in zip(exact, crossing, (BLUE, DARK_RED), strict=True):
            y = powers[1]+slopes[1]*t
            ax.vlines(t, 0, y, color=color, ls=":", lw=0.9)
            ax.scatter(t, y, s=33, fc="white", ec=color, lw=1.6, zorder=4)
            ax.text(t + (0.15 if color==BLUE else -0.12), 24 if color==BLUE else 9,
                    f"{short:.2f} h", color=color, fontsize=11.7,
                    ha="left" if color==BLUE else "right")
        arrow(ax, (exact[0], 20), (exact[1], 20), DARK_RED)
        ax.scatter([0,0], powers, color=[BLUE,GREEN], s=24, zorder=4, clip_on=False)
        ax.set(xlim=(0,5.2),ylim=(0,125),xticks=list(range(6)),yticks=[0,25,50,75,100,125])
        ax.tick_params(axis="both", labelsize=10.8)
        ax.set_title(label, fontsize=14, weight="bold", pad=9)
        if i:
            ax.tick_params(labelleft=False)
    fig.legend(curves, [line.get_label() for line in curves], loc="upper center",
               bbox_to_anchor=(0.56,0.98), frameon=False, ncols=3, fontsize=12, columnspacing=1.1)
    frame.text(2.5, 49, "单位功率年化总成本  £/kW/年", rotation=90, va="center", fontsize=12.4)
    frame.text(56, 6.1, "连续受阻时长  h", ha="center", fontsize=12.4)
    return fig


def ring_ptdf():
    fig, ring = art_canvas(5.65, 4.0)
    ring.text(1, 95, "B6 西通道潮流减小", fontsize=14, weight="bold")
    a,b,c = (13,72),(78,72),(55,91)
    ring.plot([a[0],b[0],c[0]],[a[1],b[1],c[1]], color=DARK_BLUE, lw=1.8)
    arrow(ring, (15, 74), (52.5, 90), DARK_RED, width=2.1)
    arrow(ring, (58, 98), (56, 93), GREEN, width=1.7)
    ring.text(61,96,"母线 3 有功放电",fontsize=11.5,color=GREEN)
    arrow(ring, a, b, BLUE, width=1.5, curve=0.10, style="-", linestyle="--")
    ring.text(47,59.6,"新建 2 → 4 交流升级线",fontsize=11.3,ha="center",color=BLUE)
    for (x,y), n in zip((a,b,c),(2,4,3),strict=True):
        ring.scatter(x,y,s=160,fc="white",ec=DARK_BLUE,zorder=4,lw=1.05)
        ring.text(x,y,str(n),ha="center",va="center",zorder=5,fontsize=11.5)
    data = official_ptdf()
    before, after = [np.array([abs(float(r[col])) for r in data]) for col in ("PTDFBefore","PTDFAfter")]
    ax=fig.add_axes([0.12,0.14,0.86,0.43])
    x=np.arange(5)+1
    ax.bar(x-0.17,before,0.30,color=BLUE,label="新建前")
    ax.bar(x+0.17,after,0.30,color=GREEN,label="新建后")
    ax.set(xlim=(0.5,5.5),ylim=(0,0.89),xticks=x,yticks=[0,0.2,0.4,0.6,0.8])
    ax.set_xlabel("母线", fontsize=11, labelpad=1)
    ax.set_ylabel(r"$|\varphi_{2,k}|$", fontsize=13)
    ax.tick_params(labelsize=10)
    ax.legend(loc="upper left",ncols=2,frameon=False,fontsize=10.6,columnspacing=0.7,handlelength=1.1)
    return fig


def policy_bars():
    fig, frame = art_canvas(5.75, 4.0)
    costs = read_csv("policy","costs")
    rows = [cost_at(costs,1,key) for key in POLICY_METHODS]
    grid = json.loads((INPUT / "gb_unified_grid.json").read_text(encoding="utf-8"))
    years = max(n[1]+n[2] for n in grid["nodes"])
    measures = [
        ("系统期权价值  百万英镑", [value(r,"OptionValueMillionGBP") for r in rows], ".0f"),
        ("年均期望弃风电量  TWh", [value(r,"ExpectedCurtailmentMWh")/years/1e6 for r in rows], ".2f"),
    ]
    labels = ("本文集中规划","忽略容量退化","监管修正 M2","商业选址 M1")
    for i, (title, numbers, precision) in enumerate(measures):
        ax = fig.add_axes([0.28, 0.54-0.45*i, 0.69, 0.31])
        ax.barh(np.arange(4), numbers, height=0.60, color=(DARK_RED, AMBER, GREEN, BLUE))
        ax.set_yticks(np.arange(4), labels)
        ax.invert_yaxis()
        ax.set_title(title,loc="left",fontweight="bold",fontsize=12.5,pad=6)
        ax.tick_params(axis="both", labelsize=10.8, length=2.5)
        assert all(n >= -1e-6 for n in numbers), (title, numbers)
        right = max(numbers)*1.24
        ax.set_xlim(0, right)
        for j, n in enumerate(numbers):
            ax.text(n + right*.018,j,format(n, precision),va="center",fontsize=10.2)
    return fig


class ReportLayout(Layout):
    def footer(self, number: int) -> None:
        self.line("Footer rule", Rect(MARGIN, 7.19, CONTENT_WIDTH, 0.012), RULE)
        self.put("Page number", fit(f"{number} / {NUM_PAGES}", 1.05, 12.5, color=GRAY),
                 WIDTH - MARGIN - 1.05, 7.228, 1.05, align=PP_ALIGN.RIGHT)

    def header(self, page: Page, lead: Section) -> float:
        self.line("Title rule", Rect(MARGIN, 0.19, 0.62, 0.038), RED)
        for size in (23.5, 22.5, 21.5, 20.5, 19.5):
            title = fit(page.title, CONTENT_WIDTH, size, color=NAVY, bold=True, line_factor=1.14)
            if len(title.lines) == 1:
                break
        assert len(title.lines) == 1, page.number
        y = self.put("Title", title, MARGIN, 0.29, CONTENT_WIDTH) + 0.088
        source, = lead.text
        rail = 4 / 72
        side, pad = 0.14, 0.054
        body = fit(source, CONTENT_WIDTH - rail - 2*side, 14, color=NAVY, line_factor=1.22, width_factor=0.89)
        rect = Rect(MARGIN + rail, y, CONTENT_WIDTH - rail, body.height + 2*pad)
        self.line("Lead accent", Rect(MARGIN, y, rail, rect.h), BLUE.removeprefix("#"))
        box = self.slide.shapes.add_textbox(*rect.emu())
        box.name = "Lead"
        box.fill.solid()
        box.fill.fore_color.rgb = RGBColor.from_string("EEF4FA")
        for line in body.lines:
            assert line
        write_frame(box.text_frame, body, PP_ALIGN.LEFT)
        box.text_frame.margin_left = box.text_frame.margin_right = Inches(side)
        box.text_frame.margin_top = box.text_frame.margin_bottom = Inches(pad)
        self.expected.append(ExpectedShape(box.name, rect, (body.expected,)))
        return y + rect.h + 0.13


def row_cards(layout: ReportLayout, cards: list[Section], y: float, *, size: float,
              fractions: tuple[float, float, float] = (1/3, 1/3, 1/3)) -> float:
    gap = 0.22
    content = CONTENT_WIDTH - 2*gap
    x = MARGIN
    end = y
    assert len(cards) == 3
    for i, (card, fraction) in enumerate(zip(cards, fractions, strict=True)):
        width = content*fraction
        layout.line(f"Card {i+1} rule", Rect(x,y,width,0.022), RED if i == 0 else NAVY)
        heading = fit(title_of(card),width,14.5,bold=True,color=NAVY,line_factor=1.14,width_factor=0.92)
        start = layout.put(f"Card {i+1} heading",heading,x,y+0.065,width)+0.025
        source, = card.text
        body = fit(source,width,size,line_factor=1.23,width_factor=0.90)
        end = max(end,layout.put(f"Card {i+1} body",body,x,start,width))
        x += width+gap
    return end


def column_cards(layout: ReportLayout, cards: list[Section], box: Rect, scratch: Path, page: int) -> float:
    indent = 0.15
    x, w = box.x+indent, box.w-indent
    items = []
    for i, card in enumerate(cards, 1):
        title = fit(title_of(card),w,15.5,color=NAVY,bold=True,line_factor=1.15,width_factor=0.90)
        source, = card.text
        body = fit(source,w,13.5,line_factor=1.23,width_factor=0.87)
        image = None
        h = title.height + 0.035 + body.height
        if card.formula:
            png = formula_image(card.formula,scratch,f"formula_{page}_{i}")
            with Image.open(BytesIO(png)) as rgba:
                iw, ih = rgba.size
            fw = min(w,iw/600*1.4)
            image = png, fw, fw*ih/iw
            h += 0.05+image[2]
        items.append((title,body,image,h))
    free = box.h - sum(i[3] for i in items)
    assert free >= 0.15, (page, free)
    gap = min(0.35,free/2)
    y = box.y+(free-2*gap)/2
    for i, (title,body,image,h) in enumerate(items,1):
        layout.line(f"Card {i} rule",Rect(box.x,y+0.015,0.03,h-0.024),RED if i == 1 else NAVY)
        y = layout.put(f"Card {i} heading",title,x,y,w)+0.035
        y = layout.put(f"Card {i} body",body,x,y,w)
        if image:
            png, fw, fh = image
            y += 0.05
            layout.picture(f"Card {i} formula",png,Rect(x,y,fw,fh))
            y += fh
        y += gap
    return y-gap


def figure_paths(section: Section) -> list[str]:
    return re.findall(r"`([^`]+\.png)`", " ".join(section.text))


def place_official(layout: ReportLayout, path: str, box: Rect) -> None:
    file = ROOT / path if "/" in path else FIGURES / path
    layout.picture(file.name,file.read_bytes(),box,path=file.relative_to(ROOT).as_posix())


def compose(slide, page: Page, scratch: Path) -> ReportLayout:
    layout = ReportLayout(slide)
    num = page.number
    if num == 1:
        main, english, *panels = page.sections
        layout.line("Title rule",Rect(MARGIN,0.54,0.78,0.045),RED)
        layout.put("Cover heading",fit(page.title,CONTENT_WIDTH,15.5,color=RED,bold=True),
                   MARGIN,0.76,CONTENT_WIDTH)
        y = layout.put("Title",fit(main.text[0],CONTENT_WIDTH,32.5,color=NAVY,bold=True,line_factor=1.18),
                       MARGIN,1.36,CONTENT_WIDTH)
        layout.put("Subtitle",fit(english.text[0],CONTENT_WIDTH,18.5,color=GRAY),MARGIN,y+0.17,CONTENT_WIDTH)
        end = row_cards(layout,panels,4.33,size=14)
    else:
        lead, *sections = page.sections
        assert lead.label == "承接导语"
        start = layout.header(page,lead)
        if num <= 5:
            spec, *cards = sections
            left_width = CONTENT_WIDTH*0.58
            gap = 0.22
            left = Rect(MARGIN,start,left_width,BODY_END-start-0.10)
            if num == 5:
                path, = figure_paths(spec)
                place_official(layout,path,left)
            else:
                graph = {2: gb_topology, 3: planning, 4: crossover}[num]()
                layout.picture("Mechanism figure",art_png(graph,scratch,f"diagram_{num}"),left)
            right = Rect(MARGIN+left_width+gap,start,CONTENT_WIDTH-left_width-gap,left.h)
            end = column_cards(layout,cards,right,scratch,num)
        elif num in (6,7):
            spec, *cards = sections
            images = figure_paths(spec)
            width = (CONTENT_WIDTH-0.18)/2
            height = 4.05
            chart = ring_ptdf() if num == 6 else policy_bars()
            layout.picture("Comparison figure",art_png(chart,scratch,f"diagram_{num}"),
                           Rect(MARGIN,start,width,height))
            # The full-size regional capacity panel keeps all six legend entries readable.
            place_official(layout,images[0],Rect(MARGIN+width+0.18,start,width,height))
            widths = (0.285,0.32,0.395) if num == 7 else (1/3,1/3,1/3)
            end = row_cards(layout,cards,start+height+0.055,size=12.5,fractions=widths)
        else:
            *cards, steps = sections
            end = row_cards(layout,cards,start+0.44,size=14)
            y = max(end+0.34,5.50)
            assert len(steps.text) == 2
            y = layout.put("Next steps heading",fit(steps.label,CONTENT_WIDTH,15.5,bold=True,color=NAVY),
                           MARGIN,y,CONTENT_WIDTH)+0.045
            for i, step in enumerate(steps.text,1):
                line = fit(step,CONTENT_WIDTH-0.18,13.5,line_factor=1.21)
                layout.line(f"Step {i} rule",Rect(MARGIN,y+0.018,0.037,line.height-0.02),
                            RED if i==1 else NAVY)
                y = layout.put(f"Step {i}",line,MARGIN+0.18,y,CONTENT_WIDTH-0.18)+0.09
            end = y
    assert end <= BODY_END, (num,end)
    layout.footer(num)
    return layout


def verify(path: Path, layouts: list[ReportLayout]) -> None:
    ppt = Presentation(path)
    assert (ppt.slide_width,ppt.slide_height) == (Inches(WIDTH),Inches(HEIGHT))
    assert len(ppt.slides) == len(layouts) == NUM_PAGES
    for page, (slide, layout) in enumerate(zip(ppt.slides,layouts,strict=True),1):
        bounds = []
        for shape, expected in zip(slide.shapes,layout.expected,strict=True):
            x,y,w,h = shape.left,shape.top,shape.width,shape.height
            assert shape.name == expected.name and min(x,y,w,h) >= 0
            assert x+w <= ppt.slide_width and y+h <= ppt.slide_height
            assert max(abs(a-b) for a,b in zip((x,y,w,h),expected.bounds.emu(),strict=True)) <= 1
            bounds.append((shape.name,x,y,x+w,y+h))
            if shape.has_text_frame:
                actual = shape.text_frame.text
                assert not FORBIDDEN.search(actual), (page,actual)
                assert condensed(actual) == condensed("".join(expected.text)), (page,shape.name)
                if shape.name == "Lead":
                    assert shape.text_frame.paragraphs[0].font.size == Pt(14)
            if expected.image_hash:
                assert sha256(shape.image.blob).hexdigest() == expected.image_hash
                assert not any((shape.crop_left,shape.crop_top,shape.crop_right,shape.crop_bottom))
        for (a,x1,y1,x2,y2),(b,u1,v1,u2,v2) in combinations(bounds,2):
            assert min(x2,u2) <= max(x1,u1) or min(y2,v2) <= max(y1,v1), (page,a,b)
        print(f"Page {page}: exact text, figures and geometry verified")


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--render",action="store_true",help="Verify a LibreOffice PDF rendering.")
    cli.add_argument("--preview-dir",type=Path,help="Keep PDF and PNG previews in the selected directory.")
    args = cli.parse_args()
    if args.preview_dir and not args.render:
        cli.error("--preview-dir requires --render")
    with TemporaryDirectory(prefix="ess-v3-layout-") as folder:
        scratch = Path(folder)
        deck = Presentation()
        deck.slide_width,deck.slide_height = Inches(WIDTH),Inches(HEIGHT)
        deck.core_properties.title = "EssOptionValue"
        layouts = [compose(deck.slides.add_slide(deck.slide_layouts[6]),p,scratch)
                   for p in read_report(slot_values())]
        draft = scratch/OUTPUT.name
        deck.save(draft)
        verify(draft,layouts)
        if args.render:
            verify_render(draft,layouts,scratch,args.preview_dir or scratch/"preview")
        shutil.copyfile(draft,OUTPUT)
        print(OUTPUT)


if __name__ == "__main__":
    main()
