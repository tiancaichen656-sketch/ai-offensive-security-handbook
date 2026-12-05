#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HackTricks HTML -> clean Markdown (main content only)."""
import os
import re
import sys
from bs4 import BeautifulSoup, NavigableString, Tag

SRC = r"C:\Users\22627\Desktop\deepseek\intel\web\hacktricks\pages\AI"
DST = r"C:\Users\22627\Desktop\deepseek\repos\ai-offensive-security-handbook\08-raw"

DROP_TAGS = {
    "script", "style", "nav", "header", "footer", "svg", "noscript",
    "button", "form", "iframe", "aside",
}


def pick_root(soup):
    for sel in [
        ("main", {"id": "main-content"}),
        ("main", {}),
        ("article", {}),
        ("div", {"class": "content"}),
    ]:
        node = soup.find(sel[0], attrs=sel[1]) if sel[1] else soup.find(sel[0])
        if node:
            return node
    return soup.body or soup


def clean(node):
    for t in node.find_all(list(DROP_TAGS)):
        t.decompose()
    # HackTricks 内联广告块
    BOILER = (
        "HackTricks Training", "subscription plans", "Discord group",
        "telegram group", "hacktricks_live", "submitting PRs to the",
        "Explore all courses", "Learn & practice hacking",
    )
    for t in node.find_all(True):
        if not getattr(t, "attrs", None):
            continue
        cls = " ".join(t.get("class") or [])
        if any(k in cls for k in ("admonition-sponsored", "sponsor", "hacktricks-training")):
            t.decompose()
            continue
        txt = t.get_text()
        if len(txt) < 900 and any(b in txt for b in BOILER):
            t.decompose()


def inline(el):
    out = []
    for child in el.children:
        if isinstance(child, NavigableString):
            out.append(str(child))
        elif isinstance(child, Tag):
            n = child.name
            txt = inline(child)
            if n in ("code", "kbd", "samp"):
                out.append("`" + txt.strip() + "`")
            elif n == "strong" or n == "b":
                out.append("**" + txt.strip() + "**")
            elif n in ("em", "i"):
                out.append("*" + txt.strip() + "*")
            elif n == "a":
                href = child.get("href", "")
                t = txt.strip()
                if t and href and not href.startswith("#"):
                    out.append(f"[{t}]({href})")
                else:
                    out.append(t)
            elif n == "br":
                out.append("\n")
            else:
                out.append(txt)
    return "".join(out)


def to_md(node, depth=0):
    lines = []
    for child in node.children:
        if isinstance(child, NavigableString):
            s = str(child).strip()
            if s:
                lines.append(s)
            continue
        if not isinstance(child, Tag):
            continue
        n = child.name

        if n in DROP_TAGS:
            continue

        if n in ("h1", "h2", "h3", "h4", "h5", "h6"):
            lvl = int(n[1])
            lines.append("")
            lines.append("#" * lvl + " " + inline(child).strip())
            lines.append("")

        elif n == "pre":
            code = child.get_text()
            lang = ""
            c = child.find("code")
            if c:
                cls = " ".join(c.get("class") or [])
                m = re.search(r"language-([\w+-]+)", cls)
                if m:
                    lang = m.group(1)
                code = c.get_text()
            code = code.rstrip("\n")
            lines.append("")
            lines.append("```" + lang)
            lines.append(code)
            lines.append("```")
            lines.append("")

        elif n in ("ul", "ol"):
            lines.append("")
            i = 1
            for li in child.find_all("li", recursive=False):
                bullet = f"{i}." if n == "ol" else "-"
                body = " ".join(inline(li).split())
                sub = li.find(["ul", "ol"])
                if sub:
                    sub.extract()
                    body = " ".join(inline(li).split())
                lines.append(f"{bullet} {body}")
                if sub:
                    for sli in sub.find_all("li", recursive=False):
                        lines.append("  - " + " ".join(inline(sli).split()))
                i += 1
            lines.append("")

        elif n == "table":
            lines.append("")
            rows = child.find_all("tr")
            if rows:
                header = [(" ".join(inline(c).split())) for c in rows[0].find_all(["th", "td"])]
                lines.append("| " + " | ".join(header) + " |")
                lines.append("| " + " | ".join("---" for _ in header) + " |")
                for r in rows[1:]:
                    cells = [(" ".join(inline(c).split())).replace("|", "\\|") for c in r.find_all(["th", "td"])]
                    lines.append("| " + " | ".join(cells) + " |")
            lines.append("")

        elif n == "blockquote":
            body = " ".join(inline(child).split())
            lines.append("")
            lines.append("> " + body)
            lines.append("")

        elif n in ("p", "div", "section"):
            body = " ".join(inline(child).split()) if not child.find(["pre", "ul", "ol", "table", "h1", "h2", "h3"]) else ""
            if body:
                lines.append("")
                lines.append(body)
            else:
                lines.extend(to_md(child, depth + 1))

        else:
            body = " ".join(inline(child).split())
            if body:
                lines.append("")
                lines.append(body)

    return lines


def convert(path):
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        html = f.read()
    soup = BeautifulSoup(html, "lxml")
    title_tag = soup.find("title")
    title = title_tag.get_text().strip() if title_tag else os.path.basename(path)
    title = re.sub(r"\s*-\s*HackTricks\s*$", "", title).strip()

    root = pick_root(soup)
    clean(root)
    lines = to_md(root)

    # collapse blank runs
    text = "\n".join(lines)
    text = re.sub(r"\n{3,}", "\n\n", text)
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = text.strip()

    # 去掉正文首个重复的 H1
    dup = "# " + title + "\n"
    if text.startswith(dup):
        text = text[len(dup):].lstrip()

    fm = f"# {title}\n\n"
    return title, fm + text + "\n"


def main():
    os.makedirs(DST, exist_ok=True)
    files = sorted([f for f in os.listdir(SRC) if f.endswith(".html")])
    index = []
    for f in files:
        title, md = convert(os.path.join(SRC, f))
        out = os.path.join(DST, f.replace(".html", ".md"))
        with open(out, "w", encoding="utf-8") as fh:
            fh.write(md)
        index.append((f.replace(".html", ".md"), title, len(md)))
        print(f"  {f.replace('.html','.md'):60} {len(md):7} chars  | {title[:50]}")
    print(f"\ntotal: {len(index)} files -> {DST}")


if __name__ == "__main__":
    main()
