# Make it beautiful

A path tracer makes almost anything look expensive, including a boring film. These are the rules that made ours worth watching.

## Before you render
1. **Say the surprise in one sentence.** "Evaporation depends on aridity" is a description. "Climate slides you along the curve; the land knocks you off it" is a film. If your sentence has an "and" in it, you may have two films.
2. **Pick one subject,** and at most one diagram. A real place beats an invented one.
3. **Plan under 60 seconds,** with one new thing at a time.

## Light
- **Keep the sun low.** The hours after sunrise and before sunset show the shape of the land. Noon flattens it.
- **Light from the side or behind,** not from over the camera's shoulder.
- **Go darker than feels right.** Warm sun, cool shadows, and a lot of empty dark around the subject.
- **Keep the cut sides of the block in shade.** Stand on the far side of the land from the sun. A sunlit side is a big orange slab, and the eye goes straight to it.

## Motion
- **Drift, don't fly.** Turn 15 to 60 degrees over the whole film. Never cut, jerk or stop.
- **Change slowly.** Fades take about a second. The change that matters takes three to eight.
- **Open on the land alone, and hold the last picture** for about six seconds.
- **A loop has no cut.** Start before sunrise, end after sunset, and dissolve the end into the start. `tools/readme_film.R` does this for the film at the top of the README.

## Colour and words
- **A colour means one thing,** all the way through. Three is plenty.
- **Save the warm colour for the surprise.** It will announce itself.
- **Never rely on colour alone.** Back it up with position, shape or motion.
- **Almost no words.** Films have none: a person narrates. Captions on web pages get eight words or fewer.

## Honesty
- Solid means measured; dashed means estimated.
- Say what is real, what is invented, and how much taller the heights are drawn.
- Check the in-between moments. Something fading or sliding makes a claim too.

## Then look at it
Make a few stills with `sr_photo()` or `sr_sheet()` and really look. Expect three rounds.
- **Squint.** Does your eye go to the right thing?
- **Turn the sound off.** Could a newcomer say what changed?
- **Imagine the fussiest expert** pausing here. Would they wince?
- **Would you hang it on a wall?** If it looks like a chart from a report, keep going.

`sr_critique()` checks the mechanical parts (high sun, frozen or frantic camera, too long, too wordy, too flat). It runs by itself before every `sr_film()` and `sr_world()`. It cannot tell you whether the film is any good: that is your job.
