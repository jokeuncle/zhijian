#!/usr/bin/env python3
"""Include the licenses of the pinned math renderer and its runtime dependencies."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
sections = []
for name in ("LaTeXSwiftUI", "MathJaxSwift", "SwiftDraw", "swift-html-entities"):
    folder = root / "Vendor" / name if name in ("LaTeXSwiftUI", "MathJaxSwift") else root / ".build" / "checkouts" / name
    license_file = next(p for p in folder.iterdir() if p.name.lower().startswith("license"))
    sections.append(f"{name}\n{'=' * len(name)}\n\n{license_file.read_text()}")
# The JavaScript bundle ships its own MathJax and other third-party notices.
math_resources = root / "Vendor/MathJaxSwift/Sources/MathJaxSwift/Resources/mjn"
for path in sorted(math_resources.rglob("*LICENSE*")):
    if path.is_file():
        sections.append(f"{path.relative_to(math_resources)}\n\n{path.read_text()}")
Path(sys.argv[1]).write_text("\n\n".join(sections))
