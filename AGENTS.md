# AGENTS.md: briefing for AI assistants driving sonicray

Read this before you touch the code or render anything. I wrote it so that you and the user spend their time on the film, not on re-deciding the pipeline.
(`CLAUDE.md` and `GEMINI.md` import this file.)

## What this is
`sonicray` does two things. Since 0.3 it makes **daylight films, stills and web pages of any real place** in a few lines (`sr_place()`, `sr_film()`, `sr_photo()`, `sr_world()`).
And it makes films of 3D terrain lit by many individual lights (sensors, samples). There, light is linear, so **a frame is a weighted sum of "light layers"**:
render each light once on the GPU (R package, `sr_render_light_layers`), then a GPU compositor (`sr_compose`, C++ + Metal, one process) re-times, re-colours and encodes in seconds.
Colours, timing and length are cheap to change; terrain, camera and lights are not (they need new layers). Apple Silicon Mac only.

## 0. Pick the right tool
| The user wants | Use | Takes |
|---|---|---|
| **a real place people can explore**, or anything to share by link or phone | `sr_place()` then `sr_world()`: one HTML file, opens anywhere, no Mac needed to view it | seconds |
| a film of a real place in daylight | `sr_place()` then `sr_film()` | seconds |
| a film of many individual lights (sensors, samples) | the light-layer pipeline, below | about a minute |

For the first two, start on the defaults and show the result; sections 1 to 3 are for light-layer films.
First check `packageVersion("sonicray")`: it must be 0.3.0 or later (see section 5).

> **WARNING: DO NOT RENDER IN 4K. 2K (2560x1440) is plenty, and it is the limit.**
> 4K takes forever: four times the work of 1080p on every frame, with huge files. With many lights, shadows and reflections it is far worse: one 90-second film of fireworks was still rendering in 4K after 12 minutes, when its low-resolution draft had taken 24 seconds.
> - Draft small, show the user, then render the final **once**, at 1080p or 2K.
> - This covers **every** render: `sr_film()`, light layers, and any renderer or script you write yourself.
> - Never choose 4K on your own, and "maximum beauty", "best quality" or "final" does **not** mean 4K. Spend the time on light, colour and motion instead.
> - Only if the user asks for 4K by name: time about 30 finished frames, tell them how long the whole film will take, suggest 2K, and wait for a yes.

**Do not make boring things.** Before choosing a camera, a colour or a word, read [docs/MAKE_IT_BEAUTIFUL.md](docs/MAKE_IT_BEAUTIFUL.md) (one page). At the least:
write the surprise in one sentence before you render; keep the sun low and to the side; drift the camera slowly; use three colours at most, each meaning one thing; almost no words; under 60 seconds; and **look at stills yourself, and fix what is dull, before you show the user**. Act on what `sr_critique()` prints, or tell the user why not.

## 1. Before you render, ASK THE USER
Do not pick design values silently. Ask these (run `sr_intake()` to print them with defaults and costs; `sr_intake(json = TRUE)` for machine-readable). Accept "defaults" as an answer.

1. **Data**: synthetic demo or real? If real: which sensors/samples, what coordinates, what time range maps to the film?
2. **Purpose and length**: slide, web, large screen? How many seconds?
3. **Quality**: `draft` (960x540) -> `review` (1280x720) -> `final` (1920x1080). Start at draft. 2K is the most anyone needs; **do not offer 4K**.
4. **Colours**: a colour for each of up to 3 measured parameters, sensor beacons, terrain glow. Colour-blind-safe needed?
5. **Water**: is the water itself the subject, or are rivers and lakes only map features? (default: map features, **do not enable the water volume**; see `docs/WATER.md`)
6. **Look**: night only (default) or also sunrise/sky? Stars? On-screen text? (default: **no text**, the presenter narrates)
7. **Speed vs file size**: Apple hardware encoder (fastest, frees the CPU, files about 3x bigger) or x264 (small files)?
8. **Audio**: none, or a .wav to mux (with offset)? Music is optional and outside the package: see `docs/MUSIC_WITH_SONIC_PI.md`.
9. **Output**: folder and a NEW file name (never overwrite an approved film).

Show the user a **quick sheet** (`sr_sheet()`) or a draft before any slow render, and get approval before `final`.

## 2. Decisions I already settled (do not relitigate)
- Sphere lights only; exact analytic illuminance x stochastic shadow ray; up to 32 lights per GPU pass.
- Layers are `float32` RGB `.f32` files, row-major, one file per light. Do not change the format.
- Compositing happens on the GPU in one C++ process; the CPU only builds a `FrameSpec` per frame (`src/comp_types.h`). **To change the look of a film, edit or write a story** (`src/comp_stories.cpp`), not the compositor (`src/comp_engine.cpp`).
- Presets (`sr_presets()`): draft 32 samples per pixel, review 128, final 256. There is no denoiser: raw layers beat denoised ones from about 32 spp up (see `docs/HOW_IT_WORKS.md`).
- Encoding: Apple hardware HEVC for draft and review (about 40 s for the Poudre film, big files); x264 `slow` crf 13 for final (about 60 s, small files).
- **Water volume: only when water is the subject.** `sr_upload_mesh(water = ...)` renders physically based water (Fresnel, refraction, Beer-Lambert, scattering) for films about the water itself: clarity, turbidity, submerged objects. For rivers and lakes that are just features on a map (sensor networks, the Poudre film), **leave `water = NULL`**: the albedo texture and the `riv` mask already draw them, and the volume adds 15-35% render time and sun-glitter noise. Ask the user if unsure. Details and limits: `docs/WATER.md`.
- 8-bit textures decode as value^2.2 (sRGB). Decode position maps with ^(1/2.2).
- No text is ever drawn into a film. Synthetic data must be labelled synthetic wherever it is shown.

## 3. Workflow
```r
p <- sr_place(36.10, -112.10, km = 18, name = "Grand Canyon")   # anywhere on Earth; sr_terrain() for your own grid
sr_photo(p, "look.png", t = 14)                                # look first
sr_world(p, "canyon.html")                                     # points = data.frame(lat, lon, label, color) marks sites
sr_film(p, "canyon.mp4", quality = "draft")                    # draft, review, final, 2k (never 4k unless asked: see section 0)
tour <- sr_tour(p, stops = data.frame(t = c(0, 20, 40), az = c(200, 180, 160), el = c(18, 30, 20), dist = c(.8, 1, .7), hour = c(7, 10, 17.5), text = c("", "Eight words at most", "")))
```
`sr_film()` and `sr_world()` follow the same tour. Show the place's `$credit` wherever a film is shown: the data licences require it (pages carry it under About).
- In a tour, `az` is the compass direction the camera looks **from**, and `dist = 1` just fits the whole block in the picture. Keep `dist` at 1 or more for a thumbnail or a title shot; go closer only on purpose.
- Stand on the far side of the land from the sun. The light then comes from the side or behind, and the cut sides of the block stay in shade (a sunlit side is a big orange slab that steals the eye).
- `sr_film()` and `sr_world()` never replace a file: give a new name. `sr_photo()` does replace.
- `sr_place()` downloads tiles from two public services (they learn which area you asked for) and keeps them in a cache. Your own grid goes through `sr_terrain(H, km, image = , river = )` and needs no internet.
- `tools/readme_film.R` is a complete worked example: the 12-second Grand Canyon film at the top of the README, and its looping WebP.

```r
library(sonicray); sr_doctor()                 # fix anything it prints, then continue
sr_demo("out", "draft")                        # synthetic end-to-end check (a few seconds)
```
```r
sr_sheet("LAYERS", "sheet.png", story = "network")                        # look at this first
sr_compose("LAYERS", "NEW.mp4", story = "network", quality = "draft")
sr_compose("LAYERS", "NEW_final.mp4", story = "network", quality = "final", audio = "score.wav", audio_offset = 0.64)
```
Changing colours, timing, sensor on-times, event data or length: edit `story.json` / `sensors.csv` / `events.csv` and **re-compose only** (seconds).
Changing terrain, camera, lights or resolution: **re-render layers** (about 25 s for the Poudre film). `R/demo.R` is the complete recipe for your own scene: mesh, GPU upload, one light per beacon and per site and parameter, `riv` and `stars` layers, and the story files.
Changing the narrative beyond what the data files control (sun, scans, seasons): copy `NetworkStory` or `PoudreStory` in `src/comp_stories.cpp`, register it in `make_story()` and reinstall. Stories are C++ today; an R-function story interface is not built.

## 4. Where things are
| | |
|---|---|
| `R/` | scene upload, GPU path tracing (`sr_render_light_layers`), demo |
| `src/`, `inst/metal/sonicray_pathtracer.metal` | Metal ray tracing bridge (Rcpp + Objective-C++) |
| `src/comp_*.cpp`, `inst/metal/sonicray_comp.metal` | GPU compositor: engine, kernels, sparks, stories, the threaded film pipeline |
| `R/place.R`, `R/film.R`, `R/world.R`, `src/film.cpp` | places, tours, daylight films, web pages, `sr_critique` |
| `inst/web/world.html` | the web page. Its light numbers repeat `light_for()` and `fit_distance()` in `R/film.R`: change both |
| `R/compose.R` | `sr_compose`, `sr_still`, `sr_sheet`, `sr_doctor`, `sr_intake`, `sr_presets` |
| `docs/` | make it beautiful, data guide, how it works, water rendering, music; `docs/media/` holds the pictures and films the docs show |
| `NEWS.md` | what changed in each version: add a line when you change behaviour |
| `tools/` | `make_rd.R` (help pages: run it from the repository root after editing a `#'` comment), `compare_pngs.R` (frame parity), `smoke_test.R`, `test_place.R` (places, films, web pages), `test_water.R` (closed-form water checks), `water_demo.R`, `readme_film.R` and `readme_demo.R` (the README's films and pictures) |

## 5. Traps that cost the most time
- **An old install.** Version 0.2.0 leaked more than 100 MB of memory on every 1080p render call, enough to stall the Mac on a long film, and returned black frames when the GPU failed. Both are fixed in 0.3.0. If `packageVersion("sonicray")` is older, reinstall before rendering anything long.
- **Moving camera, light layers:** pass `seed = <frame number>` to `sr_render_light_layers()`, or the noise sticks to the screen. (`sr_film()` does this itself.)
- **River mask:** give it to `sr_upload_mesh(river = )`; it comes back as `aovs$riv`. In 0.2.0 that was always zero.
- **Layers are baked**: terrain, texture, camera and light positions live inside the layers. Decide them before a final render.
- A killed render can leave a truncated `.f32` that looks done. Delete it if in doubt.
- Spark rasterisation is not bit-identical to the original CPU compositor, which is not in this repository (about 3% of pixels differ at spark edges; total light within 0.6%). Sky matches to 1/255.
- A tiny number of very bright pixels is normal (the firefly clamp is 50).
- More worker threads rarely help: x264 saturates the CPU, and the hardware encoder is GPU-bound. The default (3) is fine; each thread holds about 0.5 GB of GPU buffers.
- Hardware-encoded files are about 3x bigger than x264 files; use x264 for the version you share or archive.
- Do not look for a denoiser option: there is none (see section 2).
- Report what was measured vs estimated; say plainly what you did not verify.
- Do not push, publish or overwrite existing outputs without the user's explicit approval.

## 6. Credits
I am inspired by Tyler Morgan-Wall's rayshader and rayrender (I am not affiliated with him and share no code). Claude wrote most of this project under my direction: see `AI_ATTRIBUTION.md`, and keep the attribution if you extend the project.
