#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""build-guide.py: turn the user guide (docs/guide/*.md) into guide.json for
photon-guide, the in-OS viewer.

    build-guide.py <guide dir> <out.json>

The Markdown is the one source: GitHub renders the same files in the repo.
Only the subset the guide uses is understood, and anything else fails the
build rather than showing up wrong:

  a header between --- lines (title, eyebrow, summary, page, code), # title,
  ## and ### headings, paragraphs, - lists, 1. lists, ``` code blocks,
  | tables |, and GitHub callouts (> [!NOTE] / TIP / IMPORTANT / WARNING /
  CAUTION). Inline: **bold**, *italic*, `code`, [links](...).

Inline text becomes the small HTML subset Qt's rich text draws; <code> is left
as is for the viewer to colour from the active Look.
"""
import html
import json
import pathlib
import re
import sys

CALLOUTS = ("NOTE", "TIP", "IMPORTANT", "WARNING", "CAUTION")


def die(path, n, msg):
    sys.exit(f"build-guide: {path.name}:{n}: {msg}")


def link(target):
    """Chapter links become guide:<id>[#anchor]; anything else stays."""
    m = re.fullmatch(r"(?:\./)?(\d\d-[a-z0-9-]+)\.md(#[\w-]+)?", target)
    if m:
        return "guide:" + m.group(1) + (m.group(2) or "")
    if target.startswith("../"):   # repo docs, not shipped: point at GitHub
        return "https://github.com/TheRoben-Dev/Photon-Arch/blob/main/docs/" + target[3:]
    return target


def inline(text):
    codes = []

    def keep(m):
        codes.append(html.escape(m.group(1), quote=False))
        return f"\x00{len(codes) - 1}\x00"

    text = re.sub(r"`([^`]+)`", keep, text)
    text = html.escape(text, quote=False)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)",
                  lambda m: f'<a href="{html.escape(link(m.group(2)))}">{m.group(1)}</a>', text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<i>\1</i>", text)
    text = re.sub(r"\x00(\d+)\x00", lambda m: "<code>" + codes[int(m.group(1))] + "</code>", text)
    return text


def plain(text):
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)
    return re.sub(r"[*`]", "", text)


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", plain(text).lower()).strip("-")


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def chapter(path):
    lines = path.read_text(encoding="utf-8").split("\n")
    meta, i = {}, 0
    if lines and lines[0] == "---":
        i = 1
        while i < len(lines) and lines[i] != "---":
            k, _, v = lines[i].partition(":")
            meta[k.strip()] = v.strip()
            i += 1
        i += 1
    for k in ("title", "eyebrow", "summary", "code"):
        if not meta.get(k):
            die(path, 1, f"the header needs '{k}'")

    blocks, sections, para = [], [], []
    h2 = 0

    def text_of(s):   # search text goes to the section it sits in
        if sections:
            sections[-1]["text"] = (sections[-1]["text"] + " " + re.sub(r"\s+", " ", plain(s))).strip()

    def flush():
        if para:
            t = " ".join(para)
            blocks.append({"t": "p", "html": inline(t)})
            text_of(t)
            para.clear()

    while i < len(lines):
        n, line = i + 1, lines[i]
        s = line.strip()
        if not s:
            flush(); i += 1; continue
        if s.startswith("```"):
            flush()
            lang, body = s[3:].strip(), []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                body.append(lines[i]); i += 1
            if i == len(lines):
                die(path, n, "code block never ends")
            blocks.append({"t": "code", "lang": lang or "text", "text": "\n".join(body)})
            text_of(" ".join(body))
            i += 1; continue
        m = re.match(r"(#{1,3}) (.+)", s)
        if m:
            flush()
            level, title = len(m.group(1)), m.group(2).strip()
            if level == 1:
                if title != meta["title"]:
                    die(path, n, "the # title differs from the header's title")
            elif level == 2:
                h2 += 1
                blocks.append({"t": "h2", "id": slug(title), "n": h2, "text": plain(title)})
                sections.append({"id": slug(title), "title": plain(title), "text": ""})
            else:
                blocks.append({"t": "h3", "id": slug(title), "text": plain(title)})
                text_of(title)
            i += 1; continue
        if s.startswith(">"):
            flush()
            quote = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                quote.append(lines[i].strip()[1:].strip()); i += 1
            m = re.fullmatch(r"\[!(\w+)\]", quote[0])
            if not m or m.group(1) not in CALLOUTS:
                die(path, n, "only GitHub callouts (> [!NOTE] ...) are supported")
            body = " ".join(q for q in quote[1:] if q)
            blocks.append({"t": "callout", "kind": m.group(1).lower(), "html": inline(body)})
            text_of(body)
            continue
        if s.startswith("|"):
            flush()
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append(cells(lines[i])); i += 1
            if len(rows) < 2 or not all(re.fullmatch(r":?-+:?", c) for c in rows[1]):
                die(path, n, "a table needs a header and a --- line")
            head, body = rows[0], rows[2:]
            if any(len(r) != len(head) for r in body):
                die(path, n, "table rows differ in length")
            blocks.append({"t": "table", "head": [inline(c) for c in head],
                           "rows": [[inline(c) for c in r] for r in body]})
            text_of(" ".join(" ".join(r) for r in body))
            continue
        m = re.match(r"(- |(\d+)\. )(.*)", s)
        if m and line == line.lstrip():
            flush()
            ordered = m.group(2) is not None
            items, start = [], int(m.group(2) or 1)
            while i < len(lines):
                m2 = re.match(r"(- |(\d+)\. )(.*)", lines[i])
                if not m2 or (m2.group(2) is not None) != ordered:
                    break
                items.append(m2.group(3)); i += 1
                while i < len(lines) and lines[i].startswith("   ") and lines[i].strip():
                    items[-1] += " " + lines[i].strip(); i += 1
            blocks.append({"t": "ol" if ordered else "ul", "start": start,
                           "items": [inline(x) for x in items]})
            text_of(" ".join(items))
            continue
        if s.startswith(("<", "#")):
            die(path, n, "raw HTML and deeper headings are not supported")
        para.append(s)
        i += 1
    flush()

    # The paragraph under the title is the chapter's lede.
    if blocks and blocks[0]["t"] == "p":
        blocks[0]["t"] = "lede"
    intro = " ".join(plain(b.get("html", "")) for b in blocks[:1])
    return {
        "id": path.stem,
        "n": int(path.stem[:2]),
        "title": meta["title"],
        "eyebrow": meta["eyebrow"],
        "summary": meta["summary"],
        "page": meta.get("page", ""),
        "code": meta["code"],
        "blocks": blocks,
        "sections": [{"id": "", "title": meta["title"], "text": meta["summary"] + " " + re.sub("<[^>]+>", "", intro)}] + sections,
    }


def main():
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    chapters = [chapter(p) for p in sorted(src.glob("[0-9][0-9]-*.md"))]
    if not chapters:
        sys.exit(f"build-guide: no chapters in {src}")
    ids = {c["id"] for c in chapters}
    for c in chapters:
        for b in c["blocks"]:
            for h in [b.get("html", "")] + b.get("items", []) + sum(b.get("rows", []), []):
                for target in re.findall(r'href="guide:([\w-]+)', h):
                    if target not in ids:
                        sys.exit(f"build-guide: {c['id']}: link to a missing chapter '{target}'")
    out.write_text(json.dumps({"chapters": chapters}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"build-guide: {len(chapters)} chapters, {sum(len(c['blocks']) for c in chapters)} blocks")


if __name__ == "__main__":
    main()
