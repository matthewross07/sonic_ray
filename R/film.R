# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Opus 5.5); see AI_ATTRIBUTION.md.
# The sun, the camera's path, and finished films and pictures.

sun_at <- function(lat, day, hour) {                                              # unit vectors (x east, y up, z south) for solar hours
  d <- -23.44*pi/180*cos(2*pi*(day + 10)/365); p <- lat*pi/180; h <- (hour - 12)*pi/12
  cbind(-cos(d)*sin(h), sin(p)*sin(d) + cos(p)*cos(d)*cos(h), -(cos(p)*sin(d) - sin(p)*cos(d)*cos(h)))
}
sun_hours <- function(lat, day) { d <- -23.44*pi/180*cos(2*pi*(day + 10)/365); h <- acos(pmin(pmax(-tan(lat*pi/180)*tan(d), -1), 1))*12/pi; if (h < 1) stop("the sun barely rises at latitude ", lat, " on day ", day, "; try another `day`"); 12 + c(-1, 1)*h }
ease <- function(x, a, b) { t <- pmin(pmax((x - a)/(b - a), 0), 1); t*t*(3 - 2*t) }
blend <- function(a, b, t) outer(1 - t, a) + outer(t, b)
# Colours of sun, sky and background for a sun this high (sine of elevation).  inst/web/world.html has the same numbers: change both.
light_for <- function(se) { d <- ease(se, -.02, .40); list(sun = blend(c(1, .45, .18), c(1, .92, .80), d)*2.1*ease(se, -.06, .07), hi = blend(c(.15, .20, .34), c(.34, .47, .72), d), lo = blend(c(.20, .17, .19), c(.30, .30, .30), d),
  bg_hi = blend(c(.003, .005, .013), c(.006, .012, .024), d), bg_lo = blend(c(.026, .015, .016), c(.020, .033, .052), d)) }

#' A camera path: the one thing that [sr_film()] and [sr_world()] both follow
#'
#' With no arguments, a slow turn from sunrise to sunset. To direct your own, give a few moments; everything between them is smooth.
#' @param place from [sr_place()] or [sr_terrain()].
#' @param seconds length of the default tour.
#' @param stops optional data frame, one row per moment: `t` (seconds), `az` (compass direction the camera looks from), `el` (degrees above the horizon), `dist` (1 just fits the whole block in the picture; smaller is closer), `hour` (solar time), and optionally `text` (a caption for the web page, shown until the next stop).
#' @param day day of the year, for the sun's path (default 250, early September).
#' @return a `sonicray_tour`.
#' @export
sr_tour <- function(place, seconds = 40, stops = NULL, day = 250) {
  h <- sun_hours(place$lat, day)
  if (is.null(stops)) { s <- c(0, .3, .7, 1); south <- if (place$lat >= 0) 0 else 180; stops <- data.frame(t = s*seconds, az = south + c(208, 196, 163, 150), el = c(20, 27, 28, 19), dist = c(.82, 1, 1, .86), hour = c(h[1] + .8, h[1] + 2.4, h[2] - 2, h[2] - .5)) }
  miss <- setdiff(c("t", "az", "el", "dist", "hour"), names(stops)); if (length(miss)) stop("`stops` needs a column named ", paste(miss, collapse = ", "))
  if (nrow(stops) < 2 || any(diff(stops$t) <= 0) || stops$t[1] != 0) stop("`stops` needs at least two rows, with `t` starting at 0 and increasing")
  if (any(stops$el < 4 | stops$el > 88) || any(stops$dist < .2)) stop("keep `el` between 4 and 88 degrees, and `dist` at 0.2 or more")
  structure(list(stops = stops, day = day, hours = h, at = function(t) as.data.frame(lapply(stops[c("az", "el", "dist", "hour")], function(v) if (nrow(stops) == 2) v[1] + (v[2] - v[1])*ease(t, stops$t[1], stops$t[2]) else stats::splinefun(stops$t, v, "monoH.FC")(t)))), class = "sonicray_tour")
}
FOV <- 27
# How far back the camera must be for the block to fit, whatever the land's shape and the picture's.  A soft maximum over the block's corners, so it never jerks.  world.html does the same.
fit_distance <- function(place, az, el, aspect) {
  a <- az*pi/180; e <- el*pi/180; th <- tan(FOV*pi/360); h <- max(place$Y) - place$base; total <- 0; px <- NULL
  for (sx in c(-.5, .5)*place$size[1]) for (sy in c(0, h)) for (sz in c(-.5, .5)*place$size[2]) {
    back <- sx*sin(a)*cos(e) + sy*sin(e) - sz*cos(a)*cos(e); side <- -sx*cos(a) - sz*sin(a); up <- -sx*sin(a)*sin(e) + sy*cos(e) + sz*cos(a)*sin(e)
    total <- total + exp(.8*(abs(side)/(th*aspect) + back)) + exp(.8*(abs(up)/th + back)); px <- c(px, list(c(side, back))) }
  D <- 1.04*log(total)/.8; n <- length(a); x <- vapply(px, function(v) v[1:n]/(D - v[n + 1:n]), numeric(n)); dim(x) <- c(n, 8); k <- 40
  list(D = D, shift = D*(log(rowSums(exp(k*x))) - log(rowSums(exp(-k*x))))/(2*k))                        # shift: sideways, to keep the block in the middle
}
camera_xyz <- function(place, p, aspect) { F <- fit_distance(place, p$az, p$el, aspect); D <- p$dist*F$D; a <- p$az*pi/180; e <- p$el*pi/180; aty <- place$base; at <- cbind(-F$shift*cos(a), aty, -F$shift*sin(a)); list(from = at + cbind(D*sin(a)*cos(e), D*sin(e), -D*cos(a)*cos(e)), at = at) }
frame_table <- function(place, tour, t, aspect) {                                    # 44 numbers per frame, in the order of FrameUniforms
  p <- tour$at(t); cam <- camera_xyz(place, p, aspect); n <- length(t); f <- cam$at - cam$from; f <- f/sqrt(rowSums(f^2)); r <- cbind(-f[, 3], 0, f[, 1]); r <- r/sqrt(rowSums(r^2))
  u <- cbind(r[, 2]*f[, 3] - r[, 3]*f[, 2], r[, 3]*f[, 1] - r[, 1]*f[, 3], r[, 1]*f[, 2] - r[, 2]*f[, 1]); s <- sun_at(place$lat, tour$day, p$hour); L <- light_for(s[, 2]); z <- rep(0, n)
  out <- cbind(cam$from, FOV*pi/180, f, aspect, r, z, u, z, s, .018, L$sun, 1.05, L$hi, .004, L$lo, z, L$bg_hi, z, L$bg_lo, z, matrix(c(.10, .42, .85, 0), n, 4, byrow = TRUE)); dimnames(out) <- NULL; stopifnot(ncol(out) == 44); out
}
film_size <- list(draft = c(960L, 540L, 8L), review = c(1280L, 720L, 8L), final = c(1920L, 1080L, 16L), `2k` = c(2560L, 1440L, 16L), `4k` = c(3840L, 2160L, 16L))

#' Make a path-traced film of a place
#'
#' Every frame goes from the graphics chip straight to the video encoder, so nothing is written to disk except the film.
#' @param place from [sr_place()] or [sr_terrain()]. @param file the .mp4 to write (an existing file is never replaced).
#' @param tour a camera path from [sr_tour()]. @param quality "draft" (960 x 540), "review" (1280 x 720), "final" (1920 x 1080), "2k" (2560 x 1440, plenty for almost anything) or "4k" (very slow: avoid).
#' @param fps frames per second. @param samples rays per pixel (default depends on quality).
#' @return invisibly, the path of the film.
#' @export
sr_film <- function(place, file, tour = sr_tour(place), quality = c("draft", "review", "final", "2k", "4k"), fps = 30, samples = NULL) {
  stopifnot(inherits(place, "sonicray_place"), inherits(tour, "sonicray_tour")); quality <- match.arg(quality); q <- film_size[[quality]]; if (quality == "4k") message("WARNING: 4k is very slow and makes huge files. \"2k\" is plenty for almost anything."); if (!is.null(samples)) q[3] <- as.integer(samples)
  file <- path.expand(file); if (file.exists(file)) stop(file, " already exists; choose a new name"); ff <- Sys.which("ffmpeg"); if (!nzchar(ff)) stop("ffmpeg is needed to write films: brew install ffmpeg")
  critique(place, tour, film = TRUE); t <- seq(0, max(tour$stops$t), by = 1/fps); g <- gpu_of(place); t0 <- proc.time()[3]; done <- FALSE; tmp <- paste0(file, ".part.mp4"); on.exit(if (!done) unlink(tmp))
  cmd <- sprintf("%s -v error -y -f rawvideo -pix_fmt rgba -s %dx%d -r %s -i - -vf scale=out_color_matrix=bt709:out_range=tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -preset veryfast -crf 17 -pix_fmt yuv420p -movflags +faststart %s", shQuote(ff), q[1], q[2], format(fps), shQuote(tmp))
  cpp_film(g$handle, frame_table(place, tour, t, q[1]/q[2]), q[1], q[2], q[3], g$terrain_tris, place$base, cmd, interactive()); file.rename(tmp, file); done <- TRUE; s <- proc.time()[3] - t0
  message(sprintf("[sonicray] %s: %.0f s of film in %.1f s (%.0f frames a second), %.1f MB", basename(file), max(t), s, length(t)/s, file.size(file)/1e6)); if (nzchar(place$credit)) message("[sonicray] credit to show with it: ", place$credit); invisible(file)
}

#' Make one path-traced picture of a place
#' @param place from [sr_place()] or [sr_terrain()]. @param file the .png to write.
#' @param t a moment of the tour, in seconds. @param tour a camera path from [sr_tour()].
#' @param width,height size in pixels. @param samples rays per pixel.
#' @return invisibly, the path of the picture.
#' @export
sr_photo <- function(place, file, t = 0, tour = sr_tour(place), width = 1920L, height = 1080L, samples = 256L) {
  stopifnot(length(t) == 1, inherits(place, "sonicray_place")); g <- gpu_of(place); v <- cpp_film(g$handle, frame_table(place, tour, t, width/height), as.integer(width), as.integer(height), as.integer(samples), g$terrain_tris, place$base, "")
  png::writePNG(aperm(array(as.integer(v), c(4, width, height))[1:3, , ], c(3, 2, 1))/255, path.expand(file)); invisible(file)
}

#' What would make this less boring?
#'
#' Short, practical suggestions about the light, the camera and the words. [sr_film()] and [sr_world()] print them before they start; `options(sonicray.critique = FALSE)` turns that off. See `docs/MAKE_IT_BEAUTIFUL.md`.
#' @param place from [sr_place()] or [sr_terrain()]. @param tour a camera path from [sr_tour()].
#' @return a character vector, empty if nothing stands out.
#' @export
sr_critique <- function(place, tour = sr_tour(place)) {
  S <- tour$stops; end <- max(S$t); t <- seq(0, end, length.out = 200); p <- tour$at(t); se <- sun_at(place$lat, tour$day, p$hour)[, 2]; out <- character(); add <- function(...) out <<- c(out, sprintf(...))
  turn <- diff(range(p$az)); speed <- max(abs(diff(p$az)))/(end/199)
  if (turn < 8 && diff(range(p$dist)) < .15) add("The camera barely moves. A slow drift of 15 to 60 degrees lets people see the shape of the land.")
  if (speed > 12) add("The camera swings at up to %.0f degrees a second, which can make people queasy. Stay under about 6.", speed)
  if (mean(se > sin(50*pi/180)) > .5) add("The sun is high most of the time, which flattens the land. Try `hour` near %.0f or %.0f.", tour$hours[1] + 1.5, tour$hours[2] - 1.5)
  if (mean(se < .02) > .4) add("It is dark for much of the film. Sunrise is at hour %.1f and sunset at %.1f.", tour$hours[1], tour$hours[2])
  if (diff(range(p$hour)) < 1) add("The light never changes. Moving the sun a few hours makes shadows sweep across the land.")
  if (end > 90) add("It runs %.0f seconds. Most ideas land better in under 60.", end)
  if (min(p$dist) > 1.3) add("The land is always far away. Bring `dist` down to about 1, and closer once.")
  rel <- diff(range(place$Y))/20; if (rel < .02) add("The land is nearly flat in this view. Try a smaller area, or exaggerate = %.0f (and say so).", min(10, ceiling(place$exaggerate*.04/max(rel, 1e-4))))
  if (!is.null(S$text)) { w <- lengths(strsplit(trimws(S$text[nzchar(trimws(S$text)) & !is.na(S$text)]), "\\s+")); if (any(w > 12)) add("A caption has %d words. Aim for 8 or fewer: let the picture say it.", max(w)); if (length(w) > end/5) add("%d captions in %.0f seconds is a lot to read. Leave time to look.", length(w), end) }
  out
}
critique <- function(place, tour, film = FALSE) if (!isFALSE(getOption("sonicray.critique"))) for (m in sr_critique(place, tour)) message("[sonicray] suggestion: ", m)
