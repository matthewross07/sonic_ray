\name{sr_photo}
\alias{sr_photo}
\title{Make one path-traced picture of a place}
\description{Make one path-traced picture of a place}
\usage{sr_photo(place, file, t = 0, tour = sr_tour(place), width = 1920L, height = 1080L, samples = 256L)}
\arguments{
\item{place}{from [sr_place()] or [sr_terrain()].}
\item{file}{the .png to write.}
\item{t}{a moment of the tour, in seconds.}
\item{tour}{a camera path from [sr_tour()].}
\item{width,height}{size in pixels.}
\item{samples}{rays per pixel.}
}
\value{invisibly, the path of the picture.}
