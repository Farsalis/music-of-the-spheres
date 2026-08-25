# MusicOfTheSpheres.jl

Sonification of orbital mean-motion resonances.

Planets locked in resonance keep their orbital periods in small integer ratios.
Those same ratios are the ratios of musical harmony, and of rhythm: a frequency
of one cycle per 248 years, shifted up 39 octaves, is a 70 Hz bass note; shifted
up fewer, it is a slow pulse. This package takes measured orbital periods and
eccentricities and renders them as sound.

Every pitch ratio, rhythm ratio and glide contour comes from the orbital data in
`src/systems.jl`. The only free choices are the octave registers, the entry
times and gains, and the time-compression mapping.

## Installation

```julia
using Pkg
Pkg.add(url = "https://github.com/far-cds/MusicOfTheSpheres.jl")
```

Playback needs a working PortAudio output device; rendering and `save_wav` do
not.

## Usage

```julia
using MusicOfTheSpheres

song = harmonices_mundi()          # mono buffer, ~66 s
play(song)
save_wav("harmonices_mundi.wav", song)

stereo = musica_universalis()      # n x 2 buffer, ~124 s
save_wav("musica_universalis.wav", stereo)
```

Build your own layer from the catalogue:

```julia
using MusicOfTheSpheres

frequencies(TRAPPIST_1)                       # seven pitches in resonant ratios
pad = system_glide_layer(TRAPPIST_1, 20.0; harmonics = (1.0, 0.3, 0.1))
beat = orbit_layer(K2_138, 20.0; slowest_beat = 3.0)
play(normalize_peak(pad .+ beat))
```

## The orbital data

| System | Bodies | Resonance | Register |
|:-------|-------:|:----------|:---------|
| `JUPITER_MOONS` | 3 | 4:2:1 Laplace resonance (Io, Europa, Ganymede) | `2^26` |
| `TRAPPIST_1` | 7 | resonant chain, b through h | `2^26` |
| `KEPLER_223` | 4 | 3:4:6:8 chain | `2^28` |
| `K2_138` | 5 | chained near-3:2 | `2^27` |
| `NEPTUNE_PLUTO` | 2 | 3:2 | `2^39` |

`SYSTEMS` collects all five. Kepler-223 and K2-138 eccentricities are tamed to
about 0.015 because the published values are weak estimates whose pitch sweep is
wider than the measurements support; Pluto's 0.2488 is real and untouched.

## Pieces

| Script | Piece |
|:-------|:------|
| `examples/harmonices_mundi.jl` | *Harmonices Mundi*, ~66 s, mono. An arch: five systems accumulate over a Neptune-Pluto drone, peak together, then leave in reverse. |
| `examples/musica_universalis.jl` | *Musica Universalis*, ~124 s, stereo. Rhythm accelerates into pitch, blooms into a resonant chorus as each voice locks into tune, then decelerates back into rhythm. |
| `examples/music_demo.jl` | ~34 s, mono. TRAPPIST-1 as a chord, moved through a doo-wop progression. |
| `examples/phase_piece.jl` | ~56 s, stereo. Two copies of the same orbital rhythm at slightly different tempi, after Reich's *Piano Phase*. |
| `examples/synthesize_chord.jl` | Equal-tempered sevenths next to orbital chords, for comparison. |

Run one with:

```console
julia --project=. examples/musica_universalis.jl out.wav
```

The first two are also library functions (`harmonices_mundi`,
`musica_universalis`) that return a buffer and play nothing, so they can be
rendered, analysed or written to disk without an audio device.

## API

Orbital data: `OrbitalSystem`, `frequencies`, `orbit_durations`, `SYSTEMS` and
the five system constants.

Envelopes: `ramp`, `swell`, `fade_edges`.

Voices: `pluck`, `chord_wave`, `glide_voice`, `pulse_train`, `lock_freq`,
`midi_frequency`.

Layers: `orbit_layer`, `pad_layer`, `system_glide_layer`, `capture_voices`,
`phase_pair`, `realign_time`.

Stereo and mix: `pan`, `pan_gains`, `stereo_pair`, `place`, `add_space`,
`normalize_peak`.

Output: `play`, `save_wav`.

Every exported symbol has a docstring; `?glide_voice` at the REPL is the fastest
way in.

## Development

```julia
using Pkg
Pkg.test()                          # unit, property, doctest and hygiene tests
using JuliaFormatter; format(".")   # BlueStyle, 92 columns
```

The tree is formatted with **JuliaFormatter v2** (settings in
`.JuliaFormatter.toml`).

## License

MIT. See [LICENSE](LICENSE).
