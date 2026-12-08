# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Opus 5.5); see AI_ATTRIBUTION.md.
# Get a piece of the Earth, ready to film or to put on the web.

#' Get a real place: land from anywhere on Earth, ready for [sr_world()], [sr_film()] or [sr_photo()]
#'
#' Downloads open elevation and (optionally) satellite tiles for a square of land. The tile requests tell those two public services which area you asked for. Tiles are kept in a cache, so asking twice is instant.
#' @param lat,lon the centre, in decimal degrees (south and west are negative).
#' @param km width of the square, in kilometres.
#' @param name a title, such as "Cache la Poudre Canyon".
#' @param colors "satellite" for a Sentinel-2 image (a few places have leftover clouds), or "map" for colours made from height and slope.
#' @param detail points along each side (default 768).
#' @param exaggerate how much taller to draw heights than they are. By default, 1 (true to life) for mountains and canyons, and up to 4 for gentle land; printing the place tells you, and web pages say so.
#' @param cache folder for downloaded tiles.
#' @return a `sonicray_place`.
#' @export
sr_place <- function(lat, lon, km = 20, name = "", colors = c("satellite", "map"), detail = 768L, exaggerate = NULL, cache = tools::R_user_dir("sonicray", "cache")) {
  colors <- match.arg(colors); stopifnot(abs(lat) < 80, abs(lon) <= 180, km > 0.5, km <= 500)
  g <- seq(-km/2, km/2, length.out = detail)
  la <- lat - g/111.32; lo <- lon + g/(111.32*cos(lat*pi/180))                       # rows run north to south, columns west to east
  H <- tiles(la, lo, "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%z/%x/%y.png", 14L, cache, "elevation")
  H <- pmax(H[, , 1] - 32768, 0)                                                      # the sea floor is drawn as flat water
  img <- NULL; credit <- "Elevation: Terrain Tiles by Mapzen and others, including USGS 3DEP, SRTM and GMTED2010 (full list: github.com/tilezen/joerd/blob/master/docs/attribution.md)"
  if (colors == "satellite") {
    img <- tiles(la, lo, "https://tiles.maps.eox.at/wmts/1.0.0/s2cloudless_3857/default/g/%z/%y/%x.jpg", 14L, cache, "satellite")/255
    credit <- paste0(credit, ". Image: EOxCloudless (cloudless.eox.at) by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0, recoloured")
  }
  sr_terrain(H, km, name = name, lat = lat, image = img, exaggerate = exaggerate, credit = credit, lon = lon)
}

# Tiles for a grid of latitudes and longitudes, joined and resampled: rows x cols x 3, values 0 to 255.
tiles <- function(la, lo, url, zmax, cache, what) {
  n <- length(la); merc <- function(d) (1 - asinh(tan(d*pi/180))/pi)/2
  cell <- abs(lo[2] - lo[1]); z <- min(zmax, max(1L, as.integer(ceiling(log2(360/256/cell)))))
  repeat { k <- 2^z; X <- (lo + 180)/360*k*256 - .5; Y <- merc(la)*k*256 - .5; tx <- floor(min(X)/256):floor((max(X) + 1)/256); ty <- floor(min(Y)/256):floor((max(Y) + 1)/256); if (length(tx)*length(ty) <= 64 || z == 1L) break; z <- z - 1L }
  ty <- ty[ty >= 0 & ty < k]
  dir <- file.path(path.expand(cache), what); dir.create(dir, recursive = TRUE, showWarnings = FALSE); ext <- sub(".*\\.", "", url)
  G <- expand.grid(x = tx, y = ty); G$f <- file.path(dir, sprintf("%d_%d_%d.%s", z, G$x %% k, G$y, ext))
  G$u <- mapply(function(x, y) gsub("%y", format(y, scientific = FALSE), gsub("%x", format(x, scientific = FALSE), gsub("%z", z, url, fixed = TRUE), fixed = TRUE), fixed = TRUE), G$x %% k, G$y)
  need <- which(!file.exists(G$f))
  if (length(need)) {
    message(sprintf("[sonicray] downloading %d %s tiles", length(need), what)); old <- options(timeout = max(120, getOption("timeout"))); on.exit(options(old))
    part <- paste0(G$f[need], ".part"); ok <- tryCatch(utils::download.file(G$u[need], part, method = "libcurl", mode = "wb", quiet = TRUE), error = function(e) 1, warning = function(w) 1)
    bad <- vapply(part, function(p) !file.exists(p) || is.null(tryCatch(read_tile(p, ext), error = function(e) NULL)), NA)
    file.rename(part[!bad], G$f[need][!bad]); unlink(part[bad])
    if (any(bad)) stop(sum(bad), " ", what, " tiles could not be downloaded. Check your internet connection and try again", if (what == "satellite") ", or use colors = \"map\"", ".")
  }
  M <- array(0, c(length(ty)*256L, length(tx)*256L, 3))
  for (i in seq_len(nrow(G))) { r <- match(G$y[i], ty); c <- match(G$x[i], tx); M[(r-1)*256 + 1:256, (c-1)*256 + 1:256, ] <- read_tile(G$f[i], ext) }
  if (what == "elevation") M <- array((M[, , 1]*256 + M[, , 2] + M[, , 3]/256), c(dim(M)[1:2], 1))      # height is packed into three bytes: unpack before blending
  vapply(seq_len(dim(M)[3]), function(b) bilinear(M[, , b], Y - ty[1]*256 + 1, X - tx[1]*256 + 1), matrix(0, n, n))*255
}
read_tile <- function(f, ext) { a <- if (ext == "png") png::readPNG(f) else jpeg::readJPEG(f); if (length(dim(a)) == 2) a <- array(a, c(dim(a), 3)); stopifnot(dim(a)[1] == 256, dim(a)[2] == 256); a[, , 1:3] }
bilinear <- function(M, r, c) {                                                    # sample matrix M at fractional rows r and columns c
  r <- pmin(pmax(r, 1), nrow(M)); c <- pmin(pmax(c, 1), ncol(M)); r0 <- pmin(floor(r), nrow(M) - 1); c0 <- pmin(floor(c), ncol(M) - 1); fr <- r - r0; fc <- rep(c - c0, each = length(r))
  a <- M[r0, c0]*(1-fr) + M[r0+1, c0]*fr; b <- M[r0, c0+1]*(1-fr) + M[r0+1, c0+1]*fr; a*(1-fc) + b*fc
}
resize <- function(M, nr, nc) { f <- if (nrow(M) > nr) floor(nrow(M)/nr) else 1; if (f > 1) M <- box_blur(M, f); bilinear(M, seq(1, nrow(M), length.out = nr), seq(1, ncol(M), length.out = nc)) }
box_blur <- function(M, k) { f <- function(v) { s <- stats::filter(v, rep(1/k, k)); s[is.na(s)] <- v[is.na(s)]; as.numeric(s) }; t(apply(apply(M, 2, f), 1, f)) }

#' Use your own elevation grid with [sr_world()], [sr_film()] or [sr_photo()]
#' @param H matrix of heights in metres. Row 1 is the northern edge and column 1 the western edge.
#' @param km width of the grid, in kilometres (the length follows from the shape of `H`).
#' @param name a title. @param lat,lon latitude (sets the sun's path) and longitude of the centre.
#' @param image optional picture to drape over the land: rows x columns x 3, values 0 to 1 as in a PNG or JPEG.
#' @param exaggerate how much taller to draw heights than they are (chosen for you if left out). @param credit where the data came from.
#' @param river optional matrix the size of the picture, 0 to 1, that glows blue in films.
#' @return a `sonicray_place`.
#' @export
sr_terrain <- function(H, km, name = "", lat = 40, lon = 0, image = NULL, exaggerate = NULL, credit = "", river = NULL) {
  H <- as.matrix(H); storage.mode(H) <- "double"; stopifnot(nrow(H) >= 16, ncol(H) >= 16, km > 0, is.null(exaggerate) || exaggerate > 0, abs(lat) < 80)
  if (any(!is.finite(H))) { warning("filling ", sum(!is.finite(H)), " missing heights with the lowest one"); H[!is.finite(H)] <- min(H[is.finite(H)]) }
  m <- max(dim(H)); if (m > 1536) H <- resize(H, round(nrow(H)*1536/m), round(ncol(H)*1536/m))
  kz <- km*(nrow(H) - 1)/(ncol(H) - 1); u <- 20/max(km, kz)                              # scene units: the longer side is 20
  if (is.null(exaggerate)) exaggerate <- round(min(max(.11*max(km, kz)*1000/max(diff(range(H)), 1), 1), 4), 1)      # steep land is drawn true; gentle land is helped a little
  Y <- (H - min(H))/1000*u*exaggerate
  lin <- if (is.null(image)) map_colors(H, km) else { stopifnot(length(dim(image)) == 3, dim(image)[3] >= 3); a <- pmin(pmax(image[, , 1:3], 0), 1)^2.2; g <- 0.13/max(mean(a), 1e-3); a <- a*min(g, 3); l <- rowMeans(a, dims = 2); for (k in 1:3) a[, , k] <- l + (a[, , k] - l)*1.12; a <- pmax(a, .006); .62*(1 - exp(-a/.62)) }
  if (max(dim(lin)[1:2]) > 2048) { s <- 2048/max(dim(lin)[1:2]); d <- round(dim(lin)[1:2]*s); lin <- vapply(1:3, function(k) resize(lin[, , k], d[1], d[2]), matrix(0, d[1], d[2])) }
  structure(list(H = H, Y = Y, size = c(km, kz)*u, units_per_km = u, name = name, lat = lat, lon = lon, albedo = lin, exaggerate = exaggerate, credit = credit, river = river, base = -1.1, env = new.env()), class = "sonicray_place")
}
#' @export
print.sonicray_place <- function(x, ...) { cat(sprintf("<sonicray place> %s\n  %.0f x %.0f km, %.0f to %.0f m, heights drawn %.2gx\n  next: sr_world(x, \"file.html\"), sr_film(x, \"file.mp4\") or sr_photo(x, \"file.png\")\n", if (nzchar(x$name)) x$name else "unnamed", x$size[1]/x$units_per_km, x$size[2]/x$units_per_km, min(x$H), max(x$H), x$exaggerate)); invisible(x) }

map_colors <- function(H, km) {                                                   # meadow, forest, rock, snow from height and slope
  cell <- km*1000/(ncol(H) - 1); n <- nrow(H); m <- ncol(H)
  sl <- sqrt((H[, c(2:m, m)] - H[, c(1, 1:(m-1))])^2 + (H[c(2:n, n), ] - H[c(1, 1:(n-1)), ])^2)/(2*cell); z <- (H - min(H))/max(diff(range(H)), 1); s <- pmin(pmax((sl - .35)/.5, 0), 1)
  P <- t(grDevices::col2rgb(c("#A0977A", "#747A5F", "#565F4E", "#7A7469", "#9A948A", "#E9EBEE"))/255)^2.2; R <- as.numeric(P[4, ])
  a <- vapply(1:3, function(k) { v <- matrix(stats::approx(c(0, .22, .5, .72, .86, 1), P[, k], z)$y, n, m); v*(1-s) + R[k]*.8*s }, matrix(0, n, m)); w <- H <= 0.5 & sl < .002
  for (k in 1:3) { v <- a[, , k]; v[w] <- c(.02, .06, .10)[k]; a[, , k] <- v }
  a
}

# The block of land as triangles (terrain first, then its four cut sides), uploaded to the GPU once and remembered.
gpu_of <- function(x) {
  if (!is.null(x$env$gpu)) return(x$env$gpu)
  if (!sr_metal_available()) stop("this needs an Apple Silicon Mac (M1 or newer); run sr_doctor()")
  Y <- x$Y; nr <- nrow(Y); nc <- ncol(Y); xs <- seq(-.5, .5, length.out = nc)*x$size[1]; zs <- seq(-.5, .5, length.out = nr)*x$size[2]
  V <- cbind(rep(xs, each = nr), as.vector(Y), rep(zs, times = nc)); UV <- cbind(V[, 1]/x$size[1] + .5, .5 - V[, 3]/x$size[2]); id <- matrix(seq_len(nr*nc), nr, nc)
  a <- as.vector(id[-nr, -nc]); b <- as.vector(id[-nr, -1]); c <- as.vector(id[-1, -nc]); d <- as.vector(id[-1, -1]); I <- rbind(cbind(a, c, b), cbind(b, c, d)) - 1L; storage.mode(I) <- "integer"
  N <- cpp_vertex_normals(V, I); nt <- nrow(I)
  for (s in list(list(id[1, ], c(0, 0, -1)), list(id[nr, ], c(0, 0, 1)), list(id[, 1], c(-1, 0, 0)), list(id[, nc], c(1, 0, 0)))) {
    k <- length(s[[1]]); top <- V[s[[1]], ]; bot <- top; bot[, 2] <- x$base; o <- nrow(V); j <- seq_len(k - 1)
    I <- rbind(I, cbind(o + j, o + k + j, o + j + 1) - 1L, cbind(o + j + 1, o + k + j, o + k + j + 1) - 1L); V <- rbind(V, top, bot); N <- rbind(N, matrix(s[[2]], 2*k, 3, byrow = TRUE)); UV <- rbind(UV, matrix(0, 2*k, 2))
  }
  storage.mode(I) <- "integer"; riv <- NULL
  if (!is.null(x$river)) { r <- resize(as.matrix(x$river), dim(x$albedo)[1], dim(x$albedo)[2]); riv <- array(c(r, r), c(dim(r), 2)) }
  x$env$gpu <- list(handle = sr_upload_mesh(list(vertices = V, normals = N, uvs = UV, indices = I), x$albedo, river = riv)$gpu_handle, terrain_tris = nt)
  x$env$gpu
}
