# LaTeXSwiftUI runtime sources

Upstream: https://github.com/colinc86/LaTeXSwiftUI

Version: 2.0.0, commit `cc677f66b9cc1751e09207621d62d1cda0200675`.
The upstream MIT license is retained in LICENSE.md and the application notices.
Only runtime sources and package metadata are included; the upstream test target
is omitted from the local package manifest.

Local compatibility changes:

- Use the sibling MathJaxSwift 3.5.0 runtime with its numeric-pattern and
  application-resource compatibility fixes (documented in its UPSTREAM.md).
- Preserve generic environments (`cases`, `array`, `align`, etc.) when passing
  their source to MathJax, rather than stripping their `begin`/`end` commands.
- Keep backtick code spans/fences and currency amounts literal during parsing.
- Expose the parser's equation sources so preflight, full-library audit and UI
  rendering agree on what is math.

- Expose native font metrics so custom/fixed point sizes scale equations with
  the surrounding text (upstream only infers standard semantic font styles).

Regression and full-library checks live in Tests/MathRenderingChecks.
