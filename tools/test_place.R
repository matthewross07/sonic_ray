#!/usr/bin/env Rscript
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Opus 5.5); see AI_ATTRIBUTION.md.
# Checks of places, daylight films and web pages on an invented hill (no internet). Exits with an error if anything fails.
suppressPackageStartupMessages(library(sonicray)); sr <- asNamespace("sonicray"); d <- tempfile("sr_place"); dir.create(d); f <- function(x) file.path(d, x)
fails <- function(e) inherits(try(e, silent = TRUE), "try-error"); ok <- function(what, x) { if (!isTRUE(x)) stop("FAILED: ", what); cat("ok  ", what, "\n") }

# the sun
s <- sr$sun_at(40, 81, c(6, 12, 18)); ok("equinox: rises due east, noon in the south, sets due west", s[1, 1] > .99 && s[2, 3] > 0 && abs(s[2, 1]) < 1e-9 && s[3, 1] < -.99)
ok("equinox noon at 40 N stands 50 degrees high", abs(asin(s[2, 2])*180/pi - 50) < 1); ok("southern noon is in the north", sr$sun_at(-35, 81, 12)[3] < 0)
ok("refuses polar night", fails(sr_tour(sr_terrain(matrix(runif(400), 20), 5, lat = 75), day = 355)))

# an east-west ridge and a lone peak in the north-west corner: which way is up?
n <- 160; g <- seq(-1, 1, length.out = n); H <- 900*exp(-outer((g + .6)^2, (g + .6)^2, "+")*30) + 200*matrix(exp(-g^2*60), n, n); p <- sr_terrain(H, 12, "Test hill", lat = 40, exaggerate = 2)
ok("block is 20 units wide", all.equal(p$size, c(20, 20))); tour <- sr_tour(p, 4)
whole <- tour; whole$at <- function(t) { v <- tour$at(t); v$dist <- 1; v }
for (asp in c(16/9, 1, 9/16)) { cam <- sr$frame_table(p, whole, seq(0, 4, .5), asp); worst <- 0
  for (i in seq_len(nrow(cam))) for (X in c(-10, 10)) for (Y in c(p$base, max(p$Y))) for (Z in c(-10, 10)) { v <- c(X, Y, Z) - cam[i, 1:3]; z <- sum(v*cam[i, 5:7]); worst <- max(worst, abs(sum(v*cam[i, 9:11])/z/tan(27*pi/360)/asp), abs(sum(v*cam[i, 13:15])/z/tan(27*pi/360))) }
  ok(sprintf("the whole block fits in a %.2f picture (reaches %.0f%% of the way out)", asp, 100*worst), worst < 1.005) }

# pictures
top <- sr_tour(p, stops = data.frame(t = c(0, 1), az = 180, el = 88, dist = 1, hour = 12)); sr_photo(p, f("a.png"), tour = top, width = 320L, height = 320L, samples = 64L); a <- png::readPNG(f("a.png"))
ok("a picture has light and shade", mean(a) > .02 && sd(a) > .03); u <- sr_terrain(H, 12, image = array(rep(c(1, .02, .02), each = n*n)*as.vector(outer(g < 0, g < 0)) + .02, c(n, n, 3)), exaggerate = 1)
sr_photo(u, f("b.png"), tour = top, width = 320L, height = 320L, samples = 64L); b <- png::readPNG(f("b.png")); r <- b[, , 1] - b[, , 3]; ok("north is up and west is left", which.max(c(mean(r[1:160, 1:160]), mean(r[1:160, 161:320]), mean(r[161:320, 1:160]), mean(r[161:320, 161:320]))) == 1)

# baked light: a flat plain sees all of the sky all day; the hill shades its neighbour
e <- sr$gpu_of(flat <- sr_terrain(matrix(0, 32, 32), 5, exaggerate = 1)); S <- sr$sun_at(40, 172, seq(6, 18, length.out = 40)); B <- array(sr$cpp_bake_light(e$handle, c(-10, 10, -10, 10), 1, 32L, 32L, 256L, S), c(3, 32, 32)); ok("a plain sees the whole sky, all day", min(B[1, , ]) > .999 && max(B[2, , ]) == 0 && min(B[3, , ]) == 1)
B <- array(sr$cpp_bake_light(sr$gpu_of(p)$handle, c(-10, 10, -10, 10), max(p$Y) + 1, 64L, 64L, 256L, sr$sun_at(40, 355, seq(7.6, 16.4, length.out = 60))), c(3, 64, 64)); row <- 13; ok("the land west of a peak gets the sun later than the land east of it", mean(B[2, 4:8, row]) > mean(B[2, 18:24, row]) + .05)

# film and page
m <- sr_film(p, f("t.mp4"), tour, "draft"); dur <- as.numeric(system(sprintf("ffprobe -v error -show_entries format=duration -of csv=p=0 %s", shQuote(m)), intern = TRUE)); ok("the film is as long as the tour", abs(dur - 4) < .1)
w <- sr_world(p, f("t.html"), tour, data.frame(lat = 40, lon = 0, label = "</script><b>x"), size = "small"); L <- paste(readLines(w, warn = FALSE), collapse = "\n"); J <- jsonlite::fromJSON(sub(".*<script id=\"data\" type=\"application/json\">(.*?)</script>.*", "\\1", L), simplifyVector = FALSE)
ok("the page carries its data, and labels cannot break it", J$points[[1]]$label == "</script><b>x" && lengths(regmatches(L, gregexpr("</script>", L))) == 2); ok("the page needs nothing from the internet", !grepl("(src|href)=[\"']?https?:", L))
z <- as.integer(memDecompress(jsonlite::base64_dec(J$heights), "gzip")); N <- length(z)/2; z <- z[1:N] + 256L*z[N + 1:N]; dd <- ifelse(z %% 2 == 0, z/2, -(z + 1)/2); R <- matrix(dd, ncol = J$grid[[1]]); R[1, ] <- cumsum(R[1, ]); R <- t(apply(R, 2, cumsum))*J$yscale; ok("heights survive the trip", max(abs(R - sr$resize(p$Y, J$grid[[1]], J$grid[[2]]))) < J$yscale)
ok("never replaces a film or a page", fails(sr_film(p, m, tour)) && fails(sr_world(p, w, tour))); ok("explains bad stops", fails(sr_tour(p, stops = data.frame(t = 0:1))))

# boredom
dull <- sr_tour(p, stops = data.frame(t = c(0, 100), az = 180, el = 40, dist = 2, hour = 12, text = "word word word word word word word word word word word word word word")); say <- paste(sr_critique(p, dull), collapse = " ")
ok("notices a dull film", all(vapply(c("barely moves", "light never changes", "100 seconds", "far away", "14 words"), grepl, NA, say))); ok("leaves the default tour alone", !length(sr_critique(p)))
cat("all good\n")
