\name{sr_place}
\alias{sr_place}
\title{Get a real place: land from anywhere on Earth, ready for [sr_world()], [sr_film()] or [sr_photo()]}
\description{Downloads open elevation and (optionally) satellite tiles for a square of land. The tile requests tell those two public services which area you asked for. Tiles are kept in a cache, so asking twice is instant.}
\usage{sr_place(lat, lon, km = 20, name = "", colors = c("satellite", "map"), detail = 768L, exaggerate = NULL, cache = tools::R_user_dir("sonicray", "cache"))}
\arguments{
\item{lat,lon}{the centre, in decimal degrees (south and west are negative).}
\item{km}{width of the square, in kilometres.}
\item{name}{a title, such as "Cache la Poudre Canyon".}
\item{colors}{"satellite" for a Sentinel-2 image (a few places have leftover clouds), or "map" for colours made from height and slope.}
\item{detail}{points along each side (default 768).}
\item{exaggerate}{how much taller to draw heights than they are. By default, 1 (true to life) for mountains and canyons, and up to 4 for gentle land; printing the place tells you, and web pages say so.}
\item{cache}{folder for downloaded tiles.}
}
\value{a `sonicray_place`.}
