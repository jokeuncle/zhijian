# MathJaxSwift runtime sources

Upstream: https://github.com/colinc86/MathJaxSwift, version 3.5.0.
Runtime sources, bundled MathJax JavaScript, package metadata and the upstream
MIT license are retained. The upstream test target is omitted.

Local compatibility change: find `mjn` relative to the running executable and
its application resources, rather than using SwiftPM's build-machine fallback.
This lets the signed application run offline after moving it to another folder
or another Mac. Equations are never sent to a remote service.

The numeric token pattern also uses escaped decimal dots and grouping braces.
The original default consumed `}` after digits as a decimal separator, rejecting
valid formulas such as `p^{10}` and `W_{02}`. Regression checks cover these forms.
