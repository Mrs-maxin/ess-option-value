#!/usr/bin/env python3
"""Build and verify a PowerPoint from the approved Markdown and its linked figures.

Requires python-pptx, Matplotlib, NumPy, Pillow, fontconfig, pdfLaTeX (standalone and newtx),
and pdftocairo. Use --render for a LibreOffice and PyMuPDF preview check.
"""
from __future__ import annotations

import argparse
import csv
import json
from collections import Counter
from dataclasses import dataclass, field, replace
from functools import lru_cache
from hashlib import sha256
from io import BytesIO
from itertools import combinations, groupby
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
from xml.sax.saxutils import escape

import matplotlib
from matplotlib import font_manager
from matplotlib.figure import Figure
from matplotlib.lines import Line2D
from matplotlib.patches import FancyArrowPatch, Rectangle
import numpy as np
from PIL import Image, ImageFont
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, MSO_AUTO_SIZE, PP_ALIGN
from pptx.oxml.ns import qn
from pptx.oxml.xmlchemy import OxmlElement
from pptx.util import Inches, Pt

REPORT = Path(__file__).resolve().parent
PROJECT = REPORT.parents[2]
SOURCE = REPORT / "汇报讲稿_v2_定稿文案.md"
OUTPUT = REPORT / "EssOptionValue_汇报讲稿_v2.pptx"
WIDTH, HEIGHT = 13.333, 7.5
MARGIN = 0.61
CONTENT_WIDTH = WIDTH - 2 * MARGIN
BODY_END = 7.11
NAVY, RED, INK, GRAY, RULE = "1B365D", "C3272B", "1B2430", "506178", "DCE2EA"
YAHEI, TIMES, MATH = "Microsoft YaHei", "Times New Roman", "Cambria Math"
DPI = 600
PAGE_COUNT = 9

EAST_ASIAN = r"\u3000-\u9fff\uf900-\ufaff\uff00-\uffef"
PROSE_CHUNKS = re.compile(rf"\s+|[{EAST_ASIAN}]|[^{EAST_ASIAN}\s]+")
NO_LINE_START = "，。；、！？：）】」％．"
FORBIDDEN = re.compile(r"[$\\：]|——|[（）“”]")
VARIABLES = {
    "Delta": "Δ", "ell": "ℓ", "varepsilon": "ε", "rho": "ρ",
    "sigma": "σ", "varphi": "φ", "le": "≤", "ge": "≥", "in": "∈",
    "times": "×", "to": "→", "%": "%",
}


@dataclass
class Section:
    label: str
    text: list[str] = field(default_factory=list)
    formula: str | None = None
    images: list[str] = field(default_factory=list)


@dataclass
class Page:
    number: int
    title: str
    sections: list[Section] = field(default_factory=list)
    table: list[list[str]] = field(default_factory=list)


def read_pages() -> list[Page]:
    pages: list[Page] = []
    current: Page | None = None
    section: Section | None = None
    for original in SOURCE.read_text(encoding="utf-8").splitlines():
        line = original.strip()
        heading = re.fullmatch(r"## 第 (\d+) 页 (.+)", line)
        if heading:
            current = Page(int(heading[1]), heading[2])
            pages.append(current)
            section = None
        elif current is None or line in ("", "---"):
            continue
        elif line.startswith("- "):
            section = Section(line[2:])
            current.sections.append(section)
        elif line.startswith("|") and line.endswith("|"):
            cells = [s.strip() for s in line[1:-1].split("|")]
            if not all(re.fullmatch(r":?-{3,}:?", s) for s in cells):
                current.table.append(cells)
            section = None
        elif section is not None:
            if line.startswith("$$") and line.endswith("$$"):
                assert section.formula is None
                section.formula = line[2:-2]
            elif line.startswith("\x60") and line.endswith(".png\x60"):
                section.images.append(line[1:-1])
            else:
                section.text.append(line)
                section.images.extend(re.findall(r"`([^`]+\.png)`", line))
        else:
            raise ValueError(f"Unexpected line on page {current.number}: {line}")
    assert [p.number for p in pages] == list(range(1, PAGE_COUNT + 1))
    assert [(p.number, len(p.table), len(p.table[0])) for p in pages if p.table] == [(6, 5, 5)]
    assert [sum(s.formula is not None for s in p.sections) for p in pages] == [0, 0, 1, 1, 1, 0, 0, 0, 0]
    assert [sum(len(s.images) for s in p.sections) for p in pages] == [0, 0, 0, 0, 0, 1, 2, 1, 0]
    return pages


@dataclass(frozen=True)
class Span:
    text: str
    font: str = TIMES
    italic: bool = False
    script: int = 0


def plain_spans(text: str, italic: bool = False) -> list[Span]:
    return [
        Span("".join(chars), YAHEI if east_asian else TIMES, italic)
        for east_asian, chars in groupby(text, lambda c: bool(re.fullmatch(f"[{EAST_ASIAN}]", c)))
    ]


class InlineMath:
    """Convert the source's inline LaTeX vocabulary to editable PowerPoint runs."""

    def __init__(self, source: str):
        self.source = source
        self.pos = 0

    def peek(self) -> str:
        return self.source[self.pos:self.pos + 1]

    def skip_space(self) -> None:
        while self.peek() and self.peek().isspace():
            self.pos += 1

    def atom(self, upright: bool) -> list[Span]:
        self.skip_space()
        char = self.peek()
        if not char:
            raise ValueError(f"Missing math atom: {self.source}")
        self.pos += 1
        if char == "{":
            result = self.sequence(upright)
            if self.peek() != "}":
                raise ValueError(f"Unclosed math group: {self.source}")
            self.pos += 1
            return result
        if char != "\\":
            return [Span({"-": "−", "'": "′"}.get(char, char), italic=char.isalpha() and not upright)]
        command = re.match(r"[A-Za-z]+|.", self.source[self.pos:])
        assert command is not None
        name = command[0]
        self.pos += len(name)
        if name == "text":
            match = re.match(r"\{([^{}]*)\}", self.source[self.pos:])
            assert match is not None, self.source
            self.pos += len(match[0])
            return plain_spans(match[1])
        if name == "mathrm":
            return self.atom(upright=True)
        if name == "mathcal":
            operand, = self.atom(upright=True)
            return [Span({"K": "𝒦"}[operand.text], MATH)]
        if name == "bar":
            operand, = self.atom(upright)
            return [replace(operand, text=operand.text + "\u0304")]
        if name == "min":
            return [Span("min")]
        if name in VARIABLES:
            value = VARIABLES[name]
            return [Span(value, italic=value.islower() and not upright)]
        raise ValueError(f"Unknown inline math command {name}: {self.source}")

    def sequence(self, upright: bool = False) -> list[Span]:
        result = []
        self.skip_space()
        while self.peek() and self.peek() != "}":
            marker = self.peek()
            if marker in ("_", "^"):
                self.pos += 1
                level = -1 if marker == "_" else 1
                result.extend(replace(s, script=level) for s in self.atom(upright))
            else:
                result.extend(self.atom(upright))
            self.skip_space()
        return result

    def runs(self) -> list[Span]:
        spans = self.sequence()
        assert self.pos == len(self.source), self.source
        return spans


def chunks(source: str) -> list[list[Span]]:
    result: list[list[Span]] = []
    for token in re.split(r"(\$[^$\n]+\$|\*[^*\n]+\*|\x60[^\x60\n]+\x60)", source):
        if not token:
            continue
        if token[0] == "$":
            result.append(InlineMath(token[1:-1]).runs())
            continue
        italic = token[0] == "*"
        if italic or token[0] == "\x60":
            token = token[1:-1]
        for part in PROSE_CHUNKS.findall(token):
            spans = plain_spans(part, italic)
            if result and part[0] in NO_LINE_START:
                result[-1].extend(spans)
            else:
                result.append(spans)
    return result


def merge(spans: list[Span]) -> list[Span]:
    return [
        Span("".join(s.text for s in group), font, italic, script)
        for (font, italic, script), group in groupby(spans, lambda s: (s.font, s.italic, s.script))
    ]


def actual_size(size: float, span: Span) -> float:
    return round(size * 0.73, 2) if span.script else size


@lru_cache(maxsize=None)
def font_location(family: str, bold: bool, italic: bool) -> tuple[Path, int]:
    style = "Bold Italic" if bold and italic else "Bold" if bold else "Italic" if italic else "Regular"
    result = subprocess.check_output(
        ["fc-match", "-f", "%{file}\t%{index}\t%{family}", f"{family}:style={style}"], text=True,
    )
    path, index, names = result.split("\t")
    if family not in names.split(","):
        raise RuntimeError(f"Install {family} before building. Found {names}.")
    return Path(path), int(index)


@lru_cache(maxsize=None)
def measure_font(family: str, pixels: int, bold: bool, italic: bool) -> ImageFont.FreeTypeFont:
    path, index = font_location(family, bold, italic)
    return ImageFont.truetype(path, size=pixels, index=index)


def run_width(span: Span, size: float, bold: bool) -> float:
    font = measure_font(span.font, round(actual_size(size, span) * 8), bold, span.italic)
    return font.getlength(span.text) / (8 * 72)


@dataclass
class Text:
    lines: list[list[Span]]
    size: float
    leading: float
    color: str
    bold: bool = False

    @property
    def height(self) -> float:
        return (len(self.lines) * self.leading + 2) / 72

    @property
    def expected(self) -> str:
        return "".join(span.text for line in self.lines for span in line)


def fit(source: str, width: float, size: float, *, color: str = INK,
        bold: bool = False, line_factor: float = 1.31, width_factor: float = 0.941) -> Text:
    max_width = width * width_factor
    lines: list[list[Span]] = []
    line: list[Span] = []
    used = 0.0
    segments = chunks(source)
    for cluster in segments:
        advance = sum(run_width(s, size, bold) for s in merge(cluster))
        if used + advance > max_width and line and not "".join(s.text for s in cluster).isspace():
            lines.append(merge(line))
            line, used = [], 0
        if advance > max_width:
            raise ValueError(f"Text cannot fit at {size} pt: {source}")
        line.extend(cluster)
        used += advance
    if line:
        lines.append(merge(line))
    result = Text(lines, size, round(size * line_factor, 2), color, bold)
    assert result.expected == "".join(s.text for c in segments for s in c)
    return result


@dataclass(frozen=True)
class Rect:
    x: float
    y: float
    w: float
    h: float

    def emu(self) -> tuple[int, int, int, int]:
        return tuple(int(Inches(v)) for v in (self.x, self.y, self.w, self.h))


def element(tag: str, **attributes: str):
    xml = OxmlElement(tag)
    for key, value in attributes.items():
        xml.set(key, value)
    return xml


def put_run(paragraph, span: Span, text: Text) -> None:
    run = paragraph.add_run()
    run.text = span.text
    font = run.font
    font.name = span.font
    font.size = Pt(actual_size(text.size, span))
    font.bold = text.bold
    font.italic = span.italic
    font.color.rgb = RGBColor.from_string(text.color)
    run_properties = font._element
    run_properties.append(element("a:ea", typeface=YAHEI))
    run_properties.append(element("a:cs", typeface=span.font))
    if span.script:
        run_properties.set("baseline", "34000" if span.script > 0 else "-22000")


def write_frame(frame, text: Text, align: PP_ALIGN) -> None:
    frame.clear()
    frame.margin_left = frame.margin_right = frame.margin_top = frame.margin_bottom = Inches(0)
    frame.word_wrap = False
    frame.auto_size = MSO_AUTO_SIZE.NONE
    frame.vertical_anchor = MSO_ANCHOR.TOP
    paragraph = frame.paragraphs[0]
    paragraph.alignment = align
    paragraph.font.size = Pt(text.size)
    paragraph.line_spacing = Pt(text.leading)
    paragraph.space_before = paragraph.space_after = Pt(0)
    for index, line in enumerate(text.lines):
        if index:
            paragraph.add_line_break()
        for span in line:
            put_run(paragraph, span, text)


def formula_image(source: str, scratch: Path, name: str) -> bytes:
    if r",\qquad " in source:
        first, second = source.split(r",\qquad ", 1)
        source = r"\begin{aligned}&" + first + r",\\[2pt]&" + second + r"\end{aligned}"
    elif r"-p\min" in source:
        left, right = source.split(r"-p\min", 1)
        source = (
            r"\begin{aligned}&" + left.replace(r"\Bigl\{", r"\Biggl\{")
            + r"\\[-1pt]&\qquad -p\min" + right.replace(r"\Bigr\}", r"\Biggr\}")
            + r"\end{aligned}"
        )
    tex = (
        r"\documentclass[border=1pt]{standalone}" "\n"
        r"\usepackage{amsmath,amssymb,newtxtext,newtxmath}" "\n"
        r"\begin{document}\(\displaystyle " + source + r"\)\end{document}" "\n"
    )
    (scratch / f"{name}.tex").write_text(tex, encoding="utf-8")
    command = ["pdflatex", "-halt-on-error", "-interaction=nonstopmode", "-no-shell-escape", f"{name}.tex"]
    result = subprocess.run(command, cwd=scratch, capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    subprocess.run(
        ["pdftocairo", "-png", "-r", str(DPI), "-transp", "-singlefile", f"{name}.pdf", name],
        cwd=scratch, check=True, capture_output=True,
    )
    with Image.open(scratch / f"{name}.png") as image:
        alpha = image.getchannel("A").getbbox()
        assert alpha is not None, name
        left, top, right, bottom = alpha
        cropped = image.crop((max(0, left - 7), max(0, top - 7),
                              min(image.width, right + 7), min(image.height, bottom + 7)))
        with BytesIO() as output:
            cropped.save(output, format="PNG", dpi=(DPI, DPI))
            return output.getvalue()


@dataclass
class ExpectedShape:
    name: str
    bounds: Rect
    text: tuple[str, ...] = ()
    image_hash: str | None = None
    image_path: str | None = None


class Layout:
    def __init__(self, slide):
        self.slide = slide
        self.expected: list[ExpectedShape] = []
        self.slide.background.fill.solid()
        self.slide.background.fill.fore_color.rgb = RGBColor.from_string("FFFFFF")

    def put(self, name: str, text: Text, x: float, y: float, width: float,
            *, align: PP_ALIGN = PP_ALIGN.LEFT) -> float:
        rect = Rect(x, y, width, text.height)
        shape = self.slide.shapes.add_textbox(*rect.emu())
        shape.name = name
        write_frame(shape.text_frame, text, align)
        self.expected.append(ExpectedShape(name, rect, (text.expected,)))
        return y + rect.h

    def line(self, name: str, rect: Rect, color: str) -> None:
        shape = self.slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, *rect.emu())
        shape.name = name
        shape.fill.solid()
        shape.fill.fore_color.rgb = RGBColor.from_string(color)
        shape.line.fill.background()
        style = shape._element.find(qn("p:style"))
        if style is not None:
            shape._element.remove(style)
        self.expected.append(ExpectedShape(name, rect))

    def picture(self, name: str, content: bytes, frame: Rect, *, path: str | None = None) -> None:
        with Image.open(BytesIO(content)) as image:
            width, height = image.size
        scale = min(frame.w / width, frame.h / height)
        w, h = width * scale, height * scale
        rect = Rect(frame.x + (frame.w - w) / 2, frame.y + (frame.h - h) / 2, w, h)
        shape = self.slide.shapes.add_picture(BytesIO(content), *rect.emu())
        shape.name = name
        if path:
            shape._element.nvPicPr.cNvPr.set("descr", path)
        self.expected.append(ExpectedShape(name, rect, image_hash=sha256(content).hexdigest(), image_path=path))

    def table(self, rows: list[list[str]], x: float, y: float, widths: list[float], *,
              size: float, numeric: frozenset[int] = frozenset()) -> float:
        padding_x, padding_y = 0.08, 0.018
        formatted = [
            [fit(src, width - 2 * padding_x, size, color=NAVY if r == 0 else INK,
                 bold=r == 0, line_factor=1.24, width_factor=0.928)
             for src, width in zip(row, widths, strict=True)]
            for r, row in enumerate(rows)
        ]
        heights = [max(t.height for t in row) + 2 * padding_y for row in formatted]
        rect = Rect(x, y, sum(widths), sum(heights))
        shape = self.slide.shapes.add_table(len(rows), len(widths), *rect.emu())
        shape.name = "Academic table"
        table = shape.table
        table.first_row = table.horz_banding = False
        for column, width in zip(table.columns, widths, strict=True):
            column.width = Inches(width)
        for r, (row, height) in enumerate(zip(formatted, heights, strict=True)):
            table.rows[r].height = Inches(height)
            for c, text in enumerate(row):
                cell = table.cell(r, c)
                cell.fill.solid()
                cell.fill.fore_color.rgb = RGBColor.from_string("FFFFFF")
                write_frame(cell.text_frame, text, PP_ALIGN.RIGHT if c in numeric else PP_ALIGN.LEFT)
                cell.margin_left = cell.margin_right = Inches(padding_x)
                cell.margin_top = cell.margin_bottom = Inches(padding_y)
                cell.vertical_anchor = MSO_ANCHOR.MIDDLE
                properties = cell._tc.get_or_add_tcPr()
                # Cell borders keep each rule inside the table's single shape.
                for i, side in enumerate(("L", "R", "T", "B", "TlToBr", "BlToTr")):
                    stroke = element("a:ln" + side)
                    weight = (
                        1.55 if (side == "T" and r == 0) or (side == "B" and r == len(rows) - 1)
                        else 0.65 if (side == "B" and r == 0) or (side == "T" and r == 1)
                        else 0
                    )
                    if weight:
                        stroke.set("w", str(int(Pt(weight))))
                        fill = element("a:solidFill")
                        fill.append(element("a:srgbClr", val="000000"))
                        stroke.append(fill)
                    else:
                        stroke.append(element("a:noFill"))
                    properties.insert(i, stroke)
        actual = Rect(shape.left / 914400, shape.top / 914400,
                      shape.width / 914400, shape.height / 914400)
        self.expected.append(ExpectedShape(shape.name, actual, tuple(t.expected for row in formatted for t in row)))
        return y + actual.h

    def footer(self, number: int) -> None:
        self.line("Footer rule", Rect(MARGIN, 7.19, CONTENT_WIDTH, 0.012), RULE)
        width = 1.05
        self.put("Page number", fit(f"{number} / {PAGE_COUNT}", width, 12.5, color=GRAY),
                 WIDTH - MARGIN - width, 7.228, width, align=PP_ALIGN.RIGHT)


def do_header(layout: Layout, page: Page, claim: Section) -> float:
    layout.line("Title rule", Rect(MARGIN, 0.31, 0.62, 0.043), RED)
    for size in (24.0, 23.0, 22.0, 21.0):
        title = fit(page.title, CONTENT_WIDTH, size, color=NAVY, bold=True, line_factor=1.18)
        if len(title.lines) == 1:
            break
    end = layout.put("Title", title, MARGIN, 0.48, CONTENT_WIDTH)
    y = end + 0.13
    assert len(claim.text) == 1
    for size in (15.0, 14.5, 14.0, 13.5, 13.0, 12.5):
        text = fit(claim.text[0], CONTENT_WIDTH - 0.21, size, color=NAVY, line_factor=1.22)
        if len(text.lines) == 1:
            break
    assert len(title.lines) == len(text.lines) == 1, page.number
    layout.line("Judgment rule", Rect(MARGIN, y + 0.015, 0.04, text.height - 0.025), RED)
    return layout.put("Judgment", text, MARGIN + 0.21, y, CONTENT_WIDTH - 0.21) + 0.20


BLUE, GREEN, AMBER, PURPLE, SKY = "#0072B2", "#009E73", "#E69F00", "#7B3294", "#56B4E9"
COST_COLORS = ("#1F77B4", GREEN, "#" + RED, AMBER, PURPLE)
RESULTS = PROJECT / "result" / "01_storage_option_value"
INPUTS = PROJECT / "data" / "01_storage_option_value"


@lru_cache(maxsize=1)
def setup_art() -> None:
    for family in (TIMES, YAHEI):
        for bold in (False, True):
            font_manager.fontManager.addfont(font_location(family, bold, False)[0])
    matplotlib.rcParams.update({
        "font.family": [TIMES, YAHEI], "font.size": 13,
        "axes.edgecolor": "#" + GRAY, "axes.labelcolor": "#" + NAVY,
        "xtick.color": "#" + GRAY, "ytick.color": "#" + GRAY,
        "axes.spines.top": False, "axes.spines.right": False,
        "text.color": "#" + NAVY, "pdf.fonttype": 42, "mathtext.fontset": "stix",
    })


def art_canvas(width: float, height: float):
    setup_art()
    fig = Figure(figsize=(width, height), facecolor="white")
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set(xlim=(0, 100), ylim=(0, 100))
    ax.set_axis_off()
    return fig, ax


def art_png(fig: Figure, scratch: Path, name: str) -> bytes:
    pdf = scratch / (name + ".pdf")
    fig.savefig(pdf, format="pdf", facecolor="white")
    subprocess.run(
        ["pdftocairo", "-png", "-r", str(DPI), "-singlefile", str(pdf), str(pdf.with_suffix(""))],
        check=True, capture_output=True,
    )
    return pdf.with_suffix(".png").read_bytes()


def arrow(ax, start, end, color: str, *, width: float = 1.5, curve: float = 0, style: str = "-|>",
          linestyle: str = "-") -> None:
    ax.add_patch(FancyArrowPatch(start, end, arrowstyle=style, color=color, linewidth=width,
                                mutation_scale=14, connectionstyle=f"arc3,rad={curve}",
                                shrinkA=0, shrinkB=0, linestyle=linestyle))


def diagram_box(ax, x: float, y: float, w: float, h: float, text: str, color: str,
                *, size: float = 13, fill: str = "white", bold: bool = False) -> None:
    ax.add_patch(Rectangle((x, y), w, h, facecolor=fill, edgecolor=color, linewidth=1.1, zorder=3))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", color=color, fontsize=size,
            weight="bold" if bold else "normal", linespacing=1.35, zorder=4)


def gb_network():
    fig, ax = art_canvas(7.1, 5.35)
    grid = json.loads((INPUTS / "case_gb_transmission.json").read_text(encoding="utf-8"))
    blue, navy, red = BLUE, "#" + NAVY, "#" + RED
    x, levels = 47, (89, 72, 43, 27, 11)
    ax.axhspan(60, 98, color="#F3F8FC")
    ax.axhspan(2, 51, color="#FBF6EE")
    for a, b in zip(levels, levels[1:]):
        arrow(ax, (x, a - 4.0), (x, b + 4.0), navy)
    arrow(ax, (58, 69), (58, 30), navy, width=1.3, curve=-0.57)
    arrow(ax, (36, 70), (36, 45), blue, width=1.9, curve=0.65)
    arrow(ax, (58, 70), (58, 45), red, width=2.1, curve=-0.75, linestyle="--")
    for idx, (level, name) in enumerate(zip(levels, grid["buses"], strict=True)):
        color = blue if idx < 2 else navy
        diagram_box(ax, 35, level - 4, 24, 8, name, color, size=14, bold=True)
    ax.text(17.2, 89, "苏格兰风电", fontsize=14, weight="bold", color=blue, ha="center", va="center")
    ax.text(17.2, 79, "正输电费\n弃风受阻", fontsize=13, color=red, ha="center", va="center")
    ax.text(13.8, 61.8, "Western HVDC", fontsize=13, color=blue, ha="center", va="center")
    ax.text(45, 57.3, "6.7 GW B6\n交流断面", fontsize=13, color=navy, ha="right", va="center",
            bbox=dict(facecolor="white", edgecolor="none", pad=2.5))
    ax.text(67, 64.4, "新建 2 GW 海底直流\n逾 40 亿英镑\n5 年工期", fontsize=13, color=red,
            ha="left", va="center", linespacing=1.4)
    ax.text(75, 36, "英格兰负荷中心", fontsize=14, weight="bold", ha="left", va="center")
    ax.text(74, 19, "负输电费\n短时电池集聚", fontsize=13, color=red, ha="left", va="center")
    for yy in (26, 19, 12):
        ax.add_patch(Rectangle((69, yy - 1.4), 3.1, 2.8, facecolor="white", edgecolor=red, linewidth=1.1))
        ax.plot([72.1, 72.6], [yy, yy], color=red, lw=1)
    return fig


def planning_flow():
    fig, ax = art_canvas(7.1, 5.35)
    navy, red = "#" + NAVY, "#" + RED
    ax.text(1.5, 84.5, "输入层", weight="bold", fontsize=15, va="center")
    ax.text(1.5, 52, "模型层", weight="bold", fontsize=15, va="center")
    ax.text(1.5, 16, "评估层", weight="bold", fontsize=15, va="center")
    diagram_box(ax, 19, 70, 28, 25, "", BLUE, fill="#F3F8FC")
    diagram_box(ax, 50, 70, 48, 25, "", BLUE, fill="#F3F8FC")
    ax.text(33, 90.5, "四类多日周期气象块", ha="center", weight="bold", fontsize=13.0)
    ax.text(74, 90.5, "非等长工期场景树", ha="center", weight="bold", fontsize=13.0)
    x = np.linspace(0, 1, 80)
    for i, color in enumerate((BLUE, GREEN, AMBER, red)):
        ax.plot(22 + 22 * x, 74 + 3.6 * i + 1.25 * np.sin(2 * np.pi * x * 2 + i), color=color, lw=1.2, zorder=4)
    stage_x = (54, 60, 69, 81, 94)
    for j in range(4):
        ypos = 74.8 + j * 3.1
        ax.plot(stage_x, [79.5, 79.5, ypos, ypos, ypos], "-o",
                color=(BLUE, GREEN, AMBER, red)[j], linewidth=1.35, markersize=2.8, zorder=4)
    for xx, year in zip(stage_x, (0, 2, 5, 10, 15), strict=True):
        ax.text(xx, 71.1, str(year) + (" 年" if year == 15 else ""), ha="center", va="bottom", fontsize=11.5, zorder=4)
    for xx in (33, 74):
        arrow(ax, (xx, 69.5), (xx, 62.8), BLUE)
    diagram_box(ax, 19, 41.5, 79, 20, "", navy, fill="#F4F6FA")
    for xx, text in zip((31, 58, 84), ("等额年化\n资本计费", "80% 健康度\n分批次补芯", "紧大 M\n交直流潮流"), strict=True):
        ax.text(xx, 52.1, text, ha="center", va="center", fontsize=13.5, weight="bold", zorder=4)
    for xx in (44, 71):
        ax.plot([xx, xx], [45.5, 57.5], color="#BCCADB", linewidth=0.8, zorder=4)
    ax.plot([58.5, 58.5], [41.5, 34.2], color=navy)
    ax.plot([31, 85], [34.2, 34.2], color=navy)
    for xx, color in zip((31, 58.5, 85), (red, AMBER, GREEN), strict=True):
        arrow(ax, (xx, 34.2), (xx, 27.6), color)
    for xx, label, color in (
        (19, "集中协同最优", red), (46.5, "纯商业 M1", "#A76D00"),
        (73, "Gate 2 加\n8 h 保底 M2", GREEN),
    ):
        diagram_box(ax, xx, 10, 24, 16.6, label, color, size=13.5, bold=True)
    ax.text(58.5, 4.4, "系统总成本", ha="center", va="center", fontsize=13)
    return fig


def crossover():
    fig, timeline = art_canvas(7.1, 5.35)
    navy, red = "#" + NAVY, "#" + RED
    lines = [Line2D([], [], color=BLUE, lw=2, ls="--", label="锂电池"),
             Line2D([], [], color=red, lw=2, label=r"$\rho_{\mathrm{deg}}=0.25$"),
             Line2D([], [], color=GREEN, lw=2, label="长时储能")]
    fig.legend(handles=lines, loc="upper center", bbox_to_anchor=(0.53, 0.988),
               ncols=3, frameon=False, fontsize=13, columnspacing=1.0, handlelength=1.6)
    timeline.text(0.8, 58.4, "单位功率年化成本", rotation=90, va="center", fontsize=13)
    t = np.linspace(0, 5.1, 100)
    for index, (title, before, after) in enumerate((("送端消纳", 3.79, 2.95), ("受端保供", 3.57, 2.75))):
        ax = fig.add_axes([0.08 + 0.465 * index, 0.325, 0.405, 0.507])
        # Normalize the power-cost intercept gap to one. Solve the energy slopes
        # from the supplied crossings and the 25% multiplier on the battery slope.
        battery_slope = (1 / after - 1 / before) / 0.25
        ldes_slope = battery_slope - 1 / before
        ax.plot(t, battery_slope * t, "--", color=BLUE, lw=2)
        ax.plot(t, battery_slope * 1.25 * t, color=red, lw=2)
        ax.plot(t, 1 + ldes_slope * t, color=GREEN, lw=2)
        ax.set(xlim=(0, 5.1), ylim=(0, 2.27), yticks=[], xticks=[0, 1, 2, 3, 4, 5])
        ax.set_title(title, color=navy, fontweight="bold", fontsize=15, pad=8)
        ax.tick_params(length=3)
        for xx, color in ((before, BLUE), (after, red)):
            yy = 1 + ldes_slope * xx
            ax.vlines(xx, 0, yy, color=color, lw=0.85, linestyles=":")
            ax.plot(xx, yy, "o", mfc="white", mec=color, mew=1.8, ms=6, zorder=4)
        arrow(ax, (before, 0.43), (after, 0.43), red)
        ax.text(before + 0.14, 0.52, f"{before:.2f} h", color=BLUE, ha="left", fontsize=12.5)
        ax.text(after - 0.10, 0.19, f"{after:.2f} h", color=red, ha="right", fontsize=12.5)
    timeline.text(52, 23.3, "连续受阻时长  h", ha="center", va="center", fontsize=13)
    timeline.add_patch(Rectangle((21, 9), 64, 7.8, facecolor="#E6F3FA", edgecolor=BLUE, linewidth=1.1))
    timeline.text(53, 12.9, "5 年工期", ha="center", va="center", color=BLUE, weight="bold", fontsize=13.5)
    timeline.text(21, 4.7, "开工建线", ha="center", va="center", fontsize=12.5)
    timeline.text(85, 4.7, "线路投运", ha="center", va="center", fontsize=12.5)
    return fig


def read_result(case: str, name: str) -> list[dict[str, str]]:
    with (RESULTS / case / name).open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream))


def ring_and_ptdf():
    fig, ring = art_canvas(7.1, 5.35)
    navy, red = "#" + NAVY, "#" + RED
    ring.text(0.9, 94.8, "枢纽母线放电", fontweight="bold", fontsize=15)
    coordinates = {1: (11, 79), 2: (33, 87), 3: (67, 87), 4: (89, 79), 5: (73, 62), 6: (27, 62)}
    for a, b in ((1, 2), (3, 4), (4, 5), (5, 6), (6, 1)):
        ring.plot(*zip(coordinates[a], coordinates[b]), color=navy, lw=1.45)
    arrow(ring, (35, 87), (64.8, 87), red, width=2.75)
    ring.text(50, 90.5, "重载支路 2 → 3", ha="center", color=red, fontsize=12.5)
    for curve in (0.13, 0.21):
        arrow(ring, (34, 86), (87, 78), BLUE, width=1.05, curve=curve, linestyle="--", style="-")
    ring.text(57, 67.0, "新建 2 → 4 双回线", ha="center", color=BLUE, fontsize=12.5)
    arrow(ring, (67, 97.0), (67, 90.1), GREEN, width=2)
    ring.text(71, 96, "本地电压相角 ↑", va="center", color=GREEN, fontsize=12.5)
    for n, (x, y) in coordinates.items():
        color = GREEN if n == 3 else navy
        ring.scatter(x, y, s=242, facecolor="white", edgecolor=color, lw=1.55, zorder=4)
        ring.text(x, y, str(n), ha="center", va="center", fontsize=12.5, weight="bold", color=color, zorder=5)
    rows = sorted(
        (r for r in read_result("case6bus_meshed", "ptdf.csv") if r["NewAcCircuits"] == r["Branch"] == "2"),
        key=lambda r: int(r["Bus"]),
    )
    assert [int(r["Bus"]) for r in rows] == list(range(1, 7))
    before, after = (np.array([abs(float(r[col])) for r in rows]) for col in ("PTDFBefore", "PTDFAfter"))
    ax = fig.add_axes([0.095, 0.09, 0.875, 0.409])
    x = np.arange(6)
    ax.bar(x - 0.18, before, 0.32, color=BLUE, label="新建前")
    ax.bar(x + 0.18, after, 0.32, color=GREEN, label="新建后")
    ax.set(ylim=(0, 0.83), yticks=[0, 0.2, 0.4, 0.6, 0.8], xticks=x,
           xticklabels=[r["Bus"] + " " + r["BusName"] for r in rows])
    ax.tick_params(axis="x", labelsize=11.5, length=3)
    ax.set_ylabel(r"$|\varphi_{2,k}|$", fontsize=15)
    ax.legend(loc="upper left", frameon=False, fontsize=12.5, ncols=2, handlelength=1.0, columnspacing=0.9)
    for i in (2, 3):
        for delta, series, color in ((-0.18, before, BLUE), (0.18, after, GREEN)):
            ax.text(i + delta, series[i] + 0.027, f"{series[i]:.2f}",
                    ha="center", va="bottom", color=color, fontsize=11.5)
    return fig


def cost_increments():
    fig, label = art_canvas(5.9, 4.25)
    navy, red = "#" + NAVY, "#" + RED
    records = {r["Method"]: r for r in read_result("case_gb_transmission", "costs.csv")
               if float(r["Parameter"]) == 1}
    keys = ("neglect_degradation", "market_m2_regulated", "market_m1_merchant", "stoch_no_ess")
    columns = ("CapitalMillionGBP", "FuelMillionGBP", "UnservedMillionGBP",
               "ThroughputMillionGBP", "AugmentationMillionGBP")
    labels = ("资本与固定运维", "常规发电燃料", "切负荷", "充放电运维", "电芯补装")
    central = records["proposed"]
    values = np.array([[float(records[k][c]) - float(central[c]) for k in keys] for c in columns])
    totals = np.array([float(records[k]["TotalMillionGBP"]) - float(central["TotalMillionGBP"]) for k in keys])
    assert np.allclose(values.sum(axis=0), totals, atol=1e-6, rtol=0)
    assert [f"{t:+.1f}" for t in totals] == ["+55.1", "+1738.0", "+2817.8", "+4281.4"]
    label.text(51, 96.8, "各方案相对集中最优方案的分项成本增量对比图", ha="center", va="center",
               weight="bold", fontsize=13.6)
    ax = fig.add_axes([0.158, 0.135, 0.81, 0.64])
    pos = np.zeros(len(keys))
    neg = np.zeros(len(keys))
    x = np.arange(len(keys))
    for name, row, color in zip(labels, values, COST_COLORS, strict=True):
        ax.bar(x, row, width=0.62, bottom=np.where(row < 0, neg, pos),
               color=color, linewidth=0.35, edgecolor="white", label=name)
        pos += np.maximum(0, row)
        neg += np.minimum(0, row)
    ax.axhline(0, color=navy, lw=0.65, zorder=3)
    ax.scatter(x, totals, marker="D", color=navy, edgecolor="white", s=34, linewidth=0.65, zorder=4)
    for xx, yy, outer in zip(x, totals, pos, strict=True):
        ax.annotate(f"{yy:+.1f}", (xx, yy), (xx, outer + 420), ha="center", va="bottom",
                    color=red, fontsize=12.75, weight="bold",
                    arrowprops=dict(arrowstyle="-", lw=0.55, color=navy, shrinkA=2, shrinkB=4))
    ax.set(ylim=(-3320, 8280), xlim=(-0.55, 3.55), yticks=range(-2000, 8001, 2000),
           xticks=x, xticklabels=("忽略退化", "监管修正 M2", "商业选址 M1", "无储能随机规划"))
    ax.tick_params(axis="x", labelsize=11.0, length=0, pad=8)
    ax.tick_params(axis="y", labelsize=11.5, length=3)
    ax.set_ylabel("成本增量  百万英镑", fontsize=12.5)
    handles, legend_labels = ax.get_legend_handles_labels()
    handles.append(Line2D([], [], marker="D", color=navy, linestyle="none", markersize=5))
    legend_labels.append("总成本")
    fig.legend(handles, legend_labels, loc="upper center", bbox_to_anchor=(0.562, 0.926),
               ncols=3, fontsize=10.7, frameon=False, columnspacing=1.05, handlelength=1.15)
    return fig


def horizontal_cards(layout: Layout, sections: list[Section], y: float, *, size: float) -> float:
    gap = 0.24
    width = (CONTENT_WIDTH - 2 * gap) / 3
    end = y
    for i, section in enumerate(sections):
        x = MARGIN + i * (width + gap)
        layout.line(f"Card {i + 1} rule", Rect(x, y, width, 0.022), RED if i == 0 else NAVY)
        heading = fit(card_title(section), width, 16.5, bold=True, color=NAVY, line_factor=1.16)
        start = layout.put(f"Card {i + 1} heading", heading, x, y + 0.11, width) + 0.038
        body, = section.text
        end = max(end, layout.put(f"Card {i + 1} body", fit(body, width, size, line_factor=1.24),
                                  x, start, width))
    return end


def card_title(section: Section) -> str:
    return re.sub(r"^(?:分栏卡片|要点|卡片)[一二三] ", "", section.label)


def vertical_cards(layout: Layout, sections: list[Section], rect: Rect, scratch: Path, page: int) -> float:
    x = rect.x + 0.16
    width = rect.w - 0.16
    cards = []
    for i, section in enumerate(sections, 1):
        heading = fit(card_title(section), width, 16.5, color=NAVY, bold=True, line_factor=1.16)
        body, = section.text
        text = fit(body, width, 14.5 if section.formula else 15.0, line_factor=1.28, width_factor=0.875)
        formula = None
        if section.formula:
            content = formula_image(section.formula, scratch, f"slide{page}_formula{i}")
            with Image.open(BytesIO(content)) as image:
                iw, ih = image.size
            w = min(width, 1.42 * iw / DPI)
            formula = content, w, w * ih / iw
        height = heading.height + 0.047 + text.height
        if formula:
            height += 0.078 + formula[2]
        cards.append((heading, text, formula, height))
    space = rect.h - sum(h for _, _, _, h in cards)
    assert space >= 0.18, (page, "Card content exceeds column", space)
    gap = min(0.42, space / 2)
    y = rect.y + (space - 2 * gap) / 2
    for i, (heading, text, formula, height) in enumerate(cards, 1):
        layout.line(f"Card {i} rule", Rect(rect.x, y + 0.01, 0.031, height - 0.02), RED if i == 1 else NAVY)
        y = layout.put(f"Card {i} heading", heading, x, y, width) + 0.047
        y = layout.put(f"Card {i} body", text, x, y, width)
        if formula:
            content, w, h = formula
            y += 0.078
            layout.picture(f"Card {i} formula", content, Rect(x, y, w, h))
            y += h
        y += gap
    return y - gap


def place_file(layout: Layout, path: str, rect: Rect) -> None:
    source = PROJECT / path
    layout.picture(source.name, source.read_bytes(), rect, path=path)


def cover(layout: Layout, page: Page) -> None:
    title, subtitle, *panels = page.sections
    layout.line("Title rule", Rect(MARGIN, 0.57, 0.82, 0.046), RED)
    layout.put("Section title", fit(page.title, 9, 15.0, bold=True, color=RED), MARGIN, 0.82, 9)
    main, = title.text
    english, = subtitle.text
    y = layout.put("Title", fit(main, CONTENT_WIDTH - 0.34, 33.5, color=NAVY, bold=True, line_factor=1.22),
                   MARGIN, 1.48, CONTENT_WIDTH - 0.34)
    layout.put("Subtitle", fit(english, 10.8, 19.0, color=GRAY, line_factor=1.25),
               MARGIN, y + 0.22, 10.8)
    horizontal_cards(layout, panels, 4.78, size=15.0)


def draw_page(slide, page: Page, scratch: Path) -> Layout:
    layout = Layout(slide)
    number = page.number
    if number == 1:
        cover(layout, page)
        layout.footer(number)
        return layout

    claim, *sections = page.sections
    start = do_header(layout, page, claim)
    if 2 <= number <= 6:
        exhibit, *points = sections
        left_width = CONTENT_WIDTH * 0.60
        x = MARGIN + CONTENT_WIDTH * 0.62
        width = CONTENT_WIDTH * 0.38
        if number < 6:
            figure = {2: gb_network, 3: planning_flow, 4: crossover, 5: ring_and_ptdf}[number]()
            content = art_png(figure, scratch, f"slide{number}_exhibit")
            layout.picture("Mechanism diagram", content, Rect(MARGIN, start, left_width, BODY_END - start))
            end = vertical_cards(layout, points, Rect(x, start, width, BODY_END - start), scratch, number)
        else:
            path, = exhibit.images
            table_y = 5.77
            place_file(layout, path, Rect(MARGIN, start, left_width, table_y - start - 0.16))
            vertical_cards(layout, points, Rect(x, start, width, table_y - start - 0.21), scratch, number)
            end = layout.table(page.table, MARGIN, table_y, [1.94, 2.42, 2.62, 2.6, CONTENT_WIDTH - 9.58],
                               size=11.5, numeric=frozenset({1, 2, 3, 4}))
    elif number in (7, 8):
        exhibit, *points = sections
        height = 4.23
        gap = 0.20
        width = (CONTENT_WIDTH - gap) / 2
        left = Rect(MARGIN, start, width, height)
        right = Rect(MARGIN + width + gap, start, width, height)
        if number == 7:
            for path, rect in zip(exhibit.images, (left, right), strict=True):
                place_file(layout, path, rect)
        else:
            path, = exhibit.images
            layout.picture("Incremental system costs", art_png(cost_increments(), scratch, "slide8_costs"), left)
            place_file(layout, path, right)
        end = horizontal_cards(layout, points, start + height + 0.10, size=14.0)
    elif number == 9:
        *points, steps = sections
        end = horizontal_cards(layout, points, start + 0.82, size=15.0)
        assert end < 5.22, end
        y = layout.put("Next steps heading", fit(steps.label, CONTENT_WIDTH, 16.5, bold=True, color=NAVY),
                       MARGIN, 5.30, CONTENT_WIDTH) + 0.08
        for i, source in enumerate(steps.text, 1):
            layout.line(f"Step {i} rule", Rect(MARGIN, y, 0.036, 0.30), RED if i == 1 else NAVY)
            y = layout.put(f"Step {i}", fit(source, CONTENT_WIDTH - 0.18, 15.0),
                           MARGIN + 0.18, y, CONTENT_WIDTH - 0.18) + 0.18
        end = y
    else:
        raise ValueError(f"No layout for page {number}")
    assert end <= BODY_END, (number, end)
    layout.footer(number)
    return layout


def condensed(value: str) -> str:
    return re.sub(r"\s+", "", value)


def check_deck(path: Path, plans: list[Layout]) -> None:
    deck = Presentation(path)
    assert (deck.slide_width, deck.slide_height) == (Inches(WIDTH), Inches(HEIGHT))
    assert len(deck.slides) == len(plans) == PAGE_COUNT
    for number, (slide, plan) in enumerate(zip(deck.slides, plans, strict=True), 1):
        assert slide.background.fill.fore_color.rgb == RGBColor(255, 255, 255)
        boxes = []
        for shape, expected in zip(slide.shapes, plan.expected, strict=True):
            x, y, w, h = shape.left, shape.top, shape.width, shape.height
            assert shape.name == expected.name
            assert min(x, y, w, h) >= 0 and x + w <= deck.slide_width and y + h <= deck.slide_height, (
                number, shape.name, x, y, w, h,
            )
            assert max(abs(a - b) for a, b in zip((x, y, w, h), expected.bounds.emu())) <= 2
            boxes.append((shape.name, x, y, x + w, y + h))
            if shape.has_table:
                frames = [cell.text_frame for row in shape.table.rows for cell in row.cells]
            else:
                frames = [shape.text_frame] if shape.has_text_frame and expected.text else []
            extracted = tuple(frame.text for frame in frames)
            assert tuple(map(condensed, extracted)) == tuple(map(condensed, expected.text)), (number, shape.name)
            for frame in frames:
                assert not FORBIDDEN.search(frame.text), (number, frame.text)
                floor = 11 if shape.has_table else 12.5
                for paragraph in frame.paragraphs:
                    assert paragraph.font.size >= Pt(floor)
                    for run in paragraph.runs:
                        if run.text and run._r.get_or_add_rPr().get("baseline") is None:
                            assert run.font.size >= Pt(floor)
            if expected.image_hash:
                assert sha256(shape.image.blob).hexdigest() == expected.image_hash
                assert not any((shape.crop_left, shape.crop_right, shape.crop_top, shape.crop_bottom))
                iw, ih = shape.image.size
                assert abs(w * ih - h * iw) <= max(iw, ih) * 2
                if expected.image_path:
                    assert shape._element.nvPicPr.cNvPr.get("descr") == expected.image_path
        for first, second in combinations(boxes, 2):
            a, ax, ay, ar, ab = first
            b, bx, by, br, bb = second
            assert min(ar, br) <= max(ax, bx) or min(ab, bb) <= max(ay, by), (number, a, b)
        print(f"Page {number:2d}: {len(boxes):2d} shapes, source text and geometry verified")


def verify_render(deck: Path, plans: list[Layout], scratch: Path, preview: Path) -> None:
    import fitz

    office = shutil.which("soffice")
    if office is None:
        raise RuntimeError("LibreOffice's soffice is required for --render.")
    profile = (scratch / "office-profile").as_uri()
    font_dirs = {font_location(f, bold, italic)[0].parent
                 for f, bold, italic in ((YAHEI, False, False), (YAHEI, True, False),
                                          (TIMES, False, False), (TIMES, True, False),
                                          (TIMES, False, True), (MATH, False, False))}
    font_config = scratch / "fonts.conf"
    font_config.write_text(
        '<?xml version="1.0"?><fontconfig>'
        + "".join(f"<dir>{escape(str(d))}</dir>" for d in sorted(font_dirs))
        + f"<cachedir>{escape(str(scratch / 'font-cache'))}</cachedir></fontconfig>",
        encoding="utf-8",
    )
    result = subprocess.run(
        [office, f"-env:UserInstallation={profile}", "--headless", "--convert-to", "pdf",
         "--outdir", str(scratch), str(deck)], check=True, capture_output=True, text=True, timeout=100,
        env={**os.environ, "FONTCONFIG_FILE": str(font_config)},
    )
    pdf_path = scratch / (deck.stem + ".pdf")
    if not pdf_path.exists():
        raise RuntimeError(result.stdout + result.stderr)
    preview.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(pdf_path, preview / "preview.pdf")
    with fitz.open(pdf_path) as pdf:
        assert len(pdf) == len(plans)
        for i, (sheet, plan) in enumerate(zip(pdf, plans, strict=True), 1):
            fonts = [re.sub(r"[^a-z]", "", font[3].lower()) for font in sheet.get_fonts()]
            for family in ("microsoftyahei", "timesnewroman"):
                assert any(family in name for name in fonts), (i, "Preview font missing", family)
            expected = Counter(condensed("".join(t for s in plan.expected for t in s.text)))
            visible = Counter(condensed(sheet.get_text()))
            assert not expected - visible and not visible - expected, (
                i, "PDF text mismatch", expected - visible, visible - expected,
            )
            frames = [(s, Counter()) for s in plan.expected if s.text]
            for block in sheet.get_text("rawdict", flags=fitz.TEXTFLAGS_RAWDICT & ~fitz.TEXT_PRESERVE_IMAGES)["blocks"]:
                for line in block["lines"]:
                    for span in line["spans"]:
                        for char in span["chars"]:
                            value = char["c"]
                            if value.isspace():
                                continue
                            x0, y0, x1, y1 = char["bbox"]
                            assert 0 <= x0 <= x1 <= sheet.rect.width and 0 <= y0 < y1 <= sheet.rect.height, i
                            x, y = (x0 + x1) / 144, (y0 + y1) / 144
                            hits = [counts for shape, counts in frames
                                    if shape.bounds.x <= x <= shape.bounds.x + shape.bounds.w
                                    and shape.bounds.y <= y <= shape.bounds.y + shape.bounds.h]
                            assert len(hits) == 1, (i, "Rendered glyph outside its shape", value, x, y)
                            hits[0][value] += 1
            for shape, counts in frames:
                expected = Counter(condensed("".join(shape.text)))
                assert counts == expected, (i, shape.name, expected - counts, counts - expected)
            sheet.get_pixmap(matrix=fitz.Matrix(1.6, 1.6), alpha=False).save(preview / f"page-{i}.png")
            print(f"Page {i:2d}: rendered text verified")


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check", action="store_true", help="Check the existing PPTX without replacing it.")
    cli.add_argument("--render", action="store_true", help="Validate a temporary LibreOffice PDF export.")
    cli.add_argument("--preview-dir", type=Path, help="Save rendered PDF and PNG previews to this directory.")
    options = cli.parse_args()
    if options.preview_dir and not options.render:
        cli.error("--preview-dir requires --render")
    with TemporaryDirectory(prefix="ess-option-value-slides-") as temporary:
        scratch = Path(temporary)
        deck = Presentation()
        deck.slide_width = Inches(WIDTH)
        deck.slide_height = Inches(HEIGHT)
        deck.core_properties.title = "EssOptionValue"
        plans = [draw_page(deck.slides.add_slide(deck.slide_layouts[6]), page, scratch)
                 for page in read_pages()]
        candidate = OUTPUT if options.check else scratch / OUTPUT.name
        if not options.check:
            deck.save(candidate)
        check_deck(candidate, plans)
        if options.render:
            verify_render(candidate, plans, scratch, options.preview_dir or scratch / "preview")
        if not options.check:
            shutil.copyfile(candidate, OUTPUT)
        print(OUTPUT)


if __name__ == "__main__":
    main()
