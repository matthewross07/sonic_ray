#!/usr/bin/env Rscript
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Fable 5.2); see AI_ATTRIBUTION.md.
# The film at the top of the README: one day of light over the Grand Canyon, in 12 seconds.
# Run from the repository root: Rscript tools/readme_film.R   (writes docs/media/grand_canyon.mp4 and .webp)
suppressPackageStartupMessages(library(sonicray)); tmp <- tempfile("readme_film"); dir.create(tmp); out <- "docs/media"; stopifnot(dir.exists(out))
p <- sr_place(36.10, -112.10, km = 18, name = "Grand Canyon")        # the same place as the README's three lines
h <- sr_tour(p)$hours                                                # sunrise and sunset, in solar hours

# Seen from the north rim, so the canyon reads as a canyon. The camera starts in the north-west and drifts east while the sun
# crosses the south: the light always comes from the side or from behind, and the cut sides of the block stay in shade.
# `dist` stays at 1 or more, so the whole block is always in the picture. Noon goes by quickly; the low sun gets the time.
tour <- sr_tour(p, stops = data.frame(t = c(0, 4.5, 7.5, 12), az = c(-32, -15, -3, 14), el = c(20, 26, 26, 20), dist = c(1.06, 1, 1, 1.04),
                                      hour = c(h[1] + .3, h[1] + 2.4, h[2] - 2.4, h[2] - .3)))
film <- sr_film(p, file.path(tmp, "film.mp4"), tour, "final", samples = 32)
loop <- sr_film(p, file.path(tmp, "loop.mp4"), tour, "final", fps = 20, samples = 32)

# The README shows an animated WebP (GitHub does not play an mp4 from a repository): 1024 pixels wide, 20 frames a second.
# The last 0.6 s dissolves into the first 0.6 s, so dusk turns into dawn and the loop has no cut.
# ffmpeg writes the frames and img2webp joins them (brew install webp), because Homebrew's ffmpeg has no WebP encoder.
# -kmax 1 stores every frame whole: frames stored as differences left blocky ghosts in the slowly changing sky, at the same file size.
vf <- "[0:v]scale=1024:-2:flags=lanczos,split[a][b];[a]trim=start=0.6,setpts=PTS-STARTPTS[body];[b]trim=end=0.6,setpts=PTS-STARTPTS[head];[body][head]xfade=transition=fade:duration=0.6:offset=10.8"
if (system2("ffmpeg", c("-v", "error", "-i", shQuote(loop), "-filter_complex", shQuote(vf), shQuote(file.path(tmp, "f%04d.png")))) != 0) stop("ffmpeg could not write the frames")
webp <- file.path(tmp, "loop.webp"); frames <- list.files(tmp, "^f[0-9]+\\.png$", full.names = TRUE)
if (system2("img2webp", c("-loop", "0", "-lossy", "-q", "65", "-m", "6", "-kmax", "1", "-d", "50", shQuote(frames), "-o", shQuote(webp))) != 0) stop("img2webp could not write the WebP (brew install webp)")
file.copy(film, file.path(out, "grand_canyon.mp4"), overwrite = TRUE); file.copy(webp, file.path(out, "grand_canyon.webp"), overwrite = TRUE)
cat(sprintf("wrote %s/grand_canyon.mp4 (%.1f MB) and grand_canyon.webp (%.1f MB)\n", out, file.size(film)/1e6, file.size(webp)/1e6))
