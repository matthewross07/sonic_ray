\name{sr_world}
\alias{sr_world}
\title{Put a place on the web: one HTML file that opens on any phone or computer}
\description{The sun's shadows and the sky's soft light are path traced on this Mac and baked into two small pictures, so the page needs no special hardware, no server, and no internet. It plays the tour; anyone can take over by dragging, and move the sun.}
\usage{sr_world(place, file, tour = sr_tour(place), points = NULL, size = c("medium", "small", "large"))}
\arguments{
\item{place}{from [sr_place()] or [sr_terrain()].}
\item{file}{the .html to write (an existing file is never replaced).}
\item{tour}{a camera path from [sr_tour()]. A `text` column in its stops becomes captions.}
\item{points}{optional data frame of things to mark: `lat` and `lon`, `label`, and optionally `color`.}
\item{size}{"small" (about 0.5 MB), "medium" (about 1 MB) or "large" (about 3 MB).}
}
\value{invisibly, the path of the page.}
