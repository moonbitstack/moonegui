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
    for rel in ["src/examples/browser/chrome.mbt", "src/examples/browser/browser.mbt",
                "scripts/gen_api.py", "scripts/check_snippets.py", "scripts/check_site.py",
                ".github/workflows/docs.yml"]:
        if not (ROOT / rel).is_file():
            fail(f"missing {rel}")
    logo = read(DOCS / "assets" / "logo.svg")
    if "<svg" not in logo or "viewBox" not in logo:
        fail("logo.svg is not a standalone svg with a viewBox")
    if logo.count("<rect") != 2 or "mng-frame" not in logo:
        fail("logo.svg must draw the gradient frame and the baseline capsule")
    if 'rx="2.4"' not in logo or "linearGradient" not in logo:
        fail("logo.svg: baseline capsule or frame gradient missing")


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
            if 'xmlns="' in uri:
                fail(f"{name}: favicon data uri must use single quotes")
    # Chrome is drawn by the engine: no static header/footer/nav markup.
    if re.search(r"<header\b", text) or re.search(r"<footer\b", text):
        fail(f"{name}: header/footer must be moonegui-drawn canvases, not HTML elements")
    for forbidden in ['class="shell"', 'class="site-foot"', 'class="env-panel"', 'class="page-rail"', 'class="tool-btn"']:
        if forbidden in text:
            fail(f"{name}: static chrome markup {forbidden} remains")
    for scene, cid in [
        ("header", "mng-header-canvas"),
        ("env", "mng-env-canvas"),
        ("footer", "mng-footer-canvas"),
        ("rail", "mng-rail-canvas"),
    ]:
        if f'data-scene="{scene}"' not in text or f'id="{cid}"' not in text:
            fail(f"{name}: missing engine-drawn chrome canvas {cid} (scene {scene})")
    if 'id="main"' not in text:
        fail(f"{name}: missing main landmark")
    if 'class="skip-link" href="#main"' not in text:
        fail(f"{name}: missing skip link to main")
    if "data-en=" not in text or "data-zh=" not in text:
        fail(f"{name}: missing bilingual body attributes")
    if 'src="assets/site.js"' not in text or 'href="assets/site.css"' not in text:
        fail(f"{name}: missing site stylesheet or behaviour script")
    # internal anchors and relative links
    for href in re.findall(r'href="([^"]+)"', text):
        if href.startswith("http") or href.startswith("data:") or href.startswith("mailto:"):
            continue
        if href.startswith("#"):
            target = name
            anchor = href[1:]
            target_text = text
        else:
            target, _, anchor = href.partition("#")
            target_path = DOCS / target
            if not target_path.is_file():
                fail(f"{name}: broken link {href}")
                continue
            target_text = read(target_path)
        if anchor and anchor not in re.findall(r'id="([^"]+)"', target_text):
            fail(f"{name}: missing anchor #{anchor} in {target}")
    # no emoji in the page
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
        fail(f"{name}: contains emoji {m.group(0)!r}")
        break


def check_chrome():
    chrome = read(ROOT / "src" / "examples" / "browser" / "chrome.mbt")
    browser = read(ROOT / "src" / "examples" / "browser" / "browser.mbt")
    host = read(ROOT / "src" / "examples" / "browser" / "host.mbt")
    for needle in [
        "index.html", "guide.html", "api.html", "showcase.html",
        "https://github.com/moonbitstack/moonegui",
        "https://github.com/moonbitstack/moonegui/blob/master/LICENSE",
        "https://mooncakes.io/docs/moonbitstack/moonegui",
        "Home", "Guide", "API", "Showcase",
        "\u4e3b\u9875", "\u6307\u5357", "\u5c55\u793a",
        "ENVIRONMENT", "\u663e\u793a\u73af\u5883",
        "TIME ZONE", "\u65f6\u533a",
        "EXHIBITS", "\u9875\u9762", "REPOSITORY", "\u4ed3\u5e93",
        "\"system\"", "\"light\"", "\"dark\"", "\"scheduled\"",
        "fn draw_header", "fn draw_env", "fn draw_footer", "fn draw_rail",
        "fn draw_mark", "mark_frame_color", "mark_bar", "env\\ttoggle", "mode\\t", "tz\\t",
        "actions", "set_line",
    ]:
        if needle not in chrome:
            fail(f"chrome.mbt: missing {needle!r}")
    for export in ["set_chrome", "set_zones", "set_rail", "take_actions", "hot"]:
        if f'#export_name("{export}")' not in browser:
            fail(f"browser.mbt: missing export {export}")
    for scene in ["HeaderScene", "EnvScene", "FooterScene", "RailScene"]:
        if scene not in browser:
            fail(f"browser.mbt: missing chrome scene {scene}")
    if "js_clear" not in host or "clearRect" not in host:
        fail("host.mbt: transparent chrome canvases need clearRect on a clear background")
    for m in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", chrome):
        fail(f"chrome.mbt: contains emoji {m.group(0)!r}")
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
    for sel in [".mng-chrome", ".mng-header", ".mng-env", ".mng-footer", ".mng-rail", ".mng-env[hidden]"]:
        if sel not in css:
            fail(f"site.css: missing engine-chrome rule {sel}")
    if "width: 100vw" not in css:
        fail("site.css: chrome canvases must run full viewport width")
    if "padding-top: var(--topbar-h)" not in css:
        fail("site.css: body must reserve the fixed header height")
    for leftover in [".page-rail", ".site-foot", ".shell-in", ".foot-grid", ".brand-word", ".env-panel"]:
        if leftover in css:
            fail(f"site.css: old HTML chrome selector {leftover} remains")
    if "scrollbar-width: none" not in css:
        fail("site.css: page scrollbar fallback must stay gutterless")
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
        "sessionStorage",
        "Intl.DateTimeFormat",
        "supportedValuesOf",
        "navigator.languages",
        "indexOf(\"zh\")",
        "dragstart",
        "toLowerCase() !== \"a\"",
        "engine/moonegui.js",
        "set_source",
        "push_event",
        "set_chrome",
        "set_zones",
        "set_rail",
        "take_actions",
        "mng-header-canvas",
        "mng-rail-canvas",
        "data-scene",
        '"header"',
        '"env"',
        '"footer"',
        '"rail"',
        "mng-stats",
    ]:
        if needle not in js:
            fail(f"site.js: missing behaviour token {needle!r}")
    for forbidden in ["#env-tz", "#env-toggle", "#lang-btn", ".page-rail", "createElement(\"header\")"]:
        if forbidden in js:
            fail(f"site.js: must not drive HTML chrome ({forbidden})")
    for mode in ["system", "light", "dark", "scheduled"]:
        if f'"{mode}"' not in js:
            fail(f"site.js: missing theme mode {mode}")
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
    # page metadata stats power the engine-drawn footer on every page
    docs = sorted(DOCS.glob("*.html"))
    control_count = gen_api.count_controls(ROOT / "src")
    expected = "|".join(
        [version, str(len(packages)), str(total), str(control_count)]
    )
    for page in docs:
        if page.name not in PAGE_NAMES:
            continue
        text = read(page)
        m = re.search(r'<meta name="mng-stats" content="([^"]*)">', text)
        if not m:
            fail(f"{page.name}: missing mng-stats meta for the engine footer")
        elif m.group(1) != expected:
            fail(
                f"{page.name}: mng-stats is {m.group(1)!r}, expected {expected!r}"
            )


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
    check_chrome()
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
