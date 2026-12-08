\name{sr_terrain}
\alias{sr_terrain}
\title{Use your own elevation grid with [sr_world()], [sr_film()] or [sr_photo()]}
\description{Use your own elevation grid with [sr_world()], [sr_film()] or [sr_photo()]}
\usage{sr_terrain(H, km, name = "", lat = 40, lon = 0, image = NULL, exaggerate = NULL, credit = "", river = NULL)}
\arguments{
\item{H}{matrix of heights in metres. Row 1 is the northern edge and column 1 the western edge.}
\item{km}{width of the grid, in kilometres (the length follows from the shape of `H`).}
\item{name}{a title.}
\item{lat,lon}{latitude (sets the sun's path) and longitude of the centre.}
\item{image}{optional picture to drape over the land: rows x columns x 3, values 0 to 1 as in a PNG or JPEG.}
\item{exaggerate}{how much taller to draw heights than they are (chosen for you if left out).}
\item{credit}{where the data came from.}
\item{river}{optional matrix the size of the picture, 0 to 1, that glows blue in films.}
}
\value{a `sonicray_place`.}
