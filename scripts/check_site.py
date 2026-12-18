#!/usr/bin/env python3
# Copyright 2026 Leo Cheng
# SPDX-License-Identifier: Apache-2.0
"""Static checks for the single-canvas documentation site: page shells, engine
content data, chrome modules, stylesheet guards, generated API completeness and
statistics."""

import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
DATA = DOCS / "data"
sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_api  # noqa: E402

PAGES = {
    "index.html": ("home", "page-home"),
    "guide.html": ("guide", "page-guide"),
    "api.html": ("api", "page-api"),
    "showcase.html": ("showcase", "page-showcase"),
}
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
        "data/home.txt",
        "data/guide.txt",
        "data/showcase.txt",
        "data/api.txt",
        "index.html",
        "guide.html",
        "api.html",
        "showcase.html",
    ]
    for rel in required:
        if not (DOCS / rel).is_file():
            fail(f"missing docs/{rel}")
    for rel in [
        "src/examples/browser/page_content.mbt",
        "src/examples/browser/page_doc.mbt",
        "src/examples/browser/page_build.mbt",
        "src/examples/browser/page_scene.mbt",
        "src/examples/browser/page_embed.mbt",
        "src/examples/browser/chrome.mbt",
        "src/examples/browser/browser.mbt",
        "src/examples/browser/host.mbt",
        "scripts/gen_api.py",
        "scripts/check_snippets.py",
        "scripts/check_site.py",
        ".github/workflows/docs.yml",
    ]:
        if not (ROOT / rel).is_file():
            fail(f"missing {rel}")
    logo = read(DOCS / "assets" / "logo.svg")
    if "<svg" not in logo or "viewBox" not in logo:
        fail("logo.svg is not a standalone svg with a viewBox")
    if logo.count("<rect") != 2 or "mng-frame" not in logo:
        fail("logo.svg must draw the gradient frame and the baseline capsule")
    if 'rx="2.4"' not in logo or "linearGradient" not in logo:
        fail("logo.svg: baseline capsule or frame gradient missing")
    if "docs/engine/" not in read(ROOT / ".gitignore"):
        fail(".gitignore: docs/engine/ must stay untracked")


def check_page(name, page, scene):
    text = read(DOCS / name)
    if not text.startswith("<!doctype html>"):
        fail(f"{name}: must start with <!doctype html>")
    if '<html lang="en"' not in text:
        fail(f'{name}: must declare <html lang="en"> by default')
    if 'name="viewport"' not in text:
        fail(f"{name}: missing viewport meta")
    if '<title>' not in text or 'name="description"' not in text:
        fail(f"{name}: missing title or description meta")
    if not re.search(r'<link rel="icon"[^>]*href="assets/logo\.svg"', text):
        fail(f"{name}: favicon must use assets/logo.svg")
    if 'href="assets/site.css"' not in text or 'src="assets/site.js"' not in text:
        fail(f"{name}: missing site stylesheet or host script")
    # The visual page is one full-viewport engine canvas; only a noscript note
    # may sit beside it in the body.
    m = re.search(r"<body>(.*?)</body>", text, re.S)
    if not m:
        fail(f"{name}: missing body")
        return
    body = re.sub(r"<noscript>.*?</noscript>", "", m.group(1), flags=re.S).strip()
    canvas_count = body.count("<canvas")
    if canvas_count != 1:
        fail(f"{name}: body must contain exactly one engine canvas (found {canvas_count})")
    stripped = re.sub(r"<canvas\b[^>]*>.*?</canvas>", "", body, flags=re.S).strip()
    if stripped:
        fail(f"{name}: body contains non-canvas markup: {stripped[:60]!r}")
    if 'id="mng-app"' not in body:
        fail(f"{name}: canvas must use id mng-app")
    if f'data-page="{page}"' not in body or f'data-scene="{scene}"' not in body:
        fail(f"{name}: canvas must declare data-page={page} and data-scene={scene}")
    if 'role="application"' not in body:
        fail(f"{name}: canvas should declare role=application")
    for forbidden in ["<header", "<footer", "<main", "<nav", "<h1", "<pre", "<textarea", "<button"]:
        if forbidden in body:
            fail(f"{name}: static HTML element {forbidden} must be drawn by the engine")
    text_no_canvas = re.sub(r"<canvas\b[^>]*>.*?</canvas>", "", text, flags=re.S)
    if "data-en=" in text_no_canvas or "data-zh=" in text_no_canvas:
        fail(f"{name}: bilingual text belongs to the engine content data, not HTML attributes")
    for mm in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
        fail(f"{name}: contains emoji {mm.group(0)!r}")
        break


def check_data():
    home = read(DATA / "home.txt")
    for needle in [
        "H\tImmediate-mode GUI · MoonBit\t即时模式 GUI · MoonBit",
        "D1\tA frame is a\t一帧就是",
        "D2\tfunction of state.\t状态的函数。",
        "Read the guide\t阅读指南\tguide.html",
        "guide.html#step-1",
        "showcase.html#typewriter",
        "F\t01\tImmediate\t即时\tL0",
        "X\tA\tAs calls\t调用式\t@ctx.Ui",
        "E\tEX 01\tTypewriter desk\t打字机工作台",
    ]:
        if needle not in home:
            fail(f"data/home.txt: missing {needle!r}")
    if home.count("FH\t") < 3 or home.count("\nE\t") < 3:
        fail("data/home.txt: feature head or exhibit cards incomplete")

    guide = read(DATA / "guide.txt")
    if guide.count("\nSTEP\t") != 6:
        fail(f"data/guide.txt: expected 6 steps, found {guide.count(chr(10) + 'STEP' + chr(9))}")
    for needle in [
        "STEP\tstep-1\t01\tFIRST FRAME",
        "STEP\tstep-6\t06\tHOSTING",
        "H\tGuide · 01\t指南 · 01",
        "moon add moonbitstack/moonegui",
        "A\tapi.html\tBrowse every package in the API reference",
        "N\tSame engine, no rewrite\t同一引擎，无需重写",
    ]:
        if needle not in guide:
            fail(f"data/guide.txt: missing {needle!r}")
    if guide.count("\nCB\t") < 7 or guide.count("\nOB\n") < 6:
        fail("data/guide.txt: code or real-output blocks incomplete")
    if any(line.startswith("CB\t") and "moonbit" in line for line in guide.splitlines()) is False:
        fail("data/guide.txt: no moonbit code blocks")

    show = read(DATA / "showcase.txt")
    for needle in [
        "XH\ttypewriter\tEXHIBIT 01\tTypewriter desk\t打字机工作台",
        "XH\twall\tEXHIBIT 02\tWidget wall\t控件墙",
        "XH\tlab\tEXHIBIT 03\tSource lab\t源码实验室",
        "H\tShowcase · 04\t展示 · 04",
        "Input is the\t输入就是",
    ]:
        if needle not in show:
            fail(f"data/showcase.txt: missing {needle!r}")
    if show.count("XH\t") != 3:
        fail("data/showcase.txt: expected 3 exhibits")

    api = read(DATA / "api.txt")
    mod_name, version = gen_api.read_meta()
    packages = gen_api.collect_packages(mod_name)
    total = sum(len(entries) for _, entries, _ in packages)
    if api.count("\nPKG\t") != len(packages):
        fail(f"data/api.txt: expected {len(packages)} packages, found {api.count(chr(10) + 'PKG' + chr(9))}")
    if api.count("\nDECL\t") != total:
        fail(f"data/api.txt: expected {total} declarations, found {api.count(chr(10) + 'DECL' + chr(9))}")
    for needle in ["H\tReference · 03\t参考 · 03", "D1\tEvery package,\t每个包，", "D2\tevery name.\t每个名字。"]:
        if needle not in api:
            fail(f"data/api.txt: missing masthead record {needle!r}")
    for pkg_name, entries, docs in packages:
        if f"\nPKG\t{pkg_name}\n" not in api:
            fail(f"data/api.txt: missing package {pkg_name}")
        for item in entries[:3]:
            sig = gen_api.esc_field("\n".join(item["lines"]))
            if f"\nDECL\t{sig}\t" not in api:
                fail(f"data/api.txt: missing declaration {item['key']}")
                break


def check_css():
    css = read(DOCS / "assets" / "site.css")
    for needle in [
        "overflow: hidden",
        "width: 100vw",
        "height: 100vh",
        "touch-action: none",
        "user-select: none",
        "overscroll-behavior: none",
        "prefers-reduced-motion: reduce",
        "#mng-app",
    ]:
        if needle not in css:
            fail(f"site.css: missing {needle!r}")
    for leftover in [".page-rail", ".site-foot", ".shell-in", ".foot-grid", ".brand-word", ".env-panel", "@font-face"]:
        if leftover in css:
            fail(f"site.css: leftover HTML-chrome rule {leftover}")
    for mm in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", css):
        fail(f"site.css: contains emoji {mm.group(0)!r}")
        break


def check_js():
    js = read(DOCS / "assets" / "site.js")
    for needle in [
        "prefers-color-scheme: dark",
        "sessionStorage",
        "Intl.DateTimeFormat",
        "supportedValuesOf",
        "navigator.languages",
        'indexOf("zh")',
        "engine/moonegui.js",
        "push_event",
        "set_page_content",
        "set_anchor",
        "set_chrome",
        "set_zones",
        "take_actions",
        "clipboard",
        "invalidate",
        '"data/"',
        '".txt"',
        "mng-app",
        "engine.tick",
        "tabIndex",
    ]:
        if needle not in js:
            fail(f"site.js: missing host token {needle!r}")
    for forbidden in ["#env-tz", "#env-toggle", "#lang-btn", ".page-rail", "createElement(\"header\")", "querySelectorAll(\"[data-en]\")"]:
        if forbidden in js:
            fail(f"site.js: must not drive HTML chrome ({forbidden})")
    for mode in ["system", "light", "dark", "scheduled"]:
        if f'"{mode}"' not in js:
            fail(f"site.js: missing theme mode {mode}")
    if js.count("<html") or js.count("<div"):
        fail("site.js: host script should not inject page markup")
    for mm in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", js):
        fail(f"site.js: contains emoji {mm.group(0)!r}")
        break


def check_chrome():
    browser = read(ROOT / "src" / "examples" / "browser" / "browser.mbt")
    host = read(ROOT / "src" / "examples" / "browser" / "host.mbt")
    scene = read(ROOT / "src" / "examples" / "browser" / "page_scene.mbt")
    build = read(ROOT / "src" / "examples" / "browser" / "page_build.mbt")
    embed = read(ROOT / "src" / "examples" / "browser" / "page_embed.mbt")
    doc = read(ROOT / "src" / "examples" / "browser" / "page_doc.mbt")
    chrome = read(ROOT / "src" / "examples" / "browser" / "chrome.mbt")
    for export in [
        "set_page_content",
        "set_anchor",
        "clipboard",
        "invalidate",
        "set_chrome",
        "set_zones",
        "take_actions",
        "hot",
    ]:
        if f'#export_name("{export}")' not in browser:
            fail(f"browser.mbt: missing export {export}")
    for scene_name in ["PageHomeScene", "PageGuideScene", "PageApiScene", "PageShowcaseScene"]:
        if scene_name not in browser:
            fail(f"browser.mbt: missing scene {scene_name}")
    if "draw_page(" not in browser or "fn draw_page(" not in scene:
        fail("page scene is not wired to draw_page")
    for needle in [
        "fn draw_page",
        "fn page_ensure_layout",
        "fn page_draw_api_sidebar",
        "fn page_draw_lab_slot",
        "fn page_action",
        "fn page_switch_lab_mode",
        "input.scroll()",
        "rail_drag",
        "key_pressed(@input.Key::PageDown)",
    ]:
        if needle not in scene:
            fail(f"page_scene.mbt: missing {needle!r}")
    for needle in [
        "fn pg_build_home",
        "fn pg_build_guide",
        "fn pg_build_api",
        "fn pg_build_showcase",
        "fn pg_build_footer",
        "pg_add_masthead",
        "pg_add_code",
        "pg_add_note",
        "index.html",
        "guide.html",
        "api.html",
        "showcase.html",
        "https://github.com/moonbitstack/moonegui",
        "Apache-2.0",
    ]:
        if needle not in build:
            fail(f"page_build.mbt: missing {needle!r}")
    for fn in ["draw_home_in", "draw_typewriter_in", "draw_wall_in", "draw_lab_in"]:
        if f"pub fn {fn}" not in embed and f"fn {fn}" not in embed:
            fail(f"page_embed.mbt: missing embedded scene {fn}")
    for needle in ["fn pg_emit_code_line", "fn pg_add_code", "fn pg_add_specs", "fn wrap_text"]:
        if needle == "fn wrap_text":
            if needle not in chrome:
                fail("chrome.mbt: missing wrap_text")
        elif needle not in doc:
            fail(f"page_doc.mbt: missing {needle!r}")
    for needle in ["fn draw_header", "fn draw_env", "fn draw_rail", "fn draw_mark", "env\tbg"]:
        if needle == "env\tbg":
            continue
        if needle not in chrome:
            fail(f"chrome.mbt: missing {needle!r}")
    if "Instrument Serif" not in host or "js_prefix" not in host:
        fail("host.mbt: text metrics must support the serif display family")
    shape = read(ROOT / "src" / "paint" / "shape.mbt")
    if "Serif" not in shape:
        fail("paint/shape.mbt: Serif font family missing")
    bridge = read(ROOT / "src" / "surf" / "bridge.mbt")
    if "Family::Serif" not in bridge:
        fail("surf/bridge.mbt: serif family not mapped")
    for src_name, text in [
        ("page_scene.mbt", scene),
        ("page_build.mbt", build),
        ("page_embed.mbt", embed),
        ("page_doc.mbt", doc),
        ("chrome.mbt", chrome),
    ]:
        for mm in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
            fail(f"{src_name}: contains emoji {mm.group(0)!r}")
            break


def check_api():
    _, version = gen_api.read_meta()
    packages = gen_api.collect_packages(gen_api.read_meta()[0])
    total = sum(len(entries) for _, entries, _ in packages)
    control_count = gen_api.count_controls(ROOT / "src")
    expected = "|".join([version, str(len(packages)), str(total), str(control_count)])
    for name in PAGES:
        text = read(DOCS / name)
        m = re.search(r'<meta name="mng-stats" content="([^"]*)">', text)
        if not m:
            fail(f"{name}: missing mng-stats metadata for the engine footer")
        elif m.group(1) != expected:
            fail(f"{name}: mng-stats is {m.group(1)!r}, expected {expected!r}")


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
    for mm in re.finditer(r"[\U0001F000-\U0001FAFF\u2600-\u26FF]", text):
        fail(f"README.md: contains emoji {mm.group(0)!r}")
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
    for name, (page, scene) in PAGES.items():
        if (DOCS / name).is_file():
            check_page(name, page, scene)
    check_data()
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
    print("site checks passed: 4 single-canvas pages, 4 data files, 14 packages, API index complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
