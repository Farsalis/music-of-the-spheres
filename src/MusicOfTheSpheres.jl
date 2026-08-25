"""
    MusicOfTheSpheres

Sonification of orbital mean-motion resonances.

Every pitch ratio, rhythm ratio and glide contour in this package descends from
measured orbital periods and eccentricities; the only free choices are the
octave registers, the entry times and gains, and the time-compression mapping.
The same ratio is a rhythm when compressed a little and a pitch when compressed
a lot, which is the idea the two compositions are built on.

# Getting started

```julia
using MusicOfTheSpheres

song = harmonices_mundi()      # mono buffer, ~66 s
play(song)                     # needs a PortAudio output device
save_wav("harmonices_mundi.wav", song)
```

See `examples/` for the demo pieces, and [`SYSTEMS`](@ref) for the orbital data.
"""
module MusicOfTheSpheres

using PortAudio: PortAudioStream
using WAV: wavwrite, WAVE_FORMAT_PCM

include("constants.jl")
include("systems.jl")
include("envelopes.jl")
include("synthesis.jl")
include("stereo.jl")
include("effects.jl")
include("layers.jl")
include("playback.jl")
include("compositions.jl")

# Constants and orbital data
export SAMPLE_RATE, SECONDS_PER_DAY, DAYS_PER_YEAR
export OrbitalSystem, frequencies, orbit_durations
export JUPITER_MOONS, TRAPPIST_1, KEPLER_223, K2_138, NEPTUNE_PLUTO, SYSTEMS

# Envelopes
export ramp, swell, fade_edges

# Single-voice synthesis
export midi_frequency, pluck, chord_wave, glide_voice, lock_freq, pulse_train

# Stereo placement
export pan_gains, pan, stereo_pair, place

# Mix processing
export add_space, normalize_peak

# System-wide layers
export orbit_layer, pad_layer, system_glide_layer, capture_voices, phase_pair, realign_time

# Output
export play, save_wav

# Compositions
export harmonices_mundi, musica_universalis

end # module MusicOfTheSpheres
