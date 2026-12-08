#!/usr/bin/env Rscript
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Fable 5.2); see AI_ATTRIBUTION.md.
# The pictures of the SYNTHETIC demo that the README shows: a quick sheet, a film and a looping WebP of sr_demo().
# Run from the repository root: Rscript tools/readme_demo.R   (writes docs/media/demo_quick_sheet.png, demo_synthetic.mp4 and .webp)
suppressPackageStartupMessages(library(sonicray)); tmp <- tempfile("readme_demo"); out <- "docs/media"; stopifnot(dir.exists(out))
film <- sr_demo(tmp, "final"); layers <- file.path(tmp, "layers_1920x1080")
sr_sheet(layers, file.path(out, "demo_quick_sheet.png"), story = "network", times = 18 * c(.14, .3, .45, .6, .75, .9))   # six moments fill the sheet
run <- function(cmd, args) if (system2(cmd, args) != 0) stop(cmd, " failed")
run("ffmpeg", c("-v", "error", "-y", "-i", shQuote(film), "-vf", "scale=1280:-2:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", shQuote(file.path(out, "demo_synthetic.mp4"))))
# Animated WebP, 1024 pixels wide, 20 frames a second. img2webp (brew install webp) joins the frames; -kmax 1 stores every frame whole (see tools/readme_film.R).
run("ffmpeg", c("-v", "error", "-i", shQuote(film), "-vf", "fps=20,scale=1024:-2:flags=lanczos", shQuote(file.path(tmp, "f%04d.png"))))
run("img2webp", c("-loop", "0", "-lossy", "-q", "65", "-m", "6", "-kmax", "1", "-d", "50", shQuote(list.files(tmp, "^f[0-9]+\\.png$", full.names = TRUE)), "-o", shQuote(file.path(out, "demo_synthetic.webp"))))
for (f in c("demo_quick_sheet.png", "demo_synthetic.mp4", "demo_synthetic.webp")) cat(sprintf("wrote %s/%s (%.1f MB)\n", out, f, file.size(file.path(out, f))/1e6))
