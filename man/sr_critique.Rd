\name{sr_critique}
\alias{sr_critique}
\title{What would make this less boring?}
\description{Short, practical suggestions about the light, the camera and the words. [sr_film()] and [sr_world()] print them before they start; `options(sonicray.critique = FALSE)` turns that off. See `docs/MAKE_IT_BEAUTIFUL.md`.}
\usage{sr_critique(place, tour = sr_tour(place))}
\arguments{
\item{place}{from [sr_place()] or [sr_terrain()].}
\item{tour}{a camera path from [sr_tour()].}
}
\value{a character vector, empty if nothing stands out.}
