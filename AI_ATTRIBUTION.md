# AI attribution

**What this is.** I built `sonicray` with AI. I set the goals, supplied the data and the film designs, reviewed the results and made the decisions. Claude wrote most of the code and the documentation under my direction, and ran the measurements.

| | |
|---|---|
| Model | Anthropic **Claude Sonnet 5.5** (`claude-sonnet-5-5`) for versions 0.1 and 0.2; **Claude Opus 5.5** (`claude-opus-5-5`) for 0.3 (places, daylight films, web pages); **Claude Fable 5.2** (`claude-fable-5-2`) for the December 2026 documentation pass, the film at the top of the README and the synthetic demo's new look |
| Tool | Claude Code (desktop app, Code tab), running locally with file, shell and browser tools |
| Effort setting | **high** (I confirm this; the model cannot read its own effort setting from inside a session) |
| Period | October to December 2026 |
| Git | Commits that Claude wrote carry a `Co-Authored-By:` trailer naming the model that wrote them |

**What we verified, and how.** Everything this repository calls "measured" ran on one machine (Apple M4 Pro, macOS 15.7) during development. Claude timed the 146 light-layer renders and the full film composites, compared the GPU compositor's frames with the original CPU compositor and with my earlier Python implementation (both outside this repository; `tools/compare_pngs.R` does the same kind of comparison on two folders of stills), and tested the install from GitHub into a fresh R library.
For 0.3, `tools/test_place.R` checks the sun, the camera, baked light, films and web pages on an invented hill. On 8 December 2026 Claude installed 0.3.0 into a fresh R library and timed `sr_film()`, `sr_photo()`, `sr_world()` and `sr_demo()` on it; those are the 0.3 numbers in `docs/HOW_IT_WORKS.md`.
**What we did not verify.** Other Macs, other macOS versions, and the long-term behaviour of the Metal driver.
Where a number is an estimate, the text says so. Please report problems as issues.

**Prior work.** I follow the ideas of Tyler Morgan-Wall's rayshader and rayrender (see ACKNOWLEDGEMENTS.md). This repository includes no code from those projects.
