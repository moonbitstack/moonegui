#!/usr/bin/env python3
# Copyright 2026 Leo Cheng
# SPDX-License-Identifier: Apache-2.0
"""Generate docs/api.html from the template, interface files and doc comments, and
refresh the statistics spans on every generated page."""

import html
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / "scripts" / "templates" / "api.template.html"
OUT = ROOT / "docs" / "api.html"
DOCS = ROOT / "docs"

DECL_SRC = re.compile(
    r"^pub(?:\([a-z]+\))?\s+(?:fn(?:\[[^\]]*\])?|let|struct|enum|suberror|trait|type)\s+"
    r"([A-Za-z_]\w*(?:::[A-Za-z_]\w*)?)"
)
IMPL_SRC = re.compile(
    r"^pub\s+impl(?:\[[^\]]*\])?\s+.+?\bfor\s+([A-Za-z_]\w*)\s+with\s+fn\s+([A-Za-z_]\w*)"
)
KEY_RE = re.compile(
    r"^pub(?:\([a-z]+\))?\s+(?:fn(?:\[[^\]]*\])?|let|struct|enum|suberror|trait|type|impl(?:\[[^\]]*\])?)\s+"
    r"([A-Za-z_]\w*(?:::[A-Za-z_]\w*)?)"
)


def read_meta():
    mod = (ROOT / "moon.mod").read_text(encoding="utf-8")
    name = re.search(r'^name\s*=\s*"([^"]+)"', mod, re.M).group(1)
    version = re.search(r'^version\s*=\s*"([^"]+)"', mod, re.M).group(1)
    return name, version


def collect_docs(folder: Path):
    docs = {}
    for path in sorted(folder.glob("*.mbt")):
        if path.name.endswith(("_test.mbt", "_wbtest.mbt")):
            continue
        pending = []
        for line in path.read_text(encoding="utf-8").splitlines():
            s = line.strip()
            if s == "///|":
                pending = []
                continue
            if s.startswith("///"):
                pending.append(s[3:].strip())
                continue
            if s.startswith("#"):
                continue
            if not pending:
                continue
            m = DECL_SRC.match(s)
            if m:
                keep = [p for p in pending if p and not p.startswith("```")]
                if keep:
                    docs[m.group(1)] = " ".join(keep)
                pending = []
                continue
            im = IMPL_SRC.match(s)
            if im:
                keep = [p for p in pending if p and not p.startswith("```")]
                if keep:
                    docs[f"{im.group(1)}::{im.group(2)}"] = " ".join(keep)
            pending = []
    return docs


def parse_mbti(mbti_path: Path):
    lines = mbti_path.read_text(encoding="utf-8").splitlines()
    entries = []
    i = 0
    n = len(lines)
    while i < n:
        line = lines[i]
        if not line.startswith("pub"):
            i += 1
            continue
        block = [line]
        # A type declaration opens a brace block that runs to its closing brace.
        if "{" in line and line.rstrip().split("{", 1)[1].strip() != "":
            depth = line.count("{") - line.count("}")
            while depth > 0 and i + 1 < n:
                i += 1
                block.append(lines[i])
                depth += lines[i].count("{") - lines[i].count("}")
        elif line.rstrip().endswith("{"):
            depth = 1
            while depth > 0 and i + 1 < n:
                i += 1
                block.append(lines[i])
                depth += lines[i].count("{") - lines[i].count("}")
        key_match = KEY_RE.match(line)
        key = key_match.group(1) if key_match else line
        entries.append({"key": key, "lines": block})
        i += 1
    return entries


def collect_packages(mod_name: str):
    src = ROOT / "src"
    packages = []
    for mbti in sorted(src.rglob("pkg.generated.mbti")):
        rel = mbti.parent.relative_to(src).as_posix()
        parts = rel.split("/")
        if "examples" in parts or "internal" in parts or "snippet_check" in parts:
            continue
        if rel == ".":
            pkg_name = mod_name
            slug = "pkg-root"
        else:
            pkg_name = f"{mod_name}/{rel}"
            slug = "pkg-" + rel.replace("/", "-")
        entries = parse_mbti(mbti)
        docs = collect_docs(mbti.parent)
        packages.append((pkg_name, slug, entries, docs))
    packages.sort(key=lambda item: item[0])
    return packages


def esc(text: str) -> str:
    return html.escape(text, quote=False)


def render_sections(packages):
    parts = []
    for pkg_name, slug, entries, docs in packages:
        rows = []
        for item in entries:
            sig = esc("\n".join(item["lines"]))
            doc = docs.get(item["key"], "")
            doc_html = (
                f'\n          <p class="decl-doc">{esc(doc)}</p>' if doc else ""
            )
            rows.append(
                '        <div class="decl-row" data-pkg="'
                + html.escape(pkg_name, quote=True)
                + '">\n'
                + '          <pre class="decl-sig" data-nocheck>'
                + sig
                + "</pre>"
                + doc_html
                + "\n        </div>"
            )
        parts.append(
            f'      <section class="api-pkg" id="{slug}" data-pkg="{html.escape(pkg_name, quote=True)}">\n'
            f'        <div class="api-pkg-head"><h2>{esc(pkg_name)}</h2><span class="pkg-count">{len(entries)} items</span></div>\n'
            + "\n".join(rows)
            + "\n      </section>"
        )
    return "\n".join(parts)


def render_nav(packages):
    links = []
    for pkg_name, slug, entries, _docs in packages:
        short = pkg_name.split("/")[-1]
        links.append(
            f'        <a class="pkg-link" href="#{slug}" title="{html.escape(pkg_name, quote=True)}">'
            f"<span>{html.escape(short)}</span><b>{len(entries)}</b></a>"
        )
    return "\n".join(links)


def count_controls(src: Path) -> int:
    mbti = src / "widget" / "pkg.generated.mbti"
    if not mbti.is_file():
        return 0
    names = re.findall(r"^pub fn ([a-z_0-9]+)\(", mbti.read_text(encoding="utf-8"), re.M)
    skip = {"text_size", "text_size_in", "row_height", "control_height", "scroll_bar_width"}
    entry = [n for n in names if not n.endswith("_size") and not n.endswith("_height") and n not in skip]
    return len(entry)


def fill_stats(pages, version: str, pkg_count: int, decl_count: int, control_count: int):
    values = {
        "version": version,
        "packages": str(pkg_count),
        "decls": str(decl_count),
        "controls": str(control_count),
    }
    for page in pages:
        if not page.exists():
            continue
        text = page.read_text(encoding="utf-8")
        for key, value in values.items():
            text = re.sub(
                r'(<span class="stat" data-stat="' + re.escape(key) + r'">)[^<]*(</span>)',
                rf"\g<1>{value}\g<2>",
                text,
            )
        stats = "|".join(
            values[key] for key in ("version", "packages", "decls", "controls")
        )
        text = re.sub(
            r'(<meta name="mng-stats" content=")[^"]*(">)',
            rf"\g<1>{stats}\g<2>",
            text,
        )
        page.write_text(text, encoding="utf-8", newline="\n")


def main():
    mod_name, version = read_meta()
    packages = collect_packages(mod_name)
    total_items = sum(len(entries) for _, _, entries, _ in packages)
    control_count = count_controls(ROOT / "src")

    template = TEMPLATE.read_text(encoding="utf-8")
    template = template.replace("14 PACKAGES", "<!-- PKG_COUNT --> PACKAGES")
    out = (
        template.replace("<!-- VERSION -->", version)
        .replace("<!-- PKG_COUNT -->", str(len(packages)))
        .replace("<!-- ITEM_COUNT -->", str(total_items))
        .replace("<!-- PKG_NAV -->", render_nav(packages))
        .replace("<!-- GENERATED_API -->", render_sections(packages))
    )
    OUT.write_text(out, encoding="utf-8", newline="\n")

    pages = sorted(DOCS.glob("*.html"))
    fill_stats(pages, version, len(packages), total_items, control_count)
    print(
        f"wrote {OUT.relative_to(ROOT)} ({len(packages)} packages, {total_items} declarations, {control_count} control functions)"
    )


if __name__ == "__main__":
    main()
