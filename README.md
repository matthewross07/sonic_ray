# sonicray

**Path-traced films and web pages of any place on Earth, and films of sensor networks made of light, for Apple Silicon Macs.**
Three lines of R for a real place in daylight. For many lights, render each one once on the GPU, then re-time, re-colour and re-cut the film in seconds.

<p align="center"><img src="docs/media/grand_canyon.webp" width="800" alt="A block of the Grand Canyon, cut out of the Earth and floating in the dark. First light catches the rims, the day crosses the canyon, and the last light fades."></p>
<p align="center"><sub><b>Real data.</b> One day of light over 18 km of the Grand Canyon, in 12 seconds, from <code>sr_place()</code> and <code>sr_film()</code>. It renders in under 10 s on an M4 Pro. Heights are drawn 1.1 times taller than life.
<a href="docs/media/grand_canyon.mp4">Full-quality mp4</a> · <a href="tools/readme_film.R">the script</a><br>
Elevation: Terrain Tiles by Mapzen and others, including USGS 3DEP, SRTM and GMTED2010 (<a href="https://github.com/tilezen/joerd/blob/master/docs/attribution.md">full list</a>). Image: <a href="https://cloudless.eox.at">EOxCloudless</a> by EOX IT Services GmbH, contains modified Copernicus Sentinel data 2016, CC BY 4.0, recoloured.</sub></p>

> **I am inspired by Tyler Morgan-Wall.** This project is my attempt to follow in the footsteps of [Tyler Morgan-Wall](https://github.com/tylermorganwall)'s
> [rayshader](https://github.com/tylermorganwall/rayshader) and [rayrender](https://github.com/tylermorganwall/rayrender), which made path-traced 3D maps and films
> possible from R. I am *super inspired* by all he has done. I am **not affiliated with him** and this repository contains **none of his code**: it is an independent implementation of the
> same *idea* for Apple GPUs. If you want the full-featured CPU renderer, use rayrender. See [ACKNOWLEDGEMENTS.md](ACKNOWLEDGEMENTS.md).
>
> **I built this with AI.** I directed Anthropic's Claude Sonnet 5.5 and Opus 5.5 (in Claude Code), and Claude wrote most of the code and docs. See [AI_ATTRIBUTION.md](AI_ATTRIBUTION.md).

## Install (Apple Silicon Mac, macOS 14+, R 4.3 or newer)

```bash
xcode-select --install                      # compiler (skip if already installed)
brew install ffmpeg                         # video encoder
```
```r
install.packages("remotes")
remotes::install_github("matthewross07/sonic_ray")
```
Or run `./install.sh` from a clone, which does all of the above and then `sr_doctor()`.

## Any place on Earth, in three lines

```r
library(sonicray)
p <- sr_place(36.10, -112.10, km = 18, name = "Grand Canyon")   # real elevation and a satellite image
sr_world(p, "canyon.html")     # a 3D page anyone can open: about 1 MB, any phone or computer, no internet needed
sr_film(p, "canyon.mp4", quality = "final")    # a 40 s path-traced film in 1080p, in under 20 s on an M4 Pro
```
You need a Mac to make the page, but not to look at it. The sun's shadows are path traced once and travel with the page, so people can turn the land, zoom, and drag the sun across the sky.
`sr_terrain()` does the same with your own elevation grid, `sr_tour()` lets you direct the camera, and `sr_photo()` makes one still.
`quality = "2k"` (2560 x 1440) renders the same film in about 30 s. I stop there: 4K takes four times the work of 1080p on every frame, and `sr_film()` warns you if you ask for it.

**[How to make it beautiful](docs/MAKE_IT_BEAUTIFUL.md)**: one page of rules, and `sr_critique()` points out what is dull before you render.

## Try the light-layer demo (a few seconds, no data needed)

```r
library(sonicray)
sr_doctor()                    # checks the Mac and prints the exact fix for anything missing
sr_demo("my_demo")             # SYNTHETIC data -> GPU light layers -> GPU compositor -> my_demo/demo_draft.mp4 (about 4 s; open it)
```
**The demo data are synthetic.** I invented the mountain valley, the river, the sensors and the "samples". They show the pipeline and file formats, not real measurements.
To use real sensors and a real elevation model, see [docs/BRING_YOUR_OWN_DATA.md](docs/BRING_YOUR_OWN_DATA.md).

<p align="center"><img src="docs/media/demo_synthetic.webp" width="800" alt="Synthetic demo: at night, sensors light up one by one along a river in an invented mountain valley, and a firework goes up for each sample"></p>
<p align="center"><sub><b>Synthetic data.</b> An invented valley, sensors and samples from <code>sr_demo()</code>: every light is its own layer, and the film is their sum.
<a href="docs/media/demo_synthetic.mp4">mp4</a> · <a href="docs/media/demo_quick_sheet.png">quick sheet</a> · <a href="tools/readme_demo.R">the script</a></sub></p>

## A real-data example

I made the full **Cache la Poudre** film (130 s, 1080p30) with this package from real data: real elevation, 18 real sonde sites and real Water Quality Portal samples.
**[Watch it on Google Drive](https://drive.google.com/file/d/1ZK00RkxaJZzP5XXc6u0OaxfVcurk3Hm7/view?usp=sharing).** I made the soundtrack separately with Sonic Pi (see below).
I do not include the input data here, so I built the synthetic demo above for anyone to run.

## How fast

I measured the Cache la Poudre film (1080p30, 130 s, real data, the film that motivated this package) on an Apple M4 Pro:

| Stage | CPU workflow (rayrender + Python) | sonicray |
|---|---|---|
| 146 light layers | 39.3 min | **18 s** (128 samples per pixel; 58 s at 512) |
| Composite 3,900 frames | 15.7 min (measured, partly contended; about 10 min unloaded) | **61-75 s** with x264, **40-46 s** with the Apple hardware encoder |
| End to end | about 49-55 min | **about 65-100 s (30-50x)** |

*The CPU numbers measure my own earlier workflow (one render per light, 2x supersampling, adaptive sampling, scene rebuilt on every call). They do not benchmark rayrender, a general-purpose renderer.*

The synthetic demo takes about 4 s end to end at draft quality (960x540), 7 s at review (1280x720) and 22 s at final (1920x1080). Everything runs in one C++ process, in R and C++ only: no Python and no third-party libraries beyond Apple's own.
Method, what I tried that did not help, and parity numbers: [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

## Water (only when the water is the subject)

For films about the water itself (clarity, turbidity, objects seen through it), the path tracer can render a physically based water volume: Fresnel reflection, refraction, Beer-Lambert absorption and scattering.
**Rivers and lakes that are only map features do not need it**: leave it off and use the river mask, as the Poudre film does. See [docs/WATER.md](docs/WATER.md).

## Music (optional)

Soundtracks are **not part of the package**. I made the Poudre film's score with [Sonic Pi](https://sonic-pi.net) (a free, separate app): I asked an AI assistant to write a script locked to
the film's event times, recorded it, and muxed the `.wav` in with `sr_compose(..., audio = "score.wav")`. [docs/MUSIC_WITH_SONIC_PI.md](docs/MUSIC_WITH_SONIC_PI.md) has the recipe and a prompt you can give your assistant.

## Using it with an AI assistant

I built this package for AI assistants to drive. Point yours at **[AGENTS.md](AGENTS.md)** first. It tells the assistant which questions to ask you (colours, quality, speed, length, audio),
which design decisions I already settled (so you do not spend time re-debating them), and which traps cost the most time.

## What is new in 0.3

- **Places:** `sr_place()`, `sr_terrain()`, `sr_tour()`, `sr_film()`, `sr_photo()` and `sr_world()`: daylight films, stills and shareable web pages of any place on Earth.
- **`sr_critique()`** and [docs/MAKE_IT_BEAUTIFUL.md](docs/MAKE_IT_BEAUTIFUL.md), so the film is worth watching.
- **Memory no longer grows** with every render (0.2.0 leaked more than 100 MB on each 1080p render call), and a GPU failure is now an R error, not a black frame.
- **2K is the limit:** `quality = "2k"` is new, and 4K comes with a warning.
- New arguments for light layers: `seed`, a `river` mask and the sky's colours.

The full list is in [NEWS.md](NEWS.md). If you installed before 8 December 2026, install again: `packageVersion("sonicray")` should say 0.3.0.

## Documentation

| | |
|---|---|
| [AGENTS.md](AGENTS.md) | the briefing for AI assistants (start here if you are one) |
| [docs/MAKE_IT_BEAUTIFUL.md](docs/MAKE_IT_BEAUTIFUL.md) | one page on not being boring |
| [docs/BRING_YOUR_OWN_DATA.md](docs/BRING_YOUR_OWN_DATA.md) | synthetic demo vs real data; file formats |
| [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) | design, measurements, known gaps |
| [docs/WATER.md](docs/WATER.md) | 3D water rendering: when to use it (only when water is the subject), options, limits |
| [docs/MUSIC_WITH_SONIC_PI.md](docs/MUSIC_WITH_SONIC_PI.md) | optional: add a synced soundtrack |
| [NEWS.md](NEWS.md) | what changed in each version |
| [AI_ATTRIBUTION.md](AI_ATTRIBUTION.md) | what the AI did, what I did, what we verified |
| [ACKNOWLEDGEMENTS.md](ACKNOWLEDGEMENTS.md) | credits |

I license this under GPL-3, the same licence as rayshader and rayrender. [NOTICE](NOTICE) lists third-party components. macOS on Apple Silicon only.
