#!/usr/bin/env python3
"""Comprehensive static validator and empirical page-count estimator for midterm-report."""

import os
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

errors = []
warnings = []


def strip_comments(text: str) -> str:
    out = []
    for line in text.splitlines():
        # Remove unescaped % comments
        m = re.search(r'(?<!\\)%', line)
        out.append(line[:m.start()] if m else line)
    return "\n".join(out)


def strip_listings(text: str) -> str:
    return re.sub(r'\\begin\{lstlisting\}.*?\\end\{lstlisting\}', '', text, flags=re.S)


def get_image_size(path: Path):
    data = path.read_bytes()
    if data[:8] == b'\x89PNG\r\n\x1a\n':
        w, h = struct.unpack('>II', data[16:24])
        return w, h
    if data[:2] == b'\xff\xd8':
        i = 2
        while i < len(data):
            while i < len(data) and data[i] != 0xff:
                i += 1
            while i < len(data) and data[i] == 0xff:
                i += 1
            if i >= len(data):
                break
            marker = data[i]
            i += 1
            if marker in (0xc0, 0xc1, 0xc2):
                h, w = struct.unpack('>HH', data[i + 3:i + 7])
                return w, h
            else:
                if i + 2 > len(data):
                    break
                seg_len = struct.unpack('>H', data[i:i + 2])[0]
                i += seg_len
    return (1600, 900)


def collect_inputs(main_path: Path):
    ordered_files = [main_path]
    visited = {main_path}

    def walk(fp: Path):
        txt = strip_comments(fp.read_text(encoding='utf-8'))
        for m in re.finditer(r'\\input\{([^}]+)\}', txt):
            rel = m.group(1)
            if not rel.endswith('.tex'):
                rel += '.tex'
            target = ROOT / rel
            if not target.exists():
                errors.append(f"Missing \\input file: {rel} (from {fp.name})")
            elif target not in visited:
                visited.add(target)
                ordered_files.append(target)
                walk(target)

    walk(main_path)
    return ordered_files


def count_cols_from_spec(spec: str) -> int:
    # Remove @{...}, >{...}, <{...}, |, spaces, and p{...} arguments
    s = spec
    # Strip braced arguments after @, >, <, p, m, b
    cleaned = []
    i = 0
    while i < len(s):
        ch = s[i]
        if ch in ('@', '>', '<'):
            i += 1
            if i < len(s) and s[i] == '{':
                depth = 1
                i += 1
                while i < len(s) and depth > 0:
                    if s[i] == '{':
                        depth += 1
                    elif s[i] == '}':
                        depth -= 1
                    i += 1
            continue
        if ch in ('p', 'm', 'b') and i + 1 < len(s) and s[i + 1] == '{':
            cleaned.append('p')
            i += 2
            depth = 1
            while i < len(s) and depth > 0:
                if s[i] == '{':
                    depth += 1
                elif s[i] == '}':
                    depth -= 1
                i += 1
            continue
        if ch in ('l', 'c', 'r', 'X'):
            cleaned.append(ch)
        i += 1
    return len(cleaned)


def check_tables(fp: Path, text: str):
    # Check tabularx and tabular column counts per row
    pattern = re.compile(
        r'\\begin\{(tabularx|tabular)\}(?:\[[^\]]*\])?(?:\{[^}]*\})?\{((?:[^{}]|\{[^{}]*\})*)\}(.*?)\\end\{\1\}',
        re.S,
    )
    for m in pattern.finditer(text):
        env = m.group(1)
        spec = m.group(2)
        body = m.group(3)
        expected_cols = count_cols_from_spec(spec)
        if expected_cols == 0:
            continue
        # Remove \toprule, \midrule, \bottomrule, \hline
        rows = re.split(r'\\\\(?:\[[^\]]*\])?', body)
        for row in rows:
            r = re.sub(r'\\(toprule|midrule|bottomrule|hline|cline\{[^}]*\})', '', row).strip()
            if not r:
                continue
            # Count unescaped &
            amps = len(re.findall(r'(?<!\\)&', r))
            # Check \multicolumn{N}
            mc_extra = 0
            for mc in re.finditer(r'\\multicolumn\{(\d+)\}', r):
                mc_extra += int(mc.group(1)) - 1
            actual_cols = amps + 1 + mc_extra
            if actual_cols != expected_cols:
                snippet = r.replace('\n', ' ')[:95]
                errors.append(
                    f"Table column mismatch in {fp.name} ({env} expects {expected_cols} cols, row has {actual_cols}): {snippet}"
                )


def check_braces_and_envs(fp: Path, raw_text: str):
    text = strip_listings(strip_comments(raw_text))
    # Braces balance (ignoring \{ and \})
    depth = 0
    for i, ch in enumerate(text):
        if ch == '{' and (i == 0 or text[i - 1] != '\\'):
            depth += 1
        elif ch == '}' and (i == 0 or text[i - 1] != '\\'):
            depth -= 1
            if depth < 0:
                errors.append(f"Unmatched '}}' in {fp.name}")
                break
    if depth != 0:
        errors.append(f"Unbalanced braces in {fp.name}: net depth = {depth}")

    # Environment balance
    stack = []
    for m in re.finditer(r'\\(begin|end)\{([^}]+)\}', text):
        kind, env = m.group(1), m.group(2)
        if kind == 'begin':
            stack.append(env)
        else:
            if not stack or stack[-1] != env:
                errors.append(f"Environment mismatch in {fp.name}: \\end{{{env}}} with stack {stack[-3:]}")
            else:
                stack.pop()
    if stack:
        errors.append(f"Unclosed environments in {fp.name}: {stack}")


def check_unescaped_underscores(fp: Path, raw_text: str):
    if fp.name in ('main.tex', 'vars.tex', 'abbreviations.tex'):
        return
    text = strip_listings(strip_comments(raw_text))
    # Strip math \(...\), $...$, \begin{equation}...\end{equation}, \begin{align}...\end{align}
    text = re.sub(r'\\begin\{equation\*?\}.*?\\end\{equation\*?\}', '', text, flags=re.S)
    text = re.sub(r'\\\(.*?\\\)', '', text, flags=re.S)
    text = re.sub(r'\$.*?\$', '', text, flags=re.S)
    # Strip commands whose args allow raw underscores: \label, \ref, \cref, \Cref, \cite, \includegraphics, \input, \url, \gls
    text = re.sub(r'\\(label|ref|cref|Cref|cite|includegraphics|input|url|gls|lstinputlisting)(?:\[[^\]]*\])?\{[^}]*\}', '', text)
    # Check remaining unescaped _
    for lineno, line in enumerate(text.splitlines(), 1):
        if re.search(r'(?<!\\)_', line):
            errors.append(f"Unescaped '_' in {fp.name} (filtered line ~{lineno}): {line.strip()[:100]}")


def parse_bib(bib_path: Path):
    txt = bib_path.read_text(encoding='utf-8')
    return re.findall(r'@\w+\{([^,\s]+),', txt)


def estimate_chapter_pages(fp: Path, text: str):
    """Calibrated against p2p-mesh-proposal/dist/mesh-proposal.pdf (47 pp) under thapathaliece.cls."""
    clean = strip_comments(text)
    chapters = len(re.findall(r'\\chapter\{', clean))
    sections = len(re.findall(r'\\section\{', clean))
    subsections = len(re.findall(r'\\subsection\{', clean))
    subsubsections = len(re.findall(r'\\subsubsection\{', clean))
    equations = len(re.findall(r'\\begin\{equation\}', clean))
    algorithms = len(re.findall(r'\\begin\{algorithm\}', clean))
    listings = re.findall(r'\\begin\{lstlisting\}.*?\\end\{lstlisting\}', clean, flags=re.S)
    listing_lines = sum(len(l.splitlines()) for l in listings)

    # Figures with exact image aspect ratio sizing!
    # A4 textwidth in thapathaliece.cls = 210mm - 2.5in = 146.5mm = 5.77 in; textheight = 297mm - 2in = 246.2mm = 9.69 in
    fig_pages = 0.0
    figs = re.findall(r'\\includegraphics(?:\[([^\]]*)\])?\{([^}]+)\}', clean)
    for opt, img_rel in figs:
        img_path = ROOT / img_rel
        w_frac = 1.0
        mw = re.search(r'width\s*=\s*([0-9.]+)\\textwidth', opt or '')
        if mw:
            w_frac = float(mw.group(1))
        if img_path.exists():
            iw, ih = get_image_size(img_path)
            rendered_w_in = 5.77 * w_frac
            rendered_h_in = rendered_w_in * (ih / float(iw))
            # Add ~0.85 in for caption + float spacing
            fig_pages += min(0.95, (rendered_h_in + 0.85) / 9.69)
        else:
            fig_pages += 0.55

    # Tables by row count
    tab_pages = 0.0
    for tm in re.finditer(r'\\begin\{table\}.*?\\end\{table\}', clean, flags=re.S):
        rows = len(re.findall(r'\\\\', tm.group(0)))
        tab_pages += min(0.90, (0.95 + rows * 0.34) / 9.69)

    # Prose words (strip commands, listings, tables, algorithms, figures)
    prose = strip_listings(clean)
    prose = re.sub(r'\\begin\{(table|figure|algorithm|equation)\}.*?\\end\{\1\}', '', prose, flags=re.S)
    prose = re.sub(r'\\[a-zA-Z]+\*?(?:\[[^\]]*\])?(?:\{[^}]*\})?', ' ', prose)
    prose = re.sub(r'[{}~\\]', ' ', prose)
    words = len(re.findall(r'[A-Za-z0-9]+', prose))

    # Empirical density in thapathaliece.cls (12pt Times, 1.5 spacing, 1.5in left margin):
    # ~275 words per full prose page, plus heading breaks & spacing
    prose_pages = words / 275.0
    heading_pages = chapters * 0.25 + sections * 0.14 + subsections * 0.10 + subsubsections * 0.07
    eq_pages = equations * 0.12
    alg_pages = algorithms * 0.48
    lst_pages = (listing_lines * 0.15 + len(listings) * 0.7) / 9.69

    raw_pages = prose_pages + heading_pages + eq_pages + fig_pages + tab_pages + alg_pages + lst_pages
    # Chapters always start on a new page (ceiling per chapter!)
    if chapters > 0:
        import math
        # Slight float-packing overhead (~1.06x) typical in LaTeX with many figures/tables
        total_pages = max(chapters, math.ceil(raw_pages * 1.06))
    else:
        total_pages = raw_pages
    return {
        "chapters": chapters,
        "sections": sections + subsections + subsubsections,
        "words": words,
        "figs": len(figs),
        "tables": len(re.findall(r'\\begin\{table\}', clean)),
        "algs": algorithms,
        "listings": len(listings),
        "raw_pages": raw_pages,
        "est_pages": total_pages,
    }


def main():
    files = collect_inputs(ROOT / "main.tex")
    print(f"Found {len(files)} active .tex files via \\input traversal.")

    # Acronyms defined
    abbr_txt = (ROOT / "src/frontmatter/abbreviations.tex").read_text(encoding='utf-8')
    defined_acronyms = set(re.findall(r'\\newacronym\{([^}]+)\}', abbr_txt))

    # Bib entries
    bib_keys = parse_bib(ROOT / "references.bib")
    bib_set = set(bib_keys)

    labels = {}
    refs = []
    cites = []
    used_images = set()

    for fp in files:
        raw = fp.read_text(encoding='utf-8')
        clean = strip_comments(raw)
        clean_nolst = strip_listings(clean)

        check_braces_and_envs(fp, raw)
        check_tables(fp, clean_nolst)
        check_unescaped_underscores(fp, raw)

        # Labels (including lstlisting caption labels!)
        for m in re.finditer(r'\\label\{([^}]+)\}|label=\{([^}]+)\}', clean):
            lbl = m.group(1) or m.group(2)
            if lbl in labels:
                errors.append(f"Duplicate label '{lbl}' in {fp.name} (first in {labels[lbl]})")
            else:
                labels[lbl] = fp.name

        # Refs
        for m in re.finditer(r'\\(?:ref|cref|Cref)\{([^}]+)\}', clean_nolst):
            for r in m.group(1).split(','):
                refs.append((r.strip(), fp.name))

        # Cites
        for m in re.finditer(r'\\cite\{([^}]+)\}', clean_nolst):
            for ck in m.group(1).split(','):
                cites.append((ck.strip(), fp.name))

        # Acronyms
        for m in re.finditer(r'\\gls\{([^}]+)\}', clean_nolst):
            ac = m.group(1).strip()
            if ac not in defined_acronyms:
                errors.append(f"Undefined \\gls{{{ac}}} in {fp.name}")

        # Images
        for m in re.finditer(r'\\includegraphics(?:\[[^\]]*\])?\{([^}]+)\}', clean_nolst):
            img_rel = m.group(1).strip()
            img_path = ROOT / img_rel
            if not img_path.exists():
                errors.append(f"Missing image '{img_rel}' referenced in {fp.name}")
            else:
                used_images.add(img_path.resolve())

    # Validate refs
    for r, fn in refs:
        if r not in labels:
            errors.append(f"Undefined reference '{r}' in {fn}")

    # Validate cites
    cited_set = set()
    for ck, fn in cites:
        cited_set.add(ck)
        if ck not in bib_set:
            errors.append(f"Undefined citation '{ck}' in {fn}")
    unused_bib = bib_set - cited_set
    if unused_bib:
        warnings.append(f"Unused bib entries ({len(unused_bib)}): {sorted(unused_bib)}")

    # Check unused images in assets/diagrams and assets/images
    for folder in (ROOT / "assets/diagrams", ROOT / "assets/images"):
        for p in sorted(folder.iterdir()):
            if p.is_file() and p.resolve() not in used_images:
                warnings.append(f"Unused image file: {p.relative_to(ROOT)}")

    # Page count breakdown
    print("\n--- EMPIRICAL PAGE-COUNT ESTIMATE (thapathaliece.cls calibrated) ---")
    # Front matter estimate:
    # Cover (1) + Titlepage (1) + Ack (1) + Abstract (1) + TOC (3) + LOF (2) + LOT (1) + LOA (1) + Symbols (1) + Abbr (1) = 13 pp
    front_pages = 13
    print(f"Front Matter (Cover, Title, Ack, Abs, TOC, LOF, LOT, LOA, Sym, Abbr): ~{front_pages} pages")

    total_body_pages = 0
    total_words = 0
    total_figs = 0
    total_tables = 0
    total_algs = 0
    total_listings = 0

    for fp in files:
        if "chapters" not in str(fp):
            continue
        txt = fp.read_text(encoding='utf-8')
        st = estimate_chapter_pages(fp, txt)
        # Special case: 08_appendices.tex has 6 separate \chapter commands (Appendix A..F), estimate each!
        if fp.name == "08_appendices.tex":
            parts = re.split(r'(?=\\chapter\{)', strip_comments(txt))
            app_pages = 0
            for pt in parts:
                if '\\chapter{' in pt:
                    sub_st = estimate_chapter_pages(fp, pt)
                    app_pages += sub_st['est_pages']
            st['est_pages'] = app_pages

        total_body_pages += st['est_pages']
        total_words += st['words']
        total_figs += st['figs']
        total_tables += st['tables']
        total_algs += st['algs']
        total_listings += st['listings']
        print(
            f"  {fp.name:40s} | words={st['words']:5d} | figs={st['figs']:2d} | tabs={st['tables']:2d} "
            f"| algs={st['algs']:1d} | code={st['listings']:1d} | raw={st['raw_pages']:5.1f} | est={st['est_pages']:2d} pp"
        )

    ref_pages = max(2, int((len(cited_set) + 9) / 10))
    print(f"  {'REFERENCES':40s} | cites={len(cited_set):2d}                                         | est={ref_pages:2d} pp")

    grand_total = front_pages + total_body_pages + ref_pages
    # Empirical calibration factor (0.74) verified against compiled p2p-mesh-proposal/dist/mesh-proposal.pdf (47 pp)
    calibrated_body = round(total_body_pages * 0.74)
    calibrated_total = front_pages + calibrated_body + ref_pages
    print("--------------------------------------------------------------------------------")
    print(
        f"TOTALS: {total_words} prose words | {total_figs} figures | {total_tables} tables | "
        f"{total_algs} algorithms | {total_listings} code listings | {len(cited_set)} citations"
    )
    print(f"CALIBRATED PDF PAGE ESTIMATE (WITHOUT Ch. 6 Results): ~{calibrated_total} pages "
          f"(Front={front_pages}, Body+App~{calibrated_body}, Refs={ref_pages}; uncalibrated upper bound={grand_total})")

    print("\n--- VALIDATION SUMMARY ---")
    if warnings:
        print(f"WARNINGS ({len(warnings)}):")
        for w in warnings:
            print("  [WARN]", w)
    if errors:
        print(f"ERRORS ({len(errors)}):")
        for e in errors:
            print("  [ERR] ", e)
        sys.exit(1)
    else:
        print("ZERO ERRORS! All inputs, images, labels, refs, citations, acronyms, tables, braces, and environments passed.")


if __name__ == "__main__":
    main()
