# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Opus 5.5); see AI_ATTRIBUTION.md.
# One HTML file that anyone can open: the light is path traced here, once, and travels with the page.

#' Put a place on the web: one HTML file that opens on any phone or computer
#'
#' The sun's shadows and the sky's soft light are path traced on this Mac and baked into two small pictures, so the page needs no special hardware, no server, and no internet. It plays the tour; anyone can take over by dragging, and move the sun.
#' @param place from [sr_place()] or [sr_terrain()]. @param file the .html to write (an existing file is never replaced).
#' @param tour a camera path from [sr_tour()]. A `text` column in its stops becomes captions.
#' @param points optional data frame of things to mark: `lat` and `lon`, `label`, and optionally `color`.
#' @param size "small" (about 0.5 MB), "medium" (about 1 MB) or "large" (about 3 MB).
#' @return invisibly, the path of the page.
#' @export
sr_world <- function(place, file, tour = sr_tour(place), points = NULL, size = c("medium", "small", "large")) {
  stopifnot(inherits(place, "sonicray_place"), inherits(tour, "sonicray_tour")); file <- path.expand(file); if (file.exists(file)) stop(file, " already exists; choose a new name")
  critique(place, tour); t0 <- proc.time()[3]; z <- list(small = c(256, 640, .72), medium = c(384, 1024, .80), large = c(640, 1792, .86))[[match.arg(size)]]; asp <- place$size/max(place$size); grid <- pmax(round(z[1]*rev(asp)), 16); px <- pmax(round(z[2]*rev(asp)), 64)
  H <- resize(place$Y, grid[1], grid[2]); ymax <- max(H, 1e-6); q <- t(round(H/ymax*16383)); d <- rbind(c(q[1, 1], diff(q[1, ])), diff(q)); d <- as.integer(d); zz <- ifelse(d >= 0, 2L*d, -2L*d - 1L)                      # row by row: difference from the point to the west
  heights <- memCompress(as.raw(c(bitwAnd(zz, 255L), bitwShiftR(zz, 8L))), "gzip")
  g <- gpu_of(place); n <- 160L; suns <- sun_at(place$lat, tour$day, seq(tour$hours[1], tour$hours[2], length.out = n)); suns[, 2] <- pmax(suns[, 2], .004)
  b <- array(cpp_bake_light(g$handle, c(-.5, .5, -.5, .5)*rep(place$size, each = 2), max(place$Y) + 1, px[2], px[1], 512L, suns), c(3, px[2], px[1])); light <- rbind(t(b[1, , ]), t(b[2, , ]), t(b[3, , ]))
  a <- place$albedo; a <- vapply(1:3, function(k) resize(a[, , k], px[1], px[2]), matrix(0, px[1], px[2]))^(1/2.2); b64 <- function(r) gsub("\n", "", jsonlite::base64_enc(r), fixed = TRUE)
  S <- tour$stops; end <- max(S$t); dt <- .25; p <- tour$at(seq(0, end, by = dt)); cap <- list(); if (!is.null(S$text)) for (i in which(nzchar(S$text) & !is.na(S$text))) cap <- c(cap, list(list(a = S$t[i], b = if (i < nrow(S)) S$t[i + 1] else end + 1, text = S$text[i])))
  pts <- list(); if (!is.null(points)) { x <- (points$lon - place$lon)*111.32*cos(place$lat*pi/180)*place$units_per_km; y <- -(points$lat - place$lat)*111.32*place$units_per_km; out <- abs(x) > place$size[1]/2 | abs(y) > place$size[2]/2; if (any(out)) warning(sum(out), " points lie outside the place and were left out"); col <- if (is.null(points$color)) rep("#3C9AF0", nrow(points)) else points$color
    for (i in which(!out)) { if (!grepl("^#[0-9A-Fa-f]{6}$", col[i])) stop("point colors must look like #3C9AF0"); pts <- c(pts, list(list(x = x[i], z = y[i], label = as.character(points$label[i]), color = col[i]))) } }
  note <- paste0(if (nzchar(place$credit)) paste0(place$credit, ". "), if (place$exaggerate != 1) sprintf("Heights drawn %.2g times taller than life. ", place$exaggerate), "Shadows are path traced for day ", tour$day, " of the year; times are solar. Made with sonicray.")
  J <- jsonlite::toJSON(list(title = place$name, credit = note, lat = place$lat, day = tour$day, hours = tour$hours, grid = grid, size = place$size, yscale = ymax/16383, base = place$base, dt = dt, path = as.list(round(p, 4)), captions = cap, points = pts,
    heights = b64(heights), color = b64(jpeg::writeJPEG(a, raw(), z[3])), light = b64(jpeg::writeJPEG(light, raw(), z[3] + .06))), auto_unbox = TRUE, digits = NA)
  L <- readLines(system.file("web", "world.html", package = "sonicray"), warn = FALSE); i <- grep("/*DATA*/", L, fixed = TRUE); k <- regexpr("/*DATA*/", L[i], fixed = TRUE); L[i] <- paste0(substr(L[i], 1, k - 1), gsub("<", "\\u003c", J, fixed = TRUE), substring(L[i], k + 8))
  writeLines(L, file, useBytes = TRUE); message(sprintf("[sonicray] %s: %.2f MB, made in %.1f s", basename(file), file.size(file)/1e6, proc.time()[3] - t0)); invisible(file)
}
