#!/usr/bin/env python3
# Copyright 2026 Leo Cheng
# SPDX-License-Identifier: Apache-2.0
"""Generate the API reference shell, its engine data file and the statistics
metadata on every page from the interface files and doc comments."""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / "scripts" / "templates" / "api.template.html"
OUT = ROOT / "docs" / "api.html"
API_DATA = ROOT / "docs" / "data" / "api.txt"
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
        else:
            pkg_name = f"{mod_name}/{rel}"
        entries = parse_mbti(mbti)
        docs = collect_docs(mbti.parent)
        packages.append((pkg_name, entries, docs))
    packages.sort(key=lambda item: item[0])
    return packages


def count_controls(src: Path) -> int:
    mbti = src / "widget" / "pkg.generated.mbti"
    if not mbti.is_file():
        return 0
    names = re.findall(r"^pub fn ([a-z_0-9]+)\(", mbti.read_text(encoding="utf-8"), re.M)
    skip = {"text_size", "text_size_in", "row_height", "control_height", "scroll_bar_width"}
    entry = [n for n in names if not n.endswith("_size") and not n.endswith("_height") and n not in skip]
    return len(entry)


def esc_field(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace("\t", "\\t")
        .replace("\r", " ")
        .replace("\n", "\\n")
    )


def write_api_data(version: str, packages, total_items: int):
    lines = [
        "H\tReference · 03\t参考 · 03",
        "D1\tEvery package,\t每个包，",
        "D2\tevery name.\t每个名字。",
        (
            "P\tGenerated from each package's interface file and doc comments, "
            "in package groups. Public values, types, methods, traits and errors "
            "in one searchable index."
            "\t从每个包的接口文件与文档注释自动生成，按包分组。公开值、类型、方法、trait "
            "与错误都汇总在同一份可搜索索引中。"
        ),
        f"S\tPackages\t包\t{len(packages)}\t0",
        f"S\tAPI items\tAPI 条目\t{total_items}\t1",
        f"S\tVersion\t版本\tv{version}\t0",
        "C\tGENERATED",
        f"C\t{len(packages)} PACKAGES",
        "C\tFILTERABLE",
    ]
    for pkg_name, entries, docs in packages:
        lines.append("PKG\t" + esc_field(pkg_name))
        for item in entries:
            sig = "\n".join(item["lines"])
            doc = docs.get(item["key"], "")
            lines.append("DECL\t" + esc_field(sig) + "\t" + esc_field(doc))
    API_DATA.parent.mkdir(parents=True, exist_ok=True)
    API_DATA.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def fill_stats(pages, version: str, pkg_count: int, decl_count: int, control_count: int):
    values = {
        "version": version,
        "packages": str(pkg_count),
        "decls": str(decl_count),
        "controls": str(control_count),
    }
    stats = "|".join(
        values[key] for key in ("version", "packages", "decls", "controls")
    )
    for page in pages:
        if not page.exists():
            continue
        text = page.read_text(encoding="utf-8")
        text = re.sub(
            r'(<meta name="mng-stats" content=")[^"]*(">)',
            rf"\g<1>{stats}\g<2>",
            text,
        )
        page.write_text(text, encoding="utf-8", newline="\n")


def main():
    mod_name, version = read_meta()
    packages = collect_packages(mod_name)
    total_items = sum(len(entries) for _, entries, _ in packages)
    control_count = count_controls(ROOT / "src")

    write_api_data(version, packages, total_items)

    template = TEMPLATE.read_text(encoding="utf-8")
    out = (
        template.replace("__VERSION__", version)
        .replace("__PKG_COUNT__", str(len(packages)))
        .replace("__ITEM_COUNT__", str(total_items))
    )
    OUT.write_text(out, encoding="utf-8", newline="\n")

    pages = sorted(DOCS.glob("*.html"))
    fill_stats(pages, version, len(packages), total_items, control_count)
    print(
        f"wrote {OUT.relative_to(ROOT)} and {API_DATA.relative_to(ROOT)} "
        f"({len(packages)} packages, {total_items} declarations, "
        f"{control_count} control functions)"
    )


if __name__ == "__main__":
    main()
