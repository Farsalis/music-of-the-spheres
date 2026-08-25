# The starting point: an equal-tempered chord next to an orbital one.
#
#     julia --project=. examples/synthesize_chord.jl
#
# Four jazz sevenths in 12-tone equal temperament, then the Jupiter moons and
# the TRAPPIST-1 planets sounded as chords in their own tuning. The orbital
# chords are not in any key -- their intervals are the resonance ratios.

using MusicOfTheSpheres

const CHORD_DUR = 1.5

progression = [
    [60, 64, 67, 71],    # Cmaj7
    [57, 60, 64, 67],    # Am7
    [53, 57, 60, 64],    # Fmaj7
    [55, 59, 62, 65],    # G7
]

for notes in progression
    play(chord_wave(midi_frequency.(notes); dur=CHORD_DUR))
end

for system in (JUPITER_MOONS, TRAPPIST_1)
    @info "playing $(system.name)"
    play(chord_wave(frequencies(system); dur=CHORD_DUR))
end
