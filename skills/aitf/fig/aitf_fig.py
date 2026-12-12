#!/usr/bin/env python3
"""Draw the aitf-fig blocks of a Markdown document as journal figures, on this computer.

    python3 aitf_fig.py <document>

Block n of <dir>/<name>.md becomes <dir>/figures/<name>-<n>.pdf and .svg (vector, the text stays text) and .png
(a 300 dpi preview). Sizes follow Nature's artwork guide: 40 to 183 mm wide, Arial or Helvetica, text 5 to 7 pt,
panel letters 8 pt bold; math sub- and superscripts are 0.7 times their text. One line per figure and finding: ok,
FAILED (with the line of the block) or check. Exit 1 if a block failed. The block format is in brief.md next to this
file. Icons (icon=<name>) come from icons.json next to this file: Material Symbols (Apache-2.0) and Health Icons
(CC0), with their license files. Nothing is sent anywhere.
"""
import difflib
import functools
import json
import math
import os
import re
import sys
import warnings

import matplotlib

matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
from matplotlib import font_manager, rcParams  # noqa: E402
from matplotlib.mathtext import MathTextParser  # noqa: E402
from matplotlib.path import Path  # noqa: E402
from matplotlib.patches import Circle, FancyArrowPatch, FancyBboxPatch, PathPatch, Polygon, Rectangle  # noqa: E402
from matplotlib.textpath import TextToPath  # noqa: E402

MM = 72 / 25.4  # points per millimetre
COLORS = {  # stroke, fill, title
    'orange': ('#d9822b', '#fdf1e6', '#c96f17'), 'blue': ('#3a6cb5', '#edf3fb', '#2f5fa8'),
    'grey': ('#6b7484', '#f2f4f7', '#3d4554'), 'green': ('#2e8b57', '#e9f5ee', '#24784a'),
    'navy': ('#1f2f4f', '#ffffff', '#1f2f4f'), 'red': ('#b23a3a', '#fbeaea', '#9e2f2f'),
    'purple': ('#7a52a8', '#f3eefa', '#6a4596')}
INK, MUTED = '#1f2f4f', '#5f6878'
KINDS = ('card', 'box', 'circle', 'text', 'glyph')
OPTIONS = {'card': ('w', 'badge', 'glyph', 'icon'), 'box': ('icon',), 'circle': ('badge',)}
ICON, BOXICON = 22, 9  # icon sizes in points: on a card, in a box
GLYPHS = {'tree': (56, 36), 'cube': (44, 40), 'fan': (120, 40), 'interval': (70, 18), 'timeline': (150, 24),
          'bars': (56, 36), 'line': (64, 36), 'noise': (36, 36), 'trapezoid': (50, 36)}  # natural size in points
PT = {'letter': 8, 'ptitle': 7, 'title': 6.5, 'w': 6.5, 'text': 6.5, 'circle': 7, 'box': 6, 'edge': 6,
      'sub': 5.5, 'small': 5.5, 'badge': 5}  # text 5 to 7 pt, panel letters 8 pt
SIDE, COLGAP, ROWGAP, BOTTOM, PANELGAP = 4.0, 16.0, 7.0, 6.0, 12.0  # spacing in points
FONTS = ['Arial', 'Helvetica', 'Liberation Sans', 'Arimo', 'Apple SD Gothic Neo', 'Malgun Gothic', 'Noto Sans CJK KR',
         'Noto Sans KR', 'Nanum Gothic', 'Hiragino Sans', 'Yu Gothic', 'Noto Sans CJK JP', 'PingFang SC',
         'Microsoft YaHei', 'Noto Sans CJK SC', 'DejaVu Sans']  # Latin first, then CJK, then the one matplotlib ships
FENCE = re.compile(r'^[ \t]*```aitf-fig[ \t]*\n(.*?)^[ \t]*```[ \t]*$', re.M | re.S)
TOKEN = re.compile(r'([A-Za-z]+)="((?:[^"\\]|\\.)*)"|"((?:[^"\\]|\\.)*)"|(\S+)')
PART = re.compile(r'([^\W\d]\w*)\s*:(.*)$')
NUMBER = re.compile(r'\d+(?:[.,]\d+)*')
TTP = TextToPath()
MATH = MathTextParser('path')
CMD = re.compile(r'[\s,]*([MmLlHhVvCcSsQqTtAaZz])')
NUM = re.compile(r'[\s,]*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)')
FLAG = re.compile(r'[\s,]*([01])')  # arc flags may be written without spaces: a10 10 0 0120 0
ARGS = {'M': 'nn', 'L': 'nn', 'H': 'n', 'V': 'n', 'C': 'nnnnnn', 'S': 'nnnn', 'Q': 'nnnn', 'T': 'nn', 'A': 'nnnffnn',
        'Z': ''}


@functools.lru_cache(maxsize=None)
def icons():
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'icons.json'), encoding='utf-8') as f:
        return json.load(f)


def find_icon(name):
    """(key, []) for an icon named as written, in capitals, by an alias, as a plural or with spaces; else (None, close names)."""
    keys, alias = icons()['icons'], icons()['alias']
    n = re.sub(r'[\s_]+', '-', name.strip().lower())
    for c in (n, n[:-1] if n.endswith('s') else '', n[:-2] if n.endswith('es') else '', n[:-3] + 'y' if n.endswith('ies') else ''):
        if c in keys or c in alias:
            return (c if c in keys else alias[c]), []
    close = []
    for c in difflib.get_close_matches(n, list(keys) + list(alias), 6, 0.6):
        if (c if c in keys else alias[c]) not in close:
            close.append(c if c in keys else alias[c])
    return None, close[:3]


def arc(p0, rx, ry, phi, large, sweep, p1):
    """Cubic Bezier pieces, each up to 90 degrees, for an SVG arc from p0 to p1 (SVG 1.1, appendix F.6.5)."""
    if not rx or not ry or p0 == p1:
        return [('L', p1)]
    rx, ry, phi = abs(rx), abs(ry), math.radians(phi)
    co, si = math.cos(phi), math.sin(phi)
    dx, dy = (p0[0] - p1[0]) / 2, (p0[1] - p1[1]) / 2
    x1, y1 = co * dx + si * dy, -si * dx + co * dy
    lam = x1 * x1 / (rx * rx) + y1 * y1 / (ry * ry)
    if lam > 1:
        rx, ry = rx * math.sqrt(lam), ry * math.sqrt(lam)
    num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
    k = (-1 if large == sweep else 1) * math.sqrt(max(0.0, num / (rx * rx * y1 * y1 + ry * ry * x1 * x1)))
    cx1, cy1 = k * rx * y1 / ry, -k * ry * x1 / rx
    cx, cy = co * cx1 - si * cy1 + (p0[0] + p1[0]) / 2, si * cx1 + co * cy1 + (p0[1] + p1[1]) / 2
    t0 = math.atan2((y1 - cy1) / ry, (x1 - cx1) / rx)
    dt = math.atan2((-y1 - cy1) / ry, (-x1 - cx1) / rx) - t0
    if sweep and dt < 0:
        dt += 2 * math.pi
    elif not sweep and dt > 0:
        dt -= 2 * math.pi
    n = max(1, math.ceil(abs(dt) / (math.pi / 2) - 1e-9))
    h = 4 / 3 * math.tan(dt / n / 4)

    def pt(u, v):
        return cx + rx * co * u - ry * si * v, cy + rx * si * u + ry * co * v

    out = []
    for i in range(n):
        a, b = t0 + dt * i / n, t0 + dt * (i + 1) / n
        out.append(('C', pt(math.cos(a) - h * math.sin(a), math.sin(a) + h * math.cos(a)),
                    pt(math.cos(b) + h * math.sin(b), math.sin(b) - h * math.cos(b)), pt(math.cos(b), math.sin(b))))
    out[-1] = out[-1][:3] + (p1,)
    return out


def subpaths(d):
    """[(start, [segment, ...])] for SVG path data; a segment is ('L', p), ('Q', c, p) or ('C', c1, c2, p)."""
    out, pos, cmd, cur, start, last, fresh = [], 0, None, (0.0, 0.0), (0.0, 0.0), None, True
    while True:
        m = CMD.match(d, pos)
        if m:
            cmd, pos = m.group(1), m.end()
        elif cmd is None or not NUM.match(d, pos):
            break
        up, rel, v = cmd.upper(), cmd.islower(), []
        for kind in ARGS[up]:
            m = (FLAG if kind == 'f' else NUM).match(d, pos)
            if not m:
                raise ValueError(f'cannot read the path data at character {pos}')
            v.append(float(m.group(1)))
            pos = m.end()
        ox, oy = cur if rel else (0.0, 0.0)
        if up == 'Z':  # a drawing command after Z starts a new subpath where the closed one started
            cur, cmd, last, fresh = start, None, None, True
            continue
        if up == 'M':
            cur = start = (ox + v[0], oy + v[1])
            out.append((cur, []))
            cmd, last, fresh = ('l' if rel else 'L'), None, False
            continue
        if fresh:
            out.append((cur, []))
            fresh = False
        seg = out[-1][1]
        if up in ('L', 'H', 'V'):
            p = (ox + v[0], oy + v[1]) if up == 'L' else ((ox + v[0], cur[1]) if up == 'H' else (cur[0], oy + v[0]))
            seg.append(('L', p))
            last = None
        elif up in ('C', 'S'):
            c1 = (ox + v[0], oy + v[1]) if up == 'C' else (
                (2 * cur[0] - last[1][0], 2 * cur[1] - last[1][1]) if last and last[0] == 'C' else cur)
            c2, p = ((ox + v[2], oy + v[3]), (ox + v[4], oy + v[5])) if up == 'C' else ((ox + v[0], oy + v[1]), (ox + v[2], oy + v[3]))
            seg.append(('C', c1, c2, p))
            last = ('C', c2)
        elif up in ('Q', 'T'):
            c = (ox + v[0], oy + v[1]) if up == 'Q' else (
                (2 * cur[0] - last[1][0], 2 * cur[1] - last[1][1]) if last and last[0] == 'Q' else cur)
            p = (ox + v[2], oy + v[3]) if up == 'Q' else (ox + v[0], oy + v[1])
            seg.append(('Q', c, p))
            last = ('Q', c)
        else:
            p = (ox + v[5], oy + v[6])
            seg.extend(arc(cur, v[0], v[1], v[2], v[3], v[4], p))
            last = None
        cur = p
    if d[pos:].strip(' \t\r\n,'):
        raise ValueError(f'cannot read the path data at character {pos}')
    return out


def polygon(start, segs):
    """Points along a subpath, for its area and for the subpaths it lies in."""
    pts, cur = [start], start
    for s in segs:
        if s[0] == 'L':
            pts.append(s[1])
        else:
            ctl = [cur] + list(s[1:])
            for t in np.linspace(0.125, 1, 8):
                b = np.array(ctl, dtype=float)
                while len(b) > 1:  # de Casteljau
                    b = b[:-1] * (1 - t) + b[1:] * t
                pts.append(tuple(b[0]))
        cur = s[-1]
    return np.array(pts)


def reverse(start, segs):
    """The same closed subpath, drawn the other way round."""
    ends = [start] + [s[-1] for s in segs]
    if ends[-1] != start:
        segs, ends = segs + [('L', start)], ends + [start]
    back = []
    for i in range(len(segs) - 1, -1, -1):
        s, p = segs[i], ends[i]
        back.append(('L', p) if s[0] == 'L' else ('Q', s[1], p) if s[0] == 'Q' else ('C', s[2], s[1], p))
    return start, back


def path_of(d, evenodd=False):
    """A matplotlib Path in the units of SVG path data d (y down). Matplotlib fills by the nonzero rule, so for evenodd
    each subpath is turned so that it winds the other way from the subpaths it lies in, which keeps the holes."""
    subs = [s for s in subpaths(d) if s[1]]
    if evenodd and len(subs) > 1:
        polys = [polygon(*s) for s in subs]
        area = [np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]) for p in polys]
        for i, s in enumerate(subs):
            depth = sum(Path(polys[j]).contains_point(polys[i][0]) for j in range(len(subs)) if j != i)
            if (area[i] > 0) != (depth % 2 == 0):
                subs[i] = reverse(*s)
    verts, codes = [], []
    for start, segs in subs:
        verts.append(start)
        codes.append(Path.MOVETO)
        for s in segs:
            verts.extend(s[1:])
            codes.extend({'L': [Path.LINETO], 'Q': [Path.CURVE3] * 2, 'C': [Path.CURVE4] * 3}[s[0]])
        verts.append(start)
        codes.append(Path.CLOSEPOLY)
    return Path(np.array(verts, dtype=float).reshape(-1, 2), codes or None)


def tokens(s):
    """('opt', key, value) for key=value or key="value", ('q', text) for "text", ('w', word) for other words."""
    out = []
    for m in TOKEN.finditer(s):
        if m.group(1) is not None:
            out.append(('opt', m.group(1), m.group(2).replace('\\"', '"')))
        elif m.group(3) is not None:
            out.append(('q', m.group(3).replace('\\"', '"')))
        elif '=' in m.group(4) and not m.group(4).startswith('"'):
            out.append(('opt',) + tuple(m.group(4).split('=', 1)))
        else:
            out.append(('w', m.group(4)))
    return out


def text_errors(s):
    """Why s cannot be drawn: a character that no font has, math with one $, or math that cannot be read."""
    errs = [f'"{c}" cannot be drawn: write a word instead' for c in s if ord(c) > 0xFFFF][:1]
    if len(re.findall(r'(?<!\\)\$', s)) % 2:
        errs.append(f'odd number of $ in "{s}": put math between two $, or write a dollar sign as \\$')
    elif re.search(r'(?<!\\)\$', s):
        try:
            MATH.parse(s)
        except ValueError as e:
            errs.append(f'cannot draw the math in "{s}": {(str(e).splitlines() or ["syntax error"])[0]}')
    return errs


def unknown_color(c):
    return f'unknown color "{c}": use orange, blue, grey, green, navy, red or purple'


def part(body, ln, errs):
    t = tokens(body)
    kind = t[0][1] if t and t[0][0] == 'w' else ''
    if kind not in KINDS:
        errs.append((ln, f'unknown part kind "{kind}": use card, box, circle, text or glyph'))
        kind = 'box'
    n = {'kind': kind, 'color': 'grey', 'texts': [], 'opts': {}, 'glyph': None, 'line': ln, 'checks': []}
    named_icon = False
    for tok in t[1:]:
        if tok[0] == 'q':
            n['texts'].append(tok[1])
        elif tok[0] == 'opt':
            if tok[1] not in OPTIONS.get(kind, ()):
                use = ', '.join(OPTIONS.get(kind, ()))
                errs.append((ln, f'unknown option "{tok[1]}" for a {kind}' + (f': use {use}' if use else '')))
            elif tok[1] == 'glyph' and tok[2] not in GLYPHS:
                errs.append((ln, f'unknown glyph "{tok[2]}": use {", ".join(GLYPHS)}'))
            elif tok[1] == 'icon':  # a name that is not there is a check, and the part is drawn without an icon
                named_icon = True
                key, close = find_icon(tok[2])
                if key:
                    n['opts']['icon'] = key
                else:
                    n['checks'].append(f'no icon "{tok[2]}"' + (f'; close: {", ".join(close)}' if close else
                                                                 ': write a plain English noun'))
            else:
                n['opts'][tok[1]] = tok[2]
        elif tok[1].startswith('"'):
            errs.append((ln, 'a quote is not closed'))
        elif kind == 'glyph' and tok[1] in GLYPHS and n['glyph'] is None:
            n['glyph'] = tok[1]
        elif tok[1] in COLORS:
            n['color'] = tok[1]
        elif kind == 'glyph':
            errs.append((ln, f'unknown glyph or color "{tok[1]}": glyphs are {", ".join(GLYPHS)}'))
        else:
            errs.append((ln, unknown_color(tok[1])))
    lo, hi = {'card': (1, 2), 'glyph': (0, 1)}.get(kind, (1, 1))
    if not lo <= len(n['texts']) <= hi:
        errs.append((ln, {'card': 'a card has a quoted name and at most one quoted line of facts',
                          'glyph': 'a glyph has at most one quoted caption'}.get(kind, f'a {kind} has one quoted label')))
    if kind == 'glyph' and n['glyph'] is None:
        errs.append((ln, f'name the glyph: {", ".join(GLYPHS)}'))
    if named_icon and 'glyph' in n['opts']:
        errs.append((ln, 'a card has a glyph or an icon, not both'))
    for s in n['texts'] + [n['opts'].get('w', ''), n['opts'].get('badge', '')]:
        errs += [(ln, r) for r in text_errors(s)]
    return n


def arrow(line, ln, errs):
    left, _, rest = line.partition('->')
    right, _, opts = rest.partition(':')
    e = {'src': left.split(), 'dst': right.split(), 'color': 'navy', 'label': '', 'dashed': False, 'line': ln}
    if '->' in right:
        errs.append((ln, 'one arrow per line: a -> b'))
    elif not e['src'] or not e['dst']:
        errs.append((ln, 'an arrow needs a part on each side: a -> b'))
    for tok in tokens(opts):
        if tok[0] == 'q':
            e['label'] = tok[1]
            errs += [(ln, r) for r in text_errors(tok[1])]
        elif tok[0] == 'w' and tok[1] in COLORS:
            e['color'] = tok[1]
        elif tok[0] == 'w' and tok[1] == 'dashed':
            e['dashed'] = True
        else:
            errs.append((ln, f'unknown word "{tok[-1]}" in an arrow: use a color, a quoted label or dashed'))
    return e


def spans(rows):
    """{id: (first row, first column, last row, last column, line)} for the cells of a grid."""
    out = {}
    for r, (ln, cells) in enumerate(rows):
        for c, nid in enumerate(cells):
            if nid != '.':
                r0, c0, r1, c1, l0 = out.get(nid, (r, c, r, c, ln))
                out[nid] = (min(r0, r), min(c0, c), max(r1, r), max(c1, c), l0)
    return out


def filled(rows, nid, r0, c0, r1, c1):
    return all(c < len(rows[r][1]) and rows[r][1][c] == nid for r in range(r0, r1 + 1) for c in range(c0, c1 + 1))


def check(spec, errs):
    """Grids name parts that exist, each part is in one grid and fills a rectangle there, arrows name parts."""
    nodes, panels, seen = spec['nodes'], spec['panel'], {}
    if not panels:
        errs.append((1, 'no grid: place the parts in grid ... end'))
    if '' in panels and len(panels) > 1:
        errs.append((panels['']['line'], 'put this under a panel line, as the other panels are'))
    for p in panels.values():
        if p['grid'] is None:
            errs.append((p['line'], f'panel {p["letter"]} has no grid' if p['letter'] else 'no grid: place the parts in grid ... end'))
            continue
        rows = p['grid'][1]
        errs += [(ln, f'the grid names "{c}", which is no part') for ln, cells in rows for c in cells if c != '.' and c not in nodes]
        for nid, (r0, c0, r1, c1, ln) in spans(rows).items():
            if nid not in nodes:
                continue
            if nid in seen:
                errs.append((ln, f'part "{nid}" is in two grids'))
                continue
            seen[nid] = p['letter']
            if not filled(rows, nid, r0, c0, r1, c1):
                errs.append((ln, f'part "{nid}" must fill a rectangle of the grid'))
    errs += [(n['line'], f'part "{nid}" is not in a grid') for nid, n in nodes.items() if nid not in seen]
    for e in spec['edges']:
        errs += [(e['line'], f'the arrow names "{nid}", which is no part') for nid in e['src'] + e['dst'] if nid not in nodes]
        if set(e['src']) & set(e['dst']):
            errs.append((e['line'], 'an arrow joins two different parts'))
    if spec['panels']:
        rows = spec['panels'][1]
        errs += [(ln, f'the panels grid names "{c}", which is no panel') for ln, cells in rows for c in cells
                 if c != '.' and c not in panels]
        sp = spans(rows)
        errs += [(p['line'], f'panel {k} is not in the panels grid') for k, p in panels.items() if k and k not in sp]
        errs += [(ln, f'panel {k} must fill a rectangle of the panels grid') for k, (r0, c0, r1, c1, ln) in sp.items()
                 if k in panels and not filled(rows, k, r0, c0, r1, c1)]


def parse(lines):
    """Read a block. Returns (spec, errors); an error is (line number in the block, reason)."""
    spec = {'width': 183.0, 'width_line': 0, 'panels': None, 'panel': {}, 'nodes': {}, 'edges': []}
    errs, cur, i = [], None, 0

    def panel(ln):  # the panel that a legend or a grid belongs to: the last panel line, else one with no title
        nonlocal cur
        if cur is None:
            cur = ''
            spec['panel'][''] = {'letter': '', 'title': '', 'line': ln, 'legend': [], 'grid': None}
        return spec['panel'][cur]

    while i < len(lines):
        ln, line = i + 1, lines[i].strip()
        i += 1
        if not line or line.startswith('#'):
            continue
        word = line.split()[0]
        if line in ('grid', 'panels'):
            rows, closed = [], False
            while i < len(lines):
                cells = lines[i].split()
                i += 1
                if cells == ['end']:
                    closed = True
                    break
                if cells:
                    rows.append((i, cells))
            if not closed:
                errs.append((ln, f'{line} has no end line'))
            if not rows:
                errs.append((ln, f'{line} has no rows'))
            elif line == 'panels':
                spec['panels'] = (ln, rows)
            elif panel(ln)['grid'] is not None:
                errs.append((ln, 'a panel has one grid'))
            else:
                panel(ln)['grid'] = (ln, rows)
        elif word == 'width':
            try:
                w = float(line.split()[1]) if len(line.split()) == 2 else 0
            except ValueError:
                w = 0
            if 40 <= w <= 183:
                spec['width'], spec['width_line'] = w, ln
            else:
                errs.append((ln, 'width must be between 40 and 183 mm'))
        elif word == 'panel':
            t = tokens(line[5:])
            if not t or t[0][0] != 'w' or len(t) > 2 or (len(t) == 2 and t[1][0] != 'q'):
                errs.append((ln, 'write a panel as: panel A "Title"'))
            elif t[0][1] in spec['panel']:
                errs.append((ln, f'panel {t[0][1]} is there twice'))
            else:
                cur = t[0][1]
                title = t[1][1] if len(t) == 2 else ''
                spec['panel'][cur] = {'letter': cur, 'title': title, 'line': ln, 'legend': [], 'grid': None}
                errs += [(ln, r) for r in text_errors(title)]
        elif word == 'legend':
            items = []
            for chunk in line[6:].split('|'):
                t = tokens(chunk)
                if len(t) != 2 or t[0][0] != 'w' or t[1][0] != 'q':
                    errs.append((ln, 'write a legend as: legend blue "meaning" | orange "meaning"'))
                    break
                if t[0][1] not in COLORS:
                    errs.append((ln, unknown_color(t[0][1])))
                    break
                errs += [(ln, r) for r in text_errors(t[1][1])]
                items.append((t[0][1], t[1][1]))
            else:
                panel(ln)['legend'] = items
        elif PART.match(line):
            m = PART.match(line)
            if m.group(1) in spec['nodes']:
                errs.append((ln, f'part "{m.group(1)}" is defined twice'))
            else:
                spec['nodes'][m.group(1)] = part(m.group(2), ln, errs)
        elif '->' in line:
            spec['edges'].append(arrow(line, ln, errs))
        else:
            errs.append((ln, 'cannot read this line: write width, panels, panel, legend, grid, a part (id: kind ...) '
                             'or an arrow (a -> b)'))
    check(spec, errs)
    return spec, errs


def measure(s, size, bold=False):
    """Width and height of s in points, with the fonts that draw it."""
    if not s:
        return 0.0, 0.0
    prop = font_manager.FontProperties(family=rcParams['font.family'], size=size, weight='bold' if bold else 'normal')
    math = bool(re.search(r'(?<!\\)\$', s))  # as matplotlib decides: a \$ alone is drawn as plain text
    w, h, d = TTP.get_text_width_height_descent(s if math else s.replace('\\$', '$'), prop, ismath=math)
    return w, h + d


def natural(n):
    """The size a part needs, in points."""
    t, o, k = n['texts'], n['opts'], n['kind']
    if k == 'card':
        w = max(measure(t[0], PT['title'], True)[0] + (11 if 'badge' in o else 0),
                measure(t[1], PT['sub'])[0] if len(t) > 1 else 0) + 12
        w += measure(o['w'], PT['w'])[0] + 8 if 'w' in o else 0
        if 'glyph' in o:
            return max(w, GLYPHS[o['glyph']][0] + 8), 58
        if 'icon' in o:
            return max(w, ICON + 8), 58
        return w, 24
    if k == 'circle':
        d = max(measure(t[0], PT['circle'])[0] + 8, 18)
        return d, d
    if k == 'glyph':
        gw, gh = GLYPHS[n['glyph']]
        return (max(gw, measure(t[0], PT['small'])[0] + 4), gh + 10) if t else (gw, gh)
    if k == 'text':
        w, h = measure(t[0], PT['text'])
        return w + 6, max(14, h + 4)
    return measure(t[0], PT['box'])[0] + 12 + (BOXICON + 3 if 'icon' in o else 0), 15


def band(p):
    """Height of a panel's heading: letter and title over a rule, then the legend."""
    title = bool(p['letter'] or p['title'])
    return (22 if title else 0) + ((8 if title else 14) if p['legend'] else 0)


def grow(sizes, a, b, need, gap):
    have = sum(sizes[a:b + 1]) + gap * (b - a)
    if need > have:
        for k in range(a, b + 1):
            sizes[k] += (need - have) / (b - a + 1)


def grid_sizes(rows, nat, gap_c, gap_r):
    """Column widths and row heights that give every cell of the grid the size it needs."""
    sp = spans(rows)
    colw, rowh = [0.0] * max(len(cells) for _, cells in rows), [0.0] * len(rows)
    for nid, (r0, c0, r1, c1, _) in sp.items():
        if c0 == c1:
            colw[c0] = max(colw[c0], nat[nid][0])
        if r0 == r1:
            rowh[r0] = max(rowh[r0], nat[nid][1])
    for nid, (r0, c0, r1, c1, _) in sp.items():
        grow(colw, c0, c1, nat[nid][0], gap_c)
        grow(rowh, r0, r1, nat[nid][1], gap_r)
    return sp, colw, rowh


def panel_size(p, nat):
    _, colw, rowh = grid_sizes(p['grid'][1], nat, COLGAP, ROWGAP)
    head = (measure(p['letter'], PT['letter'], True)[0] + 5 if p['letter'] else 0) + measure(p['title'], PT['ptitle'], True)[0]
    legend = sum(measure(text, PT['small'])[0] + 16 for _, text in p['legend'])
    w = max(sum(colw) + COLGAP * (len(colw) - 1) + 2 * SIDE, head + 4, legend + 4)
    return w, band(p) + sum(rowh) + ROWGAP * (len(rowh) - 1) + BOTTOM


def place(p, nodes, nat, x0, y0, pw, rect):
    """Put the parts of a panel that is pw points wide: half the spare width widens the columns, half the gaps."""
    sp, colw, rowh = grid_sizes(p['grid'][1], nat, COLGAP, ROWGAP)
    spare = pw - 2 * SIDE - sum(colw) - COLGAP * (len(colw) - 1)
    if len(colw) == 1:
        colw, gap = [colw[0] + spare], COLGAP
    else:
        total = sum(colw) or 1
        colw, gap = [c + spare / 2 * c / total for c in colw], COLGAP + spare / 2 / (len(colw) - 1)
    xs = [x0 + SIDE + sum(colw[:c]) + gap * c for c in range(len(colw))]
    ys = [y0 + band(p) + sum(rowh[:r]) + ROWGAP * r for r in range(len(rowh))]
    for nid, (r0, c0, r1, c1, _) in sp.items():
        cx0, cx1, cy0, cy1 = xs[c0], xs[c1] + colw[c1], ys[r0], ys[r1] + rowh[r1]
        w, h = nat[nid]
        if nodes[nid]['kind'] == 'card':
            w = cx1 - cx0
        rect[nid] = ((cx0 + cx1 - w) / 2, (cy0 + cy1 - h) / 2, w, h)


def layout(spec, errs):
    """Place panels and parts, in points with y down. Text never shrinks: a figure that does not fit is an error."""
    nodes, panels = spec['nodes'], spec['panel']
    nat = {nid: natural(n) for nid, n in nodes.items()}
    rows = spec['panels'][1] if spec['panels'] else [(p['line'], [k]) for k, p in panels.items()]
    sp, colw, rowh = grid_sizes(rows, {k: panel_size(p, nat) for k, p in panels.items()}, PANELGAP, PANELGAP)
    W, need = spec['width'] * MM, sum(colw) + PANELGAP * (len(colw) - 1)
    if need > W + 0.01:
        errs.append((spec['width_line'] or 1, f'the figure needs {math.ceil(need / MM)} mm but is {spec["width"]:g} mm '
                                              'wide: shorten the labels or use fewer columns'))
        return None
    total = sum(colw) or 1
    colw = [c + (W - need) * c / total for c in colw]
    xs = [sum(colw[:c]) + PANELGAP * c for c in range(len(colw))]
    ys = [sum(rowh[:r]) + PANELGAP * r for r in range(len(rowh))]
    geo = {'W': W, 'H': ys[-1] + rowh[-1], 'panels': {}, 'rect': {}}
    for k, (r0, c0, r1, c1, _) in sp.items():
        geo['panels'][k] = (xs[c0], ys[r0], xs[c1] + colw[c1] - xs[c0])
        place(panels[k], nodes, nat, *geo['panels'][k], geo['rect'])
    return geo


def fit(rect, aspect):
    """The largest box of the given width/height ratio, centred in rect."""
    x, y, w, h = rect
    nw, nh = (h * aspect, h) if w > h * aspect else (w, w / aspect)
    return x + (w - nw) / 2, y + (h - nh) / 2, nw, nh


# Glyphs: schematic marks drawn inside rect. They carry no values, as the text may not have any.
def g_tree(ax, rect, pal):
    x, y, w, h = fit(rect, 56 / 36)
    pts = [(x + u * w, y + v * h) for u, v in ((.5, .12), (.27, .5), (.73, .5), (.13, .88), (.41, .88), (.59, .88), (.87, .88))]
    for a, b in ((0, 1), (0, 2), (1, 3), (1, 4), (2, 5), (2, 6)):
        ax.plot([pts[a][0], pts[b][0]], [pts[a][1], pts[b][1]], color=INK, lw=0.6, zorder=5)
    for p in pts:
        ax.add_patch(Circle(p, h * 0.1, fc=pal[0], ec='none', zorder=6))


def g_cube(ax, rect, pal):
    x, y, w, h = fit(rect, 44 / 40)
    d = w * 0.3
    for poly, fc in (([(x, y + d), (x + d, y), (x + w, y), (x + w - d, y + d)], pal[1]),
                     ([(x + w - d, y + d), (x + w, y), (x + w, y + h - d), (x + w - d, y + h)], pal[1]),
                     ([(x, y + d), (x + w - d, y + d), (x + w - d, y + h), (x, y + h)], 'white')):
        ax.add_patch(Polygon(poly, closed=True, fc=fc, ec=pal[0], lw=0.6, zorder=5))


def g_fan(ax, rect, pal):
    x, y, w, h = rect
    u = np.linspace(0.04, 0.5, 9)
    v = 0.25 + 0.55 * np.sin(np.linspace(0.2, 1.57, 9))
    ax.plot(x + u * w, y + (1 - v) * h, color=INK, lw=0.6, marker='o', ms=1.9, zorder=5)
    uf = np.linspace(0.5, 0.96, 40)
    s = (uf - 0.5) / 0.46
    m = v[-1] - 0.38 * s ** 1.4
    for lo, hi, a in ((0.42, 0.30, 0.18), (0.18, 0.13, 0.38)):
        ax.fill_between(x + uf * w, y + (1 - m + lo * s) * h, y + (1 - m - hi * s) * h, color=pal[0], alpha=a, lw=0, zorder=4)
    ax.plot(x + uf * w, y + (1 - m) * h, color=pal[0], lw=1.1, zorder=5)
    ax.plot([x + 0.5 * w] * 2, [y, y + h], color=MUTED, lw=0.5, ls=(0, (1, 1.5)), zorder=3)


def g_interval(ax, rect, pal):
    x, y, w, h = rect
    ax.add_patch(FancyArrowPatch((x + w * 0.1, y + h / 2), (x + w * 0.9, y + h / 2), arrowstyle='<|-|>',
                                 mutation_scale=5, lw=0.9, color=pal[0], zorder=5))
    ax.plot([x + w / 2] * 2, [y + h * 0.1, y + h * 0.9], color=INK, lw=1.0, zorder=6)


def g_timeline(ax, rect, pal):
    x, y, w, h = rect
    cy = y + h * 0.65
    ax.plot([x, x + w], [cy, cy], color=MUTED, lw=0.6, zorder=5)
    for k in range(17):
        tx = x + w * k / 16
        ax.plot([tx, tx], [cy - 2, cy + 2], color=MUTED, lw=0.5, zorder=5)
        if k and k % 4 == 0:
            ax.add_patch(Polygon([(tx - 2.2, cy - 7), (tx + 2.2, cy - 7), (tx, cy - 3.5)], fc=pal[0], ec='none', zorder=6))


def g_bars(ax, rect, pal):
    x, y, w, h = rect
    for k, v in enumerate((0.55, 0.85, 0.65, 0.95, 0.75)):
        ax.add_patch(Rectangle((x + w * (k + 0.2) / 5, y + h * (1 - v)), w * 0.6 / 5, h * v, fc=pal[0], ec='none', zorder=5))
    ax.plot([x, x + w], [y + h, y + h], color=INK, lw=0.6, zorder=6)


def g_line(ax, rect, pal):
    x, y, w, h = rect
    ax.plot([x, x, x + w], [y, y + h, y + h], color=INK, lw=0.6, zorder=5)
    u = np.linspace(0, 1, 30)
    for amp, color in ((0.8, pal[0]), (0.55, MUTED)):
        ax.plot(x + 2 + u * (w - 4), y + h - 2 - amp / (1 + np.exp(-10 * (u - 0.45))) * (h - 4), color=color, lw=0.9, zorder=6)


def g_noise(ax, rect, pal):
    x, y, w, h = fit(rect, 1)
    ax.add_patch(Rectangle((x, y), w, h, fc='white', ec=INK, lw=0.6, zorder=5))
    p = np.random.default_rng(7).random((160, 2))  # a fixed seed: the same figure every time
    ax.scatter(x + 1 + p[:, 0] * (w - 2), y + 1 + p[:, 1] * (h - 2), s=0.6, c=MUTED, linewidths=0, zorder=6)


def g_trapezoid(ax, rect, pal):
    x, y, w, h = fit(rect, 50 / 36)
    ax.add_patch(Polygon([(x, y), (x + w, y + h * 0.28), (x + w, y + h * 0.72), (x, y + h)], closed=True,
                         fc=pal[1], ec=pal[0], lw=0.7, zorder=5))


DRAW_GLYPH = {'tree': g_tree, 'cube': g_cube, 'fan': g_fan, 'interval': g_interval, 'timeline': g_timeline,
              'bars': g_bars, 'line': g_line, 'noise': g_noise, 'trapezoid': g_trapezoid}


def draw_icon(ax, key, rect, color):
    """The icon as large as fits in rect, centred there."""
    v = icons()['icons'][key]
    bx, by, bw, bh = v['box']
    x, y, w, h = fit(rect, bw / bh)
    for i, d in enumerate(v['d']):
        p = path_of(d, i in v.get('evenodd', ()))
        ax.add_patch(PathPatch(Path((p.vertices - (bx, by)) * (w / bw) + (x, y), p.codes), fc=color, ec='none', zorder=5))


def badge(ax, x, y, label, color):
    ax.add_patch(Circle((x, y), 5.2, fc=COLORS[color][0], ec='none', zorder=6))
    ax.text(x, y, label, ha='center', va='center', color='white', fontsize=PT['badge'], weight='bold', zorder=7)


def draw_band(ax, p, x0, y0, pw):
    if p['letter'] or p['title']:
        tx = x0 + 2
        if p['letter']:
            ax.text(tx, y0 + 9, p['letter'], fontsize=PT['letter'], weight='bold', color=INK, va='center')
            tx += measure(p['letter'], PT['letter'], True)[0] + 5
        ax.text(tx, y0 + 9, p['title'], fontsize=PT['ptitle'], weight='bold', color=INK, va='center')
        ax.plot([x0, x0 + pw], [y0 + 15.5, y0 + 15.5], color=INK, lw=0.8)
    lx, ly = x0 + pw - 2, y0 + (23.5 if p['letter'] or p['title'] else 6)
    for color, text in reversed(p['legend']):
        lx -= measure(text, PT['small'])[0]
        ax.text(lx, ly, text, fontsize=PT['small'], color=MUTED, va='center')
        ax.add_patch(Circle((lx - 5, ly), 2.4, fc=COLORS[color][0], ec='none'))
        lx -= 16


def draw_node(ax, n, rect):
    x, y, w, h = rect
    pal = COLORS[n['color']]
    t, o, k = n['texts'], n['opts'], n['kind']
    if k == 'glyph':
        DRAW_GLYPH[n['glyph']](ax, (x, y, w, h - 10 if t else h), pal)
        if t:
            ax.text(x + w / 2, y + h - 3, t[0], ha='center', va='center', fontsize=PT['small'], color=MUTED, zorder=5)
    elif k == 'text':
        ax.text(x + w / 2, y + h / 2, t[0], ha='center', va='center', fontsize=PT['text'], color=INK, zorder=5)
    elif k == 'circle':
        ax.add_patch(Circle((x + w / 2, y + h / 2), w / 2, fc=pal[1], ec=pal[0], lw=0.7, zorder=4))
        ax.text(x + w / 2, y + h / 2, t[0], ha='center', va='center', fontsize=PT['circle'], color=INK, zorder=5)
        if 'badge' in o:
            badge(ax, x + w * 0.95, y + h * 0.95, o['badge'], 'navy')
    else:
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle='round,pad=0,rounding_size=2.5', fc=pal[1], ec=pal[0],
                                    lw=0.7, zorder=4))
        if k == 'box' and 'icon' in o:  # the icon and the label side by side, centred
            gx = x + (w - BOXICON - 3 - measure(t[0], PT['box'])[0]) / 2
            draw_icon(ax, o['icon'], (gx, y + (h - BOXICON) / 2, BOXICON, BOXICON), pal[0])
            ax.text(gx + BOXICON + 3, y + h / 2, t[0], ha='left', va='center', fontsize=PT['box'], color=INK, zorder=5)
            return
        if k == 'box':
            ax.text(x + w / 2, y + h / 2, t[0], ha='center', va='center', fontsize=PT['box'], color=INK, zorder=5)
            return
        tx = x + 6
        if 'badge' in o:
            badge(ax, x + 9, y + 8, o['badge'], n['color'])
            tx += 11
        ax.text(tx, y + 8, t[0], va='center', fontsize=PT['title'], weight='bold', color=pal[2], zorder=5)
        g = 'glyph' in o or 'icon' in o
        if len(t) > 1:
            ax.text(x + w / 2 if g else x + 6, y + h - 6, t[1], va='center', ha='center' if g else 'left',
                    fontsize=PT['sub'], color=MUTED, zorder=5)
        if 'w' in o:
            ax.text(x + w - 6, y + h / 2, o['w'], ha='right', va='center', fontsize=PT['w'], color=INK, zorder=5)
        if 'glyph' in o:
            DRAW_GLYPH[o['glyph']](ax, (x + 4, y + 14, w - 8, h - 28), pal)
        elif 'icon' in o:
            s = min(ICON, w - 8, h - 28)
            draw_icon(ax, o['icon'], (x + (w - s) / 2, y + 14 + (h - 28 - s) / 2, s, s), pal[0])


def side(r, o):
    """Where a straight arrow leaves box r toward box o: a side between columns, else the top or the bottom."""
    x, y, w, h = r
    if o[0] >= x + w or o[0] + o[2] <= x:
        return (x + w if o[0] > x else x), y + h / 2
    return x + w / 2, (y + h if o[1] > y else y)


def rim(r, p):
    """The point of circle r toward p."""
    cx, cy = r[0] + r[2] / 2, r[1] + r[3] / 2
    d = math.hypot(p[0] - cx, p[1] - cy) or 1
    return cx + (p[0] - cx) / d * r[2] / 2, cy + (p[1] - cy) / d * r[3] / 2


def ends(rs, ks, rd, kd):
    a = None if ks == 'circle' else side(rs, rd)
    b = None if kd == 'circle' else side(rd, rs)
    a = a or rim(rs, b or (rd[0] + rd[2] / 2, rd[1] + rd[3] / 2))
    return a, b or rim(rd, a)


def draw_edges(ax, spec, rect):
    segs = []
    for e in spec['edges']:
        for s in e['src']:
            for d in e['dst']:
                a, b = ends(rect[s], spec['nodes'][s]['kind'], rect[d], spec['nodes'][d]['kind'])
                ax.add_patch(FancyArrowPatch(a, b, arrowstyle='-|>', mutation_scale=5.5, lw=0.7, shrinkA=0, shrinkB=0.6,
                                             color=COLORS[e['color']][0], zorder=3,
                                             linestyle=(0, (3, 2)) if e['dashed'] else '-'))
                if e['label']:
                    up = abs(b[0] - a[0]) < abs(b[1] - a[1])
                    ax.text((a[0] + b[0]) / 2 + (5 if up else 0), (a[1] + b[1]) / 2 - (0 if up else 4), e['label'],
                            fontsize=PT['edge'], ha='left' if up else 'center', va='center', color=INK, zorder=6)
                segs.append((s, d, a, b))
    return segs


def crossings(segs, rect):
    """Arrows whose straight line runs through a part other than its own two."""
    out = []
    for s, d, a, b in segs:
        n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
        pts = [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)]
        for k, (x, y, w, h) in rect.items():
            if k not in (s, d) and any(x + 1 < px < x + w - 1 and y + 1 < py < y + h - 1 for px, py in pts):
                out.append(f'the arrow {s} -> {d} crosses {k}')
    return out


def draw(spec, geo, base):
    """Write base.pdf, base.svg and base.png. Returns the arrows drawn and the characters no font had."""
    W, H = geo['W'], geo['H']
    fig = plt.figure(figsize=(W / 72, H / 72))
    ax = fig.add_axes((0, 0, 1, 1))
    ax.set_xlim(0, W)
    ax.set_ylim(H, 0)
    ax.axis('off')
    for k, (x0, y0, pw) in geo['panels'].items():
        draw_band(ax, spec['panel'][k], x0, y0, pw)
    segs = draw_edges(ax, spec, geo['rect'])
    for nid, n in spec['nodes'].items():
        draw_node(ax, n, geo['rect'][nid])
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter('always')
        fig.savefig(base + '.pdf', metadata={'CreationDate': None})
        fig.savefig(base + '.svg', metadata={'Date': None})
        fig.savefig(base + '.png', dpi=300)
    plt.close(fig)
    return segs, sorted({chr(int(c)) for w in caught for c in re.findall(r'Glyph (\d+) .*?missing from', str(w.message))})


def numbers(s):
    out = set()
    for m in NUMBER.findall(s):
        x = m.replace(',', '')
        for v in (x.split('.') if x.count('.') > 1 else [x]):
            if v:
                f = float(v)
                out.add(str(int(f)) if f.is_integer() else repr(f))
    return out


def label_text(spec):
    """Every text that a figure shows, except badges, ids and the width."""
    out = [p['title'] for p in spec['panel'].values()] + [t for p in spec['panel'].values() for _, t in p['legend']]
    out += [t for n in spec['nodes'].values() for t in n['texts'] + [n['opts'].get('w', '')]]
    return ' '.join(out + [e['label'] for e in spec['edges']])


def main(argv):
    if len(argv) != 2:
        print('usage: aitf_fig.py <document>', file=sys.stderr)
        return 2
    doc = argv[1]
    try:
        with open(doc, encoding='utf-8') as f:
            text = f.read()
    except (OSError, UnicodeDecodeError) as e:
        print(f'cannot read {doc}: {e}', file=sys.stderr)
        return 2
    blocks = list(FENCE.finditer(text))
    if not blocks:
        print(f'no aitf-fig block in {doc}')
        return 0
    have = {f.name for f in font_manager.fontManager.ttflist}
    rcParams.update({'font.family': [f for f in FONTS if f in have] or ['DejaVu Sans'], 'mathtext.fontset': 'stixsans',
                     'pdf.fonttype': 42, 'ps.fonttype': 42, 'svg.fonttype': 'none', 'svg.hashsalt': 'aitf'})
    prose = numbers(FENCE.sub('', text))
    out_dir = os.path.join(os.path.dirname(doc), 'figures')
    stem = os.path.splitext(os.path.basename(doc))[0]
    failed = False
    for n, m in enumerate(blocks, 1):
        spec, errs = parse(m.group(1).split('\n'))
        geo = None if errs else layout(spec, errs)
        if errs:
            failed = True
            for ln, reason in sorted(set(errs)):
                print(f'FAILED  figure {n}  line {ln}: {reason}')
            continue
        os.makedirs(out_dir, exist_ok=True)
        base = os.path.join(out_dir, f'{stem}-{n}')
        segs, missing = draw(spec, geo, base)
        print(f'ok      figure {n}  {round(geo["W"] / MM)} x {round(geo["H"] / MM)} mm  {base}.pdf (also .svg and .png)')
        for ln, c in sorted((nd['line'], c) for nd in spec['nodes'].values() for c in nd['checks']):
            print(f'check   figure {n}  line {ln}: {c}')
        extra = sorted(numbers(label_text(spec)) - prose, key=float)
        if extra:
            print(f'check   figure {n}  numbers not in the text: {", ".join(extra)}')
        for c in crossings(segs, geo['rect']):
            print(f'check   figure {n}  {c}')
        if missing:
            print(f'check   figure {n}  no font on this computer has {" ".join(missing)}: install one that has them')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
