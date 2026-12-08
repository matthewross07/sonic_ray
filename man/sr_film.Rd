\name{sr_film}
\alias{sr_film}
\title{Make a path-traced film of a place}
\description{Every frame goes from the graphics chip straight to the video encoder, so nothing is written to disk except the film.}
\usage{sr_film(place, file, tour = sr_tour(place), quality = c("draft", "review", "final", "2k", "4k"), fps = 30, samples = NULL)}
\arguments{
\item{place}{from [sr_place()] or [sr_terrain()].}
\item{file}{the .mp4 to write (an existing file is never replaced).}
\item{tour}{a camera path from [sr_tour()].}
\item{quality}{"draft" (960 x 540), "review" (1280 x 720), "final" (1920 x 1080), "2k" (2560 x 1440, plenty for almost anything) or "4k" (very slow: avoid).}
\item{fps}{frames per second.}
\item{samples}{rays per pixel (default depends on quality).}
}
\value{invisibly, the path of the film.}
