# sonicray news

## 0.3.0 (8 December 2026)

### New: any place on Earth
- `sr_place()` downloads open elevation and a satellite image for a square of land. `sr_terrain()` takes your own elevation grid, picture and river mask.
- `sr_film()` makes a path-traced daylight film. One Metal kernel does the sun, the sky, one bounce and the tone curve, and frames go straight to ffmpeg: about 10 times faster than rendering the same frames as layers through R at 16 samples per pixel, and 3 times at 96 (1080p, M4 Pro, without the encoder).
- `sr_world()` writes one self-contained web page (about 1 MB) that anyone can turn, zoom and light at any time of day, on any phone or computer.
- `sr_photo()` makes one still, and `sr_tour()` directs the camera and the sun for all three.
- `sr_critique()` and [docs/MAKE_IT_BEAUTIFUL.md](docs/MAKE_IT_BEAUTIFUL.md) say what would make a film less dull. `sr_film()` and `sr_world()` print the critique before they start.
- `sr_film(quality = "2k")` renders at 2560 x 1440. `"4k"` exists but prints a warning: 2K is the limit I recommend (see [AGENTS.md](AGENTS.md)).

### Fixed
- Metal memory no longer grows with every render call ([#4](https://github.com/matthewross07/sonic_ray/issues/4)). In 0.2.0 each 1080p call leaked more than 100 MB, because R never drains the pool that Metal's command buffers wait in. Every GPU call now drains its own.
- A GPU failure raises an R error. In 0.2.0 it returned black frames.

### New arguments (the defaults render the same as 0.2.0)
- `sr_render_light_layers(seed = )`: pass the frame number when the camera moves, or the noise sticks to the screen ([#2](https://github.com/matthewross07/sonic_ray/issues/2)).
- `sr_upload_mesh(river = )`: the river mask, which comes back as `aovs$riv` ([#5](https://github.com/matthewross07/sonic_ray/issues/5)).
- `sr_render_light_layers(sky_high = , sky_low = , ambient_intensity = , ambient_clamp = )`: the colour and brightness of the sky in the ambient layer ([#6](https://github.com/matthewross07/sonic_ray/issues/6)).

### A better-looking demo
- `sr_demo()` and `sr_demo_data()` invent a mountain valley now: snow on the peaks, a headwall that closes the far end, and a thin river with a smooth edge. Before, it was lumpy hills, a wide stepped river and three round lakes. The data are as synthetic as ever, and the file formats are the same.
- The terrain grid is 512 points a side (it was 360), the `river` and `water` masks are the size of the texture, and the camera sits a little lower. The same `seed` gives a different valley than it did before.

### Documentation
- The README opens with a real place: one day of light over the Grand Canyon, made by `tools/readme_film.R`. `tools/readme_demo.R` makes the demo's pictures.
- `tools/test_place.R` checks places, films and web pages on an invented hill, with no internet.

## 0.2.0 (October 2026)
- The whole engine is R and C++: the GPU compositor runs in one process with worker threads, and Python is gone.
- Water as a subject: a dielectric surface, Beer-Lambert absorption and single scattering ([docs/WATER.md](docs/WATER.md)).
- No denoiser: I removed Intel OIDN, because raw layers were more accurate from 32 samples per pixel up.
- `sr_demo()`, `sr_doctor()`, `sr_intake()`, `sr_sheet()`, help pages, and the guides in `docs/`.
- Relicensed to GPL-3.

## 0.1.0 (October 2026)
- First version: Metal path tracing of light layers from R, and a GPU compositor.
