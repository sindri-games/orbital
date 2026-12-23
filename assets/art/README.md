# Orbital asset sources

`fleet-0.svg` through `fleet-3.svg` are original authored vector illustrations.
Their transparent PNG exports live in `../textures/`. Rebuild with ImageMagick:

```bash
magick -background none fleet-0.svg ../textures/fleet-0.png
```

Repeat for the other three hulls. In flight, ships, hostiles, bosses, rounds,
blasts and the sky are drawn by the sprite shaders in `../shaders/`, so they have
no texture sources and stay sharp at any size.

`../textures/orbital-key-art.png` is no longer drawn by the game, whose skies are
now `../shaders/cosmos.wgsl`; it is kept as key art. It is original AI-generated corridor artwork,
created with OpenAI image generation for this game edition. The brief was an
unlettered cinematic orbital evacuation corridor: a dark planet, copper rim
light, scattered fleet debris and deep navy space, with quiet space for UI.
The title typography and interface are engine-rendered, separate from the art.

`../audio/briefing.sindrisong`, `corridor.sindrisong` and
`last-signal.sindrisong` are editable Sindri Sound Lab compositions. They were
composed with seed 734, key 2, respectively mysterious/92 BPM/intensity .28,
hopeful/118 BPM/.62 and tense/142 BPM/.84. Their Ogg exports use stereo Vorbis.
Re-render a song with `sindri-chiptune song --open FILE.sindrisong --output output.wav`;
convert that WAV with `ffmpeg -i source.wav -c:a libvorbis -q:a 4 output.ogg`.
`burst.sindrisfx` and `victory.sindrisfx` are the editable sources for their WAVs.

`../../tools/audio/make_audio.py` synthesises the combat effects (shots, kills,
hits, bosses, surges, the chain's calls and the scale that cores climb) with
`effects`, and with `layers` the extra stems laid over the two combat tracks:
`corridor-drive`, `corridor-fire` and `last-signal-fire`. The stems follow the
songs' own tempo and key and are the same length to the sample. It needs numpy and
ffmpeg.

The remaining shape, font, audio and mine-blast assets retain their earlier
provenance. The mine blast is regenerated with the repository's isometric baker
from `../textures/detonation.isobake`.
