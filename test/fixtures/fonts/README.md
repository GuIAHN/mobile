# Hanken Grotesk: visual test fixture

The unmodified variable font is used only by widget tests through `loadQaFonts()`.
It is not an application asset. This makes text layout reproducible without
Google Fonts HTTP requests or a developer's font cache.

Upstream: https://github.com/google/fonts/tree/main/ofl/hankengrotesk
Copyright 2021 The Hanken Grotesk Project Authors.
License: SIL Open Font License 1.1, preserved in `OFL.txt`.

`SPRINT1_QA_DIR` optionally selects a screenshot directory and may override this
font by supplying its own `HankenGrotesk.ttf`. Otherwise the checked-in fixture
is loaded. Runtime font downloads are disabled in this test helper.
