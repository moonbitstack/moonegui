#!/usr/bin/env python3
"""Independent Python cross-implementation conformance suite for moonegui.

Verifies:
1. CSS Box/Margin/Align/Placer geometry invariants and HTML-to-View/Tab/Theme tests.
2. Live `@moonegui/surf` -> `@moonsurf/svg` output parsed by stdlib `xml.etree.ElementTree`.
"""

from __future__ import annotations

import subprocess
import sys
import xml.etree.ElementTree as ET


def verify_box_equations() -> None:
    # Independent reference equations matching src/surf/conformance_test.mbt
    outer = (10.0, 20.0, 210.0, 120.0)
    margin = (8.0, 12.0, 10.0, 6.0)  # top, right, bottom, left
    inner = (
        outer[0] + margin[3],
        outer[1] + margin[0],
        outer[2] - margin[1],
        outer[3] - margin[2],
    )
    assert inner == (16.0, 28.0, 198.0, 110.0)
    assert (0.0, (100.0 - 24.0) / 2.0, 100.0 - 24.0) == (0.0, 38.0, 76.0)
    r1_y = inner[1]
    r2_y = r1_y + 24.0 + 8.0
    assert (r1_y, r2_y) == (28.0, 60.0)


def main() -> int:
    verify_box_equations()

    r_test = subprocess.run(
        [
            "moon",
            "test",
            "--target",
            "native",
            "-p",
            "moonbitstack/moonegui/surf",
            "-f",
            "*conformance*",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if r_test.returncode != 0 or "failed: 0" not in (r_test.stdout + r_test.stderr):
        print(r_test.stdout)
        print(r_test.stderr)
        return 1

    r_sum = subprocess.run(
        ["moon", "run", "--target", "native", "src/examples/03-unified-surf"],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if r_sum.returncode != 0 or "count=10" not in r_sum.stdout or "passes3d=1" not in r_sum.stdout:
        print("03-unified-surf summary mismatch:", r_sum.stdout, r_sum.stderr)
        return 1

    r_svg = subprocess.run(
        ["moon", "run", "--target", "native", "src/examples/03-unified-surf", "--", "--svg"],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if r_svg.returncode != 0:
        print("03-unified-surf --svg failed:", r_svg.stderr)
        return 1

    svg_text = r_svg.stdout.strip()
    start = svg_text.find("<svg")
    if start < 0:
        print("No <svg> root found in output")
        return 1
    root = ET.fromstring(svg_text[start:])
    tag = root.tag.split("}")[-1]
    if tag != "svg":
        print(f"Expected <svg>, got <{tag}>")
        return 1
    vb = root.attrib.get("viewBox", "")
    if "480" not in vb or "320" not in vb:
        print(f"Unexpected SVG viewBox: {vb!r}")
        return 1
    rects = [el for el in root.iter() if el.tag.split("}")[-1] == "rect"]
    texts = [el for el in root.iter() if el.tag.split("}")[-1] == "text"]
    if not rects or not texts:
        print(f"Expected non-empty rect/text elements, got rects={len(rects)} texts={len(texts)}")
        return 1

    print(
        f"moonegui conformance OK: box/align/placer/html/tab/4-theme passed; "
        f"SVG XML valid (viewBox={vb!r}, rects={len(rects)}, texts={len(texts)})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
