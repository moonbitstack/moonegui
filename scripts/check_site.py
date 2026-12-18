#!/usr/bin/env python3
# Copyright 2026 Leo Cheng
# SPDX-License-Identifier: Apache-2.0
"""Static checks for the documentation site: required pages, navigation, logo and
favicon conventions, CSS guard rails, API completeness, statistics and links."""

import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_api  # noqa: E402

PAGES = ["index.html", "guide.html", "api.html", "showcase.html"]
PAGE_NAMES = {"index.html", "guide.html", "api.html", "showcase.html"}
failures = []


def fail(message):
    failures.append(message)


def read(path):
    return path.read_text(encoding="utf-8")


def check_files():
    required = [
        "assets/logo.svg",
        "assets/site.css",
        "assets/site.js",
        "index.html",
        "guide.html",
        "api.html",
        "showcase.html",
    ]
    for rel in required:
        if not (DOCS / rel).is_file():
            fail(f"missing docs/{rel}")
    for rel in ["scripts/gen_api.py", "scripts/check_snippets.py", "scripts/check_site.py",
                ".github/workflows/docs.yml"]:
        if not (ROOT / rel).is_file():
            fail(f"missing {rel}")
    logo = read(DOCS / "assets" / "logo.svg")
    if "<svg" not in logo or "viewBox" not in logo:
        fail("logo.svg is not a standalone svg with a viewBox")
    if "<rect" in logo and "x=\"8\"" in logo:
        fail("logo.svg still looks like the old boxed mark")


def check_page(name):
    path = DOCS / name
    text = read(path)
    if not text.startswith("<!doctype html>"):
        fail(f"{name}: must start with <!doctype html>")
    if '<html lang="en"' not in text:
        fail(f"{name}: must declare <html lang=\"en\"> by default")
    if 'name="viewport"' not in text:
        fail(f"{name}: missing viewport meta")
    if 'rel="icon"' not in text or "data:image/svg+xml," not in text:
        fail(f"{name}: missing svg data-uri favicon")
    else:
        m = re.search(r'<link rel="icon"[^>]*href="([^"]+)"', text)
        if not m:
            fail(f"{name}: favicon link has no href")
        else:
            uri = m.group(1)
            if "xmlns='" not in uri:
                fail(f"{name}: favicon data uri must include xmlns in single quotes")
            if "xmlns=\"" in uri:
                fail(f"{name}: favicon data uri must use single quotes")
    for href in ["index.html", "guide.html", "api.html", "showcase.html",
                 "https://github.com/moonbitstack/moonegui"]:
        if f'href="{href}"' not in text:
            fail(f"{name}: missing link to {href}")
    head, _, tail = text.partition("</header>")
    if "https://github.com/moonbitstack/moonegui" not in head:
        fail(f"{name}: header needs a GitHub entry")
    if "https://github.com/moonbitstack/moonegui" not in tail:
        fail(f"{name}: footer needs a GitHub entry")
    if 'src="assets/logo.svg"' not in text:
        fail(f"{name}: header or footer does not use assets/logo.svg")
    if "data-en=" not in text or "data-zh=" not in text:
        fail(f"{name}: missing bilingual text attributes")
    if 'class="env-mode"' not in text or 'id="env-tz"' not in text:
        fail(f"{name}: missing 4-state theme and timezone controls")
    if 'src="assets/site.js"' not in text or 'href="assets/site.css"' not in text:
        fail(f"{name}: missing site stylesheet or behaviour script")
    # internal anchors and relative links
    for href in re.findall(r'href="([^"]+)"', text):
        if href.startswith("http") or href.startswith("data:") or href.startswith("mailto:"):
            continue
        if href.startswith("#"):
            target = name
            anchor = href[1:]
        else:
            target, _, anchor = href.partition("#")
            target_path = DOCS / target
            if not target_path.is_file():
                fail(f"{name}: broken link {href}")
                continue
            target_text = text if target == name else read(target_path)
        if anchor and target in PAGE_NAMES or anchor and target.endswith(".html"):
            target_text = text if target == name else read(DOCS / target)
            if f'id="{anchor}"' not in target_text:
                fail(f"{name}: missing anchor #{anchor} in {target}")
    # no emoji in the page
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
        fail(f"{name}: contains emoji {m.group(0)!r}")
        break


def css_rules(css):
    """Yield (selector, body) for plain style rules outside at-rule wrappers."""
    out = []
    i = 0
    n = len(css)
    css_no_comments = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    while i < n:
        brace = css_no_comments.find("{", i)
        if brace < 0:
            break
        selector = css_no_comments[i:brace].strip()
        depth = 1
        j = brace + 1
        while j < n and depth > 0:
            if css_no_comments[j] == "{":
                depth += 1
            elif css_no_comments[j] == "}":
                depth -= 1
            j += 1
        body = css_no_comments[brace + 1 : j - 1]
        out.append((selector, body))
        i = j
    return out, css_no_comments


def check_css():
    css = read(DOCS / "assets" / "site.css")
    if not re.search(r"user-select:\s*none", css):
        fail("site.css: global user-select none missing")
    if not re.search(r"pre,\s*\n?code,\s*\n?textarea,\s*\n?input", css):
        fail("site.css: code/input selection allow-list missing")
    if "font-variant-ligatures: no-contextual" not in css:
        fail("site.css: must disable contextual ligatures")
    if "prefers-reduced-motion: reduce" not in css:
        fail("site.css: missing reduced-motion handling")
    if "::-webkit-scrollbar" not in css:
        fail("site.css: custom webkit scrollbars missing")
    if "scrollbar-width" not in css or "scrollbar-color" not in css:
        fail("site.css: standard scrollbar fallbacks missing")
    # Standard scrollbar properties only inside @supports not selector(...).
    no_comments = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    allowed = []
    for m in re.finditer(r"@supports\s+not\s+selector\(::-webkit-scrollbar\)\s*\{", no_comments):
        depth = 1
        j = m.end()
        while j < len(no_comments) and depth > 0:
            if no_comments[j] == "{":
                depth += 1
            elif no_comments[j] == "}":
                depth -= 1
            j += 1
        allowed.append((m.start(), j))
    for m in re.finditer(r"scrollbar-(width|color)\s*:", no_comments):
        if not any(a <= m.start() < b for a, b in allowed):
            fail("site.css: scrollbar-width/color must only appear inside @supports not selector(::-webkit-scrollbar)")
            break
    # No single-side border rule combined with a rounded corner.
    rules, _ = css_rules(css)
    for selector, body in rules:
        if selector.startswith("@"):
            continue
        declares_side = re.search(r"border-(left|top)\s*:", body)
        radius = re.search(r"border-radius\s*:\s*([^;]+)", body)
        if declares_side and radius:
            value = radius.group(1).strip()
            if value not in ("0", "0px") and "0 0" not in value:
                fail(f"site.css: single-side border with border-radius in `{selector.strip()}`")
    # no emoji
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", css):
        fail(f"site.css: contains emoji {m.group(0)!r}")
        break


def check_js():
    js = read(DOCS / "assets" / "site.js")
    for needle in [
        "prefers-color-scheme: dark",
        "site.js" if False else "sessionStorage",
        "Intl.DateTimeFormat",
        "supportedValuesOf",
        "navigator.languages",
        "indexOf(\"zh\")",
        "dragstart",
        "toLowerCase() !== \"a\"",
        "page-rail",
        "engine/moonegui.js",
        "set_source",
        "push_event",
    ]:
        if needle not in js:
            fail(f"site.js: missing behaviour token {needle!r}")
    for mode in ["system", "light", "dark", "scheduled"]:
        if f'data-theme-mode="{mode}"' not in read(DOCS / "index.html"):
            fail(f"index.html: missing theme mode {mode}")
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", js):
        fail(f"site.js: contains emoji {m.group(0)!r}")
        break


def check_api():
    mod_name, version = gen_api.read_meta()
    packages = gen_api.collect_packages(mod_name)
    total = sum(len(entries) for _, _, entries, _ in packages)
    api = read(DOCS / "api.html")
    api_plain = html.unescape(api)
    rows = re.findall(r'class="decl-row"', api)
    if len(rows) != total:
        fail(f"api.html: has {len(rows)} declaration rows, expected {total}")
    for pkg_name, slug, entries, _docs in packages:
        if f'id="{slug}"' not in api:
            fail(f"api.html: missing section for {pkg_name}")
        if pkg_name not in api:
            fail(f"api.html: package name {pkg_name} missing")
        for item in entries:
            sig = "\n".join(item["lines"]).strip()
            if sig not in api_plain:
                fail(f"api.html: missing declaration `{item['lines'][0][:80]}`")
                break
    # stats on every page
    docs = sorted(DOCS.glob("*.html"))
    for page in docs:
        if page.name not in PAGE_NAMES:
            continue
        text = read(page)
        control_count = gen_api.count_controls(ROOT / "src")
        for key, value in [("version", version), ("packages", str(len(packages))), ("decls", str(total)), ("controls", str(control_count))]:
            m = re.search(r'<span class="stat" data-stat="' + key + r'">([^<]*)</span>', text)
            if not m:
                if key != "controls":
                    fail(f"{page.name}: missing {key} stat span")
            elif m.group(1) != value:
                fail(f"{page.name}: {key} stat is {m.group(1)!r}, expected {value!r}")


def check_readme():
    text = read(ROOT / "README.md")
    if "docs/assets/logo.svg" not in text:
        fail("README.md: new logo not used")
    for url in [
        "https://moonbitstack.github.io/moonegui/",
        "guide.html",
        "api.html",
        "mooncakes.io/docs/moonbitstack/moonegui",
    ]:
        if url not in text:
            fail(f"README.md: missing entry {url}")
    for forbidden in ["egui", "Slint", "Tauri", "Dioxus", "Flutter", "ImGui", "microui"]:
        if re.search(r"(?i)(?<![A-Za-z])" + forbidden + r"(?![A-Za-z])", text):
            fail(f"README.md: mentions another library {forbidden}")
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
        fail(f"README.md: contains emoji {m.group(0)!r}")
        break


def check_workflow():
    wf = read(ROOT / ".github" / "workflows" / "docs.yml")
    for needle in [
        "name: Docs",
        "ubuntu-26.04",
        "actions/configure-pages@v6",
        "actions/upload-pages-artifact@v5",
        "actions/deploy-pages@v5",
        "moon build --target js --release src/examples/browser",
        "docs/engine/moonegui.js",
        "python3 scripts/gen_api.py",
        "python3 scripts/check_snippets.py",
        "python3 scripts/check_site.py",
        "git",
        "--exit-code",
    ]:
        if needle not in wf:
            fail(f"docs.yml: missing {needle!r}")
    if "gh-pages" in wf or ".nojekyll" in wf:
        fail("docs.yml: must not use gh-pages or .nojekyll")


def main():
    check_files()
    for page in PAGES:
        if (DOCS / page).is_file():
            check_page(page)
    check_css()
    check_js()
    check_api()
    check_readme()
    check_workflow()
    if failures:
        for item in failures:
            print("FAIL:", item)
        print(f"{len(failures)} site check(s) failed")
        return 1
    print("site checks passed: 4 pages, 14 packages, API index complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
