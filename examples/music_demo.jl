# A pop song in orbital tuning (~34 s, mono).
#
#     julia --project=. examples/music_demo.jl
#
# TRAPPIST-1's seven planets are treated as a chord and transposed through a
# doo-wop progression, over a Neptune-Pluto drone, with the Jupiter moons and
# K2-138 supplying the rhythm.
#
#  0-3 s   intro:   drone and pad alone (chord I)
#  3-12 s  verse 1: Jupiter rhythm ramps in (vi, IV, V)
# 12-24 s  verse 2: K2-138 shimmer joins for the second loop
# 24-30 s  bridge:  Kepler-223 suspended chord; rhythm and shimmer duck down
# 30-34 s  finale:  home on I, everything returns, fade out

using MusicOfTheSpheres

const CHORD_DUR = 4.0

progression = [1 // 1, 5 // 6, 4 // 3, 3 // 2]      # I - vi - IV - V
trappist_chord = frequencies(TRAPPIST_1)
kepler_chord = frequencies(KEPLER_223)

verse = [trappist_chord .* ratio for ratio in progression]
chords = vcat(
    verse,
    verse,                                   # two verse loops
    [kepler_chord, kepler_chord],                   # bridge: sustained sus chord
    [trappist_chord],                               # finale, back on I
)

pad = pad_layer(chords, CHORD_DUR; harmonics=(1.0, 0.3, 0.1))
total_dur = length(pad) / SAMPLE_RATE               # includes the crossfade overlaps
t = (0:(length(pad) - 1)) ./ SAMPLE_RATE

rhythm = orbit_layer(JUPITER_MOONS, total_dur)
shimmer = orbit_layer(K2_138, total_dur; slowest_beat=1.6)
drone = chord_wave(
    frequencies(NEPTUNE_PLUTO); dur=total_dur, attack=4.0, release=4.0, harmonics=(1.0, 0.2)
)

# The duck smoothly pulls the rhythmic layers down during the bridge
bridge_duck = 1 .- 0.7 .* ramp.((t .- 24) ./ 2) .* ramp.((30 .- t) ./ 2)

song =
    0.20 .* drone .+ (0.35 .+ 0.15 .* ramp.(t ./ 6)) .* pad .+
    0.55 .* ramp.((t .- 3) ./ 3) .* bridge_duck .* rhythm .+
    0.40 .* ramp.((t .- 12) ./ 3) .* bridge_duck .* shimmer

song = fade_edges(normalize_peak(song); fade_in=0.5, fade_out=2.0)

play(song)
