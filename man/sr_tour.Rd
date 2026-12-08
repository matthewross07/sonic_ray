\name{sr_tour}
\alias{sr_tour}
\title{A camera path: the one thing that [sr_film()] and [sr_world()] both follow}
\description{With no arguments, a slow turn from sunrise to sunset. To direct your own, give a few moments; everything between them is smooth.}
\usage{sr_tour(place, seconds = 40, stops = NULL, day = 250)}
\arguments{
\item{place}{from [sr_place()] or [sr_terrain()].}
\item{seconds}{length of the default tour.}
\item{stops}{optional data frame, one row per moment: `t` (seconds), `az` (compass direction the camera looks from), `el` (degrees above the horizon), `dist` (1 just fits the whole block in the picture; smaller is closer), `hour` (solar time), and optionally `text` (a caption for the web page, shown until the next stop).}
\item{day}{day of the year, for the sun's path (default 250, early September).}
}
\value{a `sonicray_tour`.}
