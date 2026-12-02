#!/usr/bin/env python3
"""Build and verify a PowerPoint from the approved Markdown and its linked figures.

Requires python-pptx, Pillow, fontconfig, pdfLaTeX (standalone and newtx),
and pdftocairo. Use --render for a LibreOffice and PyMuPDF preview check.
"""
from __future__ import annotations

import argparse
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
        else:
            raise ValueError(f"Unexpected line on page {current.number}: {line}")
    assert [p.number for p in pages] == list(range(1, 11))
    assert [(p.number, len(p.table), len(p.table[0])) for p in pages if p.table] == [
        (3, 5, 4), (7, 5, 5), (9, 6, 6),
    ]
    assert [sum(s.formula is not None for s in p.sections) for p in pages] == [
        0, 0, 0, 0, 3, 3, 0, 0, 0, 0,
    ]
    assert [sum(len(s.images) for s in p.sections) for p in pages] == [
        0, 0, 0, 0, 0, 0, 1, 2, 2, 0,
    ]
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
        self.put("Page number", fit(f"{number} / 10", width, 12.5, color=GRAY),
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
    text = fit(claim.text[0], CONTENT_WIDTH - 0.21, 15.0, color=NAVY, line_factor=1.30)
    layout.line("Judgment rule", Rect(MARGIN, y + 0.015, 0.04, text.height - 0.025), RED)
    return layout.put("Judgment", text, MARGIN + 0.21, y, CONTENT_WIDTH - 0.21) + 0.20


def paragraphs(layout: Layout, section: Section, x: float, y: float, width: float, *,
               size: float = 13.5, gap: float = 0.047, label_size: float = 15.0) -> float:
    y = layout.put(section.label + " heading", fit(section.label, width, label_size, color=NAVY, bold=True),
                   x, y, width) + 0.048
    for index, source in enumerate(section.text, 1):
        y = layout.put(f"{section.label} body {index}", fit(source, width, size), x, y, width) + gap
    return y - gap


def cards(layout: Layout, sections: list[Section], y: float, bottom: float, scratch: Path,
          page: int, *, size: float) -> float:
    items = []
    x = MARGIN + 0.19
    width = CONTENT_WIDTH - 0.19
    for index, section in enumerate(sections, 1):
        title = fit(section.label, width, 16.0, color=NAVY, bold=True)
        body, = section.text
        text = fit(body, width, size)
        formula = None
        if section.formula:
            content = formula_image(section.formula, scratch, f"slide{page}_formula{index}")
            with Image.open(BytesIO(content)) as image:
                pixels_w, pixels_h = image.size
            w = min(width, pixels_w * 1.46 / DPI)
            formula = content, w, w * pixels_h / pixels_w
        height = title.height + 0.045 + text.height
        if formula:
            height += 0.078 + formula[2]
        items.append((title, text, formula, height))
    slack = bottom - y - sum(h for _, _, _, h in items)
    gap = min(0.41, slack / max(1, len(items) - 1))
    if gap < 0.12:
        raise ValueError(f"Page {page} cards need more space ({gap:.3f} in gap)")
    for index, (title, body, formula, height) in enumerate(items, 1):
        layout.line(f"Card {index} rule", Rect(MARGIN, y + 0.015, 0.034, height - 0.03),
                    RED if index == 1 else NAVY)
        y = layout.put(f"Card {index} heading", title, x, y, width) + 0.045
        y = layout.put(f"Card {index} body", body, x, y, width)
        if formula:
            content, w, h = formula
            y += 0.078
            layout.picture(f"Card {index} formula", content, Rect(x, y, w, h))
            y += h
        y += gap
    return y - gap


def add_figures(layout: Layout, section: Section, y: float, height: float) -> None:
    n = len(section.images)
    gap = 0.19 if n == 2 else 0
    width = (CONTENT_WIDTH - gap * (n - 1)) / n
    for index, image_path in enumerate(section.images):
        path = PROJECT / image_path
        layout.picture(path.name, path.read_bytes(), Rect(MARGIN + index * (width + gap), y, width, height),
                       path=image_path)


def cover(layout: Layout, page: Page) -> None:
    title, subtitle, *panels = page.sections
    layout.line("Title rule", Rect(MARGIN, 0.50, 0.78, 0.046), RED)
    layout.put("Section title", fit(page.title, 9, 15.0, bold=True, color=RED), MARGIN, 0.70, 9)
    y = layout.put("Title", fit(title.text[0], CONTENT_WIDTH, 35, color=NAVY, bold=True, line_factor=1.20),
                   MARGIN, 1.31, CONTENT_WIDTH)
    layout.put("Subtitle", fit(subtitle.text[0], 10.95, 19.0, color=GRAY, line_factor=1.25),
               MARGIN, y + 0.14, 10.95)
    x = MARGIN
    for panel, width in zip(panels, [3.86, 4.45, CONTENT_WIDTH - 3.86 - 4.45 - 0.56], strict=True):
        layout.line(panel.label + " rule", Rect(x, 4.13, width, 0.026), NAVY)
        paragraphs(layout, panel, x, 4.34, width, size=15.0, label_size=15.0)
        x += width + 0.28


def draw_page(slide, page: Page, scratch: Path) -> Layout:
    layout = Layout(slide)
    if page.number == 1:
        cover(layout, page)
        layout.footer(page.number)
        return layout

    claim, *sections = page.sections
    start = do_header(layout, page, claim)
    if page.number in (2, 4, 5, 6, 10):
        body_sizes = {2: 16.5, 4: 15.5, 5: 14.5, 6: 14.5, 10: 15.5}
        bottom = 5.95 if page.number == 10 else 7.08
        end = cards(layout, sections[:3], start + 0.09, bottom, scratch, page.number,
                    size=body_sizes[page.number])
        if page.number == 10:
            assert len(sections) == 4
            end = paragraphs(layout, sections[3], MARGIN, end + 0.19, CONTENT_WIDTH, size=13.5)
    elif page.number == 3:
        widths = [2.58, 3.11, 3.12, CONTENT_WIDTH - 2.58 - 3.11 - 3.12]
        y = layout.table(page.table, MARGIN, start + 0.015, widths, size=12.0)
        end = paragraphs(layout, sections[0], MARGIN, y + 0.16, CONTENT_WIDTH, size=13.5)
    elif page.number == 7:
        figures, findings = sections
        left_width = 7.72
        y = paragraphs(layout, findings, MARGIN, start + 0.08, left_width, size=13.5, gap=0.105)
        end = layout.table(page.table, MARGIN, y + 0.20,
                           [1.16, 1.68, 1.61, 1.59, left_width - 1.16 - 1.68 - 1.61 - 1.59],
                           size=11.25, numeric=frozenset({1, 2, 3, 4}))
        path, = figures.images
        figure_width = CONTENT_WIDTH - left_width - 0.22
        layout.picture(Path(path).name, (PROJECT / path).read_bytes(),
                       Rect(MARGIN + left_width + 0.22, start + 0.12, figure_width, 4.72), path=path)
    elif page.number == 8:
        figures, findings = sections
        figure_height = 3.17
        add_figures(layout, figures, start, figure_height)
        end = paragraphs(layout, findings, MARGIN, start + figure_height + 0.13, CONTENT_WIDTH,
                         size=13.0, gap=0.062)
    elif page.number == 9:
        figures, conclusion = sections
        figure_height = 2.31
        add_figures(layout, figures, start - 0.045, figure_height)
        widths = [1.55, 1.69, 1.57, 1.39, 1.26]
        widths.append(CONTENT_WIDTH - sum(widths))
        y = layout.table(page.table, MARGIN, start + figure_height, widths, size=11.5,
                         numeric=frozenset({1, 2, 3, 4}))
        end = paragraphs(layout, conclusion, MARGIN, y + 0.12, CONTENT_WIDTH, size=12.5, label_size=14)
    else:
        raise ValueError(f"No layout for page {page.number}")
    if end > BODY_END:
        raise ValueError(f"Page {page.number} body ends at {end:.3f} in")
    layout.footer(page.number)
    return layout


def condensed(value: str) -> str:
    return re.sub(r"\s+", "", value)


def check_deck(path: Path, plans: list[Layout]) -> None:
    deck = Presentation(path)
    assert (deck.slide_width, deck.slide_height) == (Inches(WIDTH), Inches(HEIGHT))
    assert len(deck.slides) == len(plans) == 10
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


def verify_render(deck: Path, plans: list[Layout], scratch: Path) -> None:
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
            print(f"Page {i:2d}: rendered text verified")


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check", action="store_true", help="Check the existing PPTX without replacing it.")
    cli.add_argument("--render", action="store_true", help="Validate a temporary LibreOffice PDF export.")
    options = cli.parse_args()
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
            verify_render(candidate, plans, scratch)
        if not options.check:
            shutil.copyfile(candidate, OUTPUT)
        print(OUTPUT)


if __name__ == "__main__":
    main()
